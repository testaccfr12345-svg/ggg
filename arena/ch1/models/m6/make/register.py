#!/usr/bin/env python3
"""puts this set into the asset table and the store: the script of the set money, for this folder.  python3 register.py [NAME ..]"""
from pathlib import Path
f = Path(__file__).resolve(); exec(compile((f.parents[2] / 'money/make/register.py').read_text(), 'register.py', 'exec'), {'__file__': str(f), '__name__': '__main__'})
