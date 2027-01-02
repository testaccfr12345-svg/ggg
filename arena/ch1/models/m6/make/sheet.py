"""pictures of finished models with look.py of the house set:  python3 sheet.py OUT.jpg Name[:yaw[:pitch]] .. [options of look.py]"""
import sys, paths
s = open(paths.HERE + '/look.py').read().replace('int(lv.max()) + 1)', 'int(lv.max()) + 2)') # the last small copy of a picture was left out: black spots
sys.argv = ['look.py'] + sys.argv[1:]; exec(compile(s, 'look.py', 'exec'), {'__name__': '__main__', '__file__': paths.HERE + '/look.py'})
