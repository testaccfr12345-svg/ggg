"""wish_fx.py IN OUT : GunFx with the new blood"""
import sys
s=open(sys.argv[1]).read(); a=s.index('-- ===== blood =====\n'); b=s.index('-- ===== every frame, after the guns were moved =====\n'); s=s[:a]+open('/tmp/claude-0/s/616169558719/scratchpad/next/blood.luau.txt').read()+s[b:]; open(sys.argv[2],'w').write(s)
