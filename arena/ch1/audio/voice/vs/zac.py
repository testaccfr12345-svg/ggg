"""Codes -> sound: the ZAC-1 decoder (Zyphra, Apache-2.0) in PyTorch with bfloat16, several takes at once.

On this processor (AMX) it is about 5 times faster than the C++ decoder of the speech server.
"""
import json
import os
import sys
import numpy as np
import torch
from .where import ROOT

HOP = 2940
TAIL = 2
SILENCE = [1918, 746, 3544, 234, 1267, 2914, 3944, 2849, 326, 1337]      # the codec's own silent frame


class Zac:
    sr = 44100

    def __init__(self, variant="keep2_plain", threads=1):
        torch.set_num_threads(threads)
        sys.path.insert(0, os.path.join(ROOT, "src", "zac-1"))
        from zac.checkpoint import read_checkpoint
        import zac.decoder as ZD
        from torchaudio.transforms import Resample
        ZD.Resample = lambda *a, **k: torch.nn.Identity()          # built below, not inside the empty shell
        ISTFTCodec = ZD.ISTFTCodec
        md, g = read_checkpoint(os.path.join(ROOT, "models", "zac1", f"zac-1-decoder-{variant}.safetensors"), "decoder")
        mc, hc = json.loads(md["model_config"]), json.loads(md["head_config"])
        with torch.device("meta"):
            m = ISTFTCodec(mc, hc)
        sd = g["codec"]
        bf = lambda k: k.startswith("stages.") or k.startswith(("head.blocks.", "head.norm.", "head.outs."))
        sd = {k: (v.to(torch.bfloat16) if bf(k) else v.clone()) for k, v in sd.items()}
        sd = {k: v for k, v in sd.items() if not k.startswith("to_external.")}
        m.load_state_dict(sd, strict=True, assign=True)
        m.to_external = Resample(44160, 44100, lowpass_filter_width=16, rolloff=0.99)
        del g, sd
        for i, n in enumerate(m.head.n_ffts):
            setattr(m.head, f"window_{i}", torch.hann_window(n, periodic=True))
        for name, b in m.named_buffers():
            if b.is_meta:
                raise RuntimeError("buffer without data: " + name)
        self.m = m.eval().requires_grad_(False)
        self.gain = 10 ** (-float(md["headroom_db"]) / 20)

    @torch.inference_mode()
    def decode(self, takes):
        """takes: list of int arrays [frames, 10] -> list of float32 arrays at 44.1 kHz.

        Two silent frames follow every take: the last sound rings out in them instead of ending like a cut tape."""
        n = [len(t) for t in takes]
        L = max(n) + TAIL
        pad = np.asarray(SILENCE)
        x = np.stack([np.concatenate([np.asarray(t, np.int64).reshape(-1, 10), np.tile(pad, (L - k, 1))]) for t, k in zip(takes, n)])
        m = self.m
        z = m.latent(torch.from_numpy(x).permute(0, 2, 1)).to(torch.bfloat16)
        for st in m.stages:
            z = st(z)
        a = m.head(z)
        a = m.to_external(a.float())[:, 0].numpy() * self.gain
        return [a[i, : (n[i] + TAIL) * HOP].astype(np.float32).copy() for i in range(len(takes))]
