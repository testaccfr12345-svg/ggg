"""Where things lie. CODE = this folder (small, in git). GAME = arena/ch1. ROOT = the heavy part made by setup.sh: venv, models, engine."""
import glob
import os
import sys

CODE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def _game():
    """arena/ch1: this folder lies in arena/ch1/audio/voice. Else $GAME_ROOT."""
    d = os.environ.get("GAME_ROOT") or os.path.dirname(os.path.dirname(CODE))
    return d if os.path.isdir(os.path.join(d, "src", "shared")) else "/home/user/ggg/arena/ch1"


GAME = _game()


def _root():
    if os.environ.get("VOICE_ROOT"):
        return os.path.abspath(os.environ["VOICE_ROOT"])
    for d in [os.path.expanduser("~/voice_studio")] + sorted(glob.glob("/tmp/claude-*/s/*/scratchpad/voice")):
        if os.path.isdir(os.path.join(d, "models", "zonos3")):
            return d
    raise SystemExit("The voice studio is not on this machine yet: run setup.sh (README.md), or set VOICE_ROOT to its folder.")


ROOT = _root()


def own_python():
    """Starts the running script again with the Python of the studio when it was started with another one."""
    venv = os.path.join(ROOT, "venv")
    py = os.path.join(venv, "bin", "python")
    if os.path.exists(py) and os.path.realpath(sys.prefix) != os.path.realpath(venv):
        os.environ["VOICE_ROOT"] = ROOT
        os.execv(py, [py] + sys.argv)
    os.environ["VOICE_ROOT"] = ROOT
