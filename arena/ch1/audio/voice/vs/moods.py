"""Mood words -> how the line is played.

Every entry: controls (hidden directions of ZONOS3-Mini, they change the delivery and keep the voice), rate (change of the speaking
speed in syllable buckets: + faster, - slower), fx (only when the line asks for nothing else), want (what the check looks for).
A line's mood is free text ("tired, warm"); every known word in it counts, the sum is held inside safe limits.
"""
import re

C = dict
M = {
    # quiet power
    "calm": C(c={"emotions.serene": 2.0, "mood.arousal": -0.8}, r=-1),
    "threat": C(c={"mood.dominance": 1.6, "mood.arousal": -0.6, "delivery.tempo": -0.25, "mood.articulation": 0.8}, r=-1),
    "cold": C(c={"mood.valence": -1.2, "mood.arousal": -1.0, "expressive.expressive": -2.0, "mood.articulation": 0.8}, r=0),
    "quiet": C(c={"mood.loudness": -1.0, "mood.arousal": -1.4, "emotions.serene": 1.0}, r=-1),
    "slow": C(c={"delivery.tempo": -0.5}, r=-2),
    "precise": C(c={"mood.articulation": 1.6, "mood.clarity": 0.8, "expressive.expressive": -2.0}, r=0),
    "friendly": C(c={"mood.valence": 1.4, "delivery.conversational": 1.2, "emotions.serene": 1.0}, r=0),
    # tired and warm
    "tired": C(c={"mood.arousal": -1.8, "delivery.conversational": 1.8, "delivery.tempo": -0.3}, r=-1),
    "warm": C(c={"mood.valence": 1.4, "delivery.conversational": 1.4, "emotions.content": 1.2}, r=0),
    "sad": C(c={"emotions.sad": 3.4, "mood.arousal": -0.8}, r=-1),
    "gentle": C(c={"emotions.serene": 1.8, "mood.valence": 0.8, "mood.loudness": -0.8}, r=-1),
    "ashamed": C(c={"emotions.guilty": 2.0, "mood.loudness": -0.8, "mood.dominance": -1.0, "mood.arousal": -0.6}, r=-1),
    "bored": C(c={"mood.arousal": -1.6, "expressive.expressive": -2.0, "delivery.conversational": 1.6}, r=0),
    # fear
    "nervous": C(c={"emotions.scared": 2.6, "disfluency.disfluent": 0.8, "mood.dominance": -1.0}, r=2),
    "scared": C(c={"emotions.scared": 4.6, "mood.arousal": 0.6, "mood.dominance": -1.2}, r=2),
    "breath": C(c={"emotions.distressed": 2.0, "mood.arousal": 1.2, "disfluency.disfluent": 1.4}, r=1),
    "worried": C(c={"emotions.scared": 2.5, "mood.valence": -1.0}, r=0),
    # anger
    "angry": C(c={"emotions.angry": 2.2, "mood.dominance": 1.0, "mood.arousal": 0.8}, r=0),
    "heldback": C(c={"emotions.angry": 1.5, "mood.dominance": 1.4, "mood.loudness": -0.8, "mood.articulation": 1.2, "delivery.tempo": -0.2}, r=-1),
    "impatient": C(c={"emotions.angry": 1.4, "mood.arousal": 1.4}, r=3),
    "shout": C(c={"delivery.loud": 1.7, "mood.arousal": 1.6, "emotions.angry": 0.9}, r=1),
    "order": C(c={"delivery.loud": 1.0, "mood.dominance": 1.6, "mood.arousal": 0.8}, r=1),
    "urgent": C(c={"mood.arousal": 1.8, "delivery.tempo": 0.35, "delivery.loud": 0.4}, r=3),
    "tense": C(c={"mood.arousal": 0.9, "mood.valence": -0.8, "delivery.tempo": 0.15}, r=1),
    # other
    "whisper": C(c={"delivery.whisper": 1.5, "mood.arousal": -0.6}, r=-1, fx="whisper", want="whisper"),
    "dry": C(c={"expressive.expressive": -2.4, "delivery.conversational": 1.8, "mood.valence": -0.4}, r=1),
    "mocking": C(c={"mood.valence": 0.8, "mood.dominance": 1.0, "expressive.expressive": 3.0, "delivery.conversational": 1.0}, r=0),
    "surprised": C(c={"emotions.surprised": 1.6, "mood.arousal": 0.8}, r=1),
    "suspicious": C(c={"mood.dominance": 0.6, "mood.valence": -0.8, "expressive.expressive": 2.0}, r=0),
    "smile": C(c={"emotions.happy": 1.2, "mood.valence": 1.0}, r=0),
    "neutral": C(c={"delivery.conversational": 1.2}, r=0),
}
# other words people write -> one of the words above
SAY = {
    "threat": "threat threatening menace menacing dangerous warning stings",
    "calm": "calm calms relaxed steady even composed controlled serene peaceful matter-of-fact patient decided sure certain final routine simple honest",
    "cold": "cold flat icy detached emotionless hard numb",
    "quiet": "quiet low soft hushed under-breath murmur murmured muttering muttered mutter lower mumbled mumbling",
    "slow": "slow slower heavy sleepy dragging",
    "precise": "precise exact clipped formal",
    "friendly": "friendly polite pleasant easy charming helpful mild hums",
    "tired": "tired exhausted weary worn drained spent empty hoarse",
    "warm": "warm kind loving fond brotherly tender hopeful hoping hope proud content",
    "sad": "sad grief grieving broken mourning sorrow hurt lonely heavy-hearted sorry",
    "gentle": "gentle careful",
    "ashamed": "ashamed shame guilty embarrassed",
    "bored": "bored lazy indifferent",
    "nervous": "nervous unsure hesitant shaky stammering uneasy jumpy",
    "scared": "scared afraid fear fearful frightened terrified panic panicked panicking cornered",
    "breath": "breath breathless breathing panting running winded",
    "worried": "worried anxious concerned",
    "angry": "angry anger furious rage mad bitter",
    "heldback": "held restrained contained through-teeth clenched simmering",
    "impatient": "impatient annoyed irritated snapping complaining fed-up",
    "shout": "shout shouting shouted yell yelling loud louder calling called",
    "order": "order orders command commanding ordering barking firm",
    "urgent": "urgent hurry hurried fast quick rushed rushing pressing alarmed",
    "tense": "tense alert focused sharp edgy",
    "whisper": "whisper whispers whispering whispered",
    "dry": "dry sarcastic deadpan unimpressed laconic",
    "mocking": "mocking mock teasing taunting sneering smug greasy sly",
    "surprised": "surprised shocked stunned disbelief curious",
    "suspicious": "suspicious wary doubtful guarded searching",
    "smile": "smile smiling amused half-smile grin glad happy relieved relief",
    "neutral": "neutral normal plain true",
}
WORD = {w: k for k, v in SAY.items() for w in v.split()}
LIMIT = {"emotions.angry": 3.0, "emotions.happy": 2.0, "emotions.scared": 8.0, "emotions.sad": 4.5, "emotions.serene": 3.5, "delivery.whisper": 1.7,
         "delivery.loud": 2.0, "delivery.tempo": 0.8, "delivery.conversational": 3.0, "expressive.expressive": 5.0,
         "disfluency.disfluent": 4.0, "mood.valence": 2.4, "mood.arousal": 2.6, "mood.dominance": 2.4, "mood.loudness": 1.6,
         "mood.articulation": 2.0, "mood.clarity": 1.4, "emotions.content": 1.6, "emotions.surprised": 2.0, "emotions.guilty": 2.4, "emotions.distressed": 2.4}


