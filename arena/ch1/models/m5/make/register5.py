#!/usr/bin/env python3
"""puts all FBX and pictures of this set into the table of assets and the store of the test engine. python3 register5.py [NAME ..] (money/make/register.py with this folder)"""
import runpy, sys, os
H = os.path.dirname(os.path.abspath(__file__)); src = open(os.path.join(H, '../../money/make/register.py')).read(); g = {'__name__': '__main__', '__file__': os.path.join(H, 'register.py')}; exec(compile(src, 'register.py', 'exec'), g)
