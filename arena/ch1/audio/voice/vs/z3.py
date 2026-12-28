"""Client for the local ZONOS3-Mini server (Zyphra, weights Apache-2.0, code MIT). The server sends codes, vs/zac.py makes the sound."""
import base64
import io
import json
import os
import socket
import subprocess
import time
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from .where import ROOT

PORT = int(os.environ.get("VOICE_PORT", "0"))                    # 0 = any free one, so two runs never meet
SRC = os.path.join(ROOT, "src", "zonos3-mini")
GG = os.path.join(ROOT, "models", "zonos3", "gguf")


def emb_b64(vec):
    b = io.BytesIO()
    np.save(b, np.asarray(vec, np.float32).reshape(192))
    return base64.b64encode(b.getvalue()).decode()


def request(path, body=None, port=None, timeout=900):
    r = urllib.request.Request(f"http://127.0.0.1:{port or PORT}{path}", data=None if body is None else json.dumps(body).encode(),
                               headers={"Content-Type": "application/json"})
    op = urllib.request.build_opener(urllib.request.ProxyHandler({}))
    try:
        with op.open(r, timeout=timeout) as f:
            return f.read(), dict(f.headers)
    except urllib.error.HTTPError as e:
        raise RuntimeError(f"{e.code} {e.read()[:600]!r}") from None


def free_port():
    with socket.socket() as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


def _with_parent():
    """The server ends when the program that started it is killed."""
    import ctypes
    import signal
    ctypes.CDLL("libc.so.6").prctl(1, signal.SIGTERM)


class Server:
    """Starts zonos3-server and stops it again at the end."""

    def __init__(self, threads=1, batch=4, port=None, log=None):
        global PORT
        PORT = self.port = port or PORT or free_port()
        self.p = None
        os.makedirs(os.path.join(ROOT, "logs"), exist_ok=True)
        env = dict(os.environ)
        t = str(threads)
        env.update(ZONOS3_THREADS=t, OMP_NUM_THREADS=t, OMP_THREAD_LIMIT=t, OPENBLAS_NUM_THREADS=t, ZAC_THREADS="1", SPK_THREADS=t,
                   ZONOS3_RETURN_CODES="1")
        if os.getloadavg()[0] > (os.cpu_count() or 4) + 1:          # busy machine: waiting threads must not burn time
            env["OMP_WAIT_POLICY"] = "passive"
        log = open(log or os.path.join(ROOT, "logs", "server.log"), "wb")
        self.p = subprocess.Popen([os.path.join(SRC, "servers/ggml/build/zonos3-server"), os.path.join(GG, "backbone-ptq.gguf"), "--cpu",
                                   "--zac", os.path.join(GG, "zac-keep2.gguf"), "--steer", os.path.join(GG, "steer.gguf"),
                                   "--laci-heads", "en_us=" + os.path.join(SRC, "assets/laci_heads/zonos3_mini_heads.json"),
                                   "--laci-heads", "es=" + os.path.join(SRC, "assets/laci_heads/zonos3_mini_heads_es.json"),
                                   "--tts-default-voices-dir", "", "--studio-projects-dir", "", "--batch", str(batch), "--zac-threads", "1",
                                   "--max", "300", "--port", str(self.port)], stdout=log, stderr=log, env=env, cwd=ROOT,
                                  preexec_fn=_with_parent)
        for _ in range(240):
            if self.alive():
                return
            if self.p.poll() is not None:
                raise RuntimeError("the speech server stopped, see logs/")
            time.sleep(0.5)
        raise RuntimeError("the speech server does not answer")

    def alive(self):
        try:
            return b"ok" in request("/v2/health", port=self.port, timeout=2)[0]
        except Exception:
            return False

    def stop(self):
        if self.p is not None:
            self.p.terminate()
            try:
                self.p.wait(10)
            except Exception:
                self.p.kill()
            self.p = None

    def __enter__(self):
        return self

    def __exit__(self, *a):
        self.stop()


def codes(text, emb=None, ref=None, seed=1, controls=None, spans=None, port=None, language="en_us", **kw):
    """One take as codes [frames, 10]."""
    body = dict(text=text, language=language, stream=False, format="wav", seed=int(seed) & 0xFFFFFFFF, **kw)
    if emb is not None:
        body.update(speaker_embedding_base64=emb_b64(emb), speaker_embedding_name="v.npy", speaker_mode="embedding")
    if ref is not None:
        body.update(speaker_reference_codes=np.asarray(ref).tolist(), speaker_mode="reference")
    if controls:
        body["controls"] = {k: float(v) for k, v in controls.items() if abs(v) > 1e-6}
    if spans:
        body["control_spans"] = spans
    raw, h = request("/v2/generate", body, port)
    c = np.frombuffer(raw, "<i2").reshape(-1, 10).astype(np.int64)
    bad = np.where((c < 0) | (c > 4095))[0]                    # end marks inside the last frames
    return c[: bad[0]] if len(bad) else c


def many(jobs, workers=4):
    """jobs = list of kwargs for codes(); results in the same order (a failed job comes back as its exception)."""
    def one(j):
        try:
            return codes(**j)
        except Exception as e:
            return e
    with ThreadPoolExecutor(workers) as ex:
        return list(ex.map(one, jobs))


def slerp(a, b, t):
    na, nb = np.linalg.norm(a), np.linalg.norm(b)
    ua, ub = a / na, b / nb
    w = np.arccos(np.clip(ua @ ub, -1, 1))
    if w < 1e-4:
        return a
    return ((np.sin((1 - t) * w) * ua + np.sin(t * w) * ub) / np.sin(w)) * (na * (1 - t) + nb * t)
