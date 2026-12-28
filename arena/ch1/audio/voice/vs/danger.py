"""Words that must never stand in a sound that gets uploaded (rule of the project). danger(text) -> [(why, word)], look(text) = only worth a look."""
import re

STOP = {
    "swearing": r"damn\w*|dammit|goddamn\w*|hell|bloody|shit\w*|bullshit|fuck\w*|bastards?|bitch\w*|crap|ass|asshole|piss\w*|jesus|christ|whore|slut|prick|dick",
    "killing or shooting": r"kill\w*|murder\w*|shoot\w*|shots?|gun him|gun them|open fire|execut\w+|strangl\w+|chok(?:e|ed|ing)|stab\w*|finish him|finish them|behead\w*",
    "dying": r"die|dies|died|dying|dead|death|deadly|corpse\w*|suicide|grave|buried|bury",
    "blood, wounds, pain": r"blood\w*|bleed\w*|bled|wound\w*|hurts?|hurting|pain|pains|painful\w*|i'm hit|got me|(?:he|she|it|\w+)'s down|is down|he got (?!it|out|away|here|there|the|a|my|his|in|up|off|to|that|one|you)\w+|scream\w*|lying here",
    "drugs, alcohol, tobacco": r"cocaine|coke|heroin|meth|weed|drugs?|dope|pills?|whisk(?:e)?y|beers?|wine|vodka|tequila|rum|drunk|booze|cigars?|cigarettes?|smok(?:e|es|ing)",
}
LOOK = {"a weapon": r"guns?|rifles?|pistols?|knife|knives|bullets?|bombs?", "violence": r"hit|beat|burn(?:ed|t|ing)?|break his|break your"}


def _find(rules, text):
    t = (text or "").lower().replace("’", "'").replace("*", "")
    return [(why, m.group(0)) for why, r in rules.items() for m in re.finditer(r"(?<![a-z])(?:" + r + r")(?![a-z])", t)]


def danger(text):
    return _find(STOP, re.sub(r"\b(?:it's|radio's|gate's|light's|power's|it is|that's) down\b", " ", text or "", flags=re.I))


def look(text):
    return _find(LOOK, text)