STRONG = {"nervous", "scared", "breath", "worried", "angry", "sad", "shout", "smile", "surprised"}       # what "a little" or "hides it" makes smaller


def words(mood):
    t = re.sub(r"(no|without|not in a) hurry|unhurried", "slow", (mood or "").lower())
    t = re.sub(r"\b(?:not|no|never|without|nothing|nobody)(?: (?:an?|the|any))? [a-z]+", " ", t)            # "not an order", "no excuse".replace("out of breath", "breathless").replace("held back", "held").replace("holding back", "held")
    out = []
    for w in re.findall(r"[a-z]+(?:-[a-z]+)*", t):
        k = WORD.get(w)
        if k is None and w.endswith("ly"):
            k = WORD.get(w[:-2]) or WORD.get(w[:-3] + "y")
        if k and k not in out:
            out.append(k)
    if "heldback" in out and "angry" in out:
        out.remove("angry")
    return out


def recipe(mood, scale=1.0):
    """-> dict(controls, rate, fx, want, words). scale 1 = as listed, 0.5 = half as strong."""
    ks = words(mood) or ["neutral"]
    c, r, fx, want = {}, 0.0, None, None
    small = re.search(r"\b(a little|slightly|hides? it|hidden|under it|underneath|held down|nearly|almost|half)\b", (mood or "").lower())
    n = len(ks)
    w = 1.0 if n == 1 else (0.8 if n == 2 else 0.65)
    for k in ks:
        e = M[k]
        for a, v in e["c"].items():
            c[a] = c.get(a, 0.0) + v * w * (0.65 if small and k in STRONG else 1.0)
        r += e["r"] * w
        fx = fx or e.get("fx")
        want = want or e.get("want")
    if "whisper" in ks:                       # a whisper stays a whisper, whatever stands next to it
        c.pop("delivery.loud", None)
        c["delivery.whisper"] = 1.5
    c = {a: max(-LIMIT.get(a, 2.5), min(LIMIT.get(a, 2.5), v * scale)) for a, v in c.items()}
    return dict(controls={a: round(v, 3) for a, v in c.items() if abs(v) > 0.05}, rate=int(round(r)), fx=fx, want=want, words=ks)
