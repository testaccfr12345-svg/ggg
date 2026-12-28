# pictures to check the work: the same arguments as money/make/look.py (sheet.py with "sheet" first, qa.py with "qa"), for the set m5
import kit, runpy, sys, os
sys.path.insert(0, kit._H); import surfs5
k = {'sheet': 'sheet.py', 'qa': 'qa.py'}.get(sys.argv[1] if len(sys.argv) > 1 else '')
if k: sys.argv = [sys.argv[0]] + sys.argv[2:]
runpy.run_path(os.path.join(sys.path[1] if sys.path[1].endswith('make') and 'money' in sys.path[1] else os.path.join(os.path.dirname(os.path.dirname(kit._H)), 'money', 'make'), k or 'look.py'), run_name='__main__')
