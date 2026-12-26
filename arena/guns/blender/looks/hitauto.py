"""waits until Rustudio answers, then runs every step of thehit_go.py once.
Never stops Play while somebody plays, never replaces another open place."""
import time,subprocess,sys,re
from rlay import call
t0=time.time(); last=''
def info(): return str(call('session_info',{},10))
def playing():
    p=subprocess.run(['python3','afk.py'],capture_output=True,text=True,timeout=45).stdout
    m=re.search(r'touches (\d+) moved ([\d.?]+) turned ([\d.]+)',p)
    if not m: return True
    return int(m[1])>0 or m[2]=='?' or float(m[2])>.05 or float(m[3])>.01
def note(s):
    global last
    if s!=last: print(time.strftime('%H:%M',time.gmtime()),re.sub(r'https?://\S+','<url>',s)[:160],flush=True); last=s
def ready():
    """waits for an answer, returns only when it is safe to work"""
    while time.time()-t0<6600:
        r=info()
        if '"title"' not in r: note(r[:120]); time.sleep(10); continue
        t=re.search(r'"title": "?([^",\n]*)',r); t=t[1] if t else ''
        if 'TheHit' not in r and re.search(r'Horizon|\.rbxl',r): sys.exit('OTHER PLACE OPEN, nothing touched: '+t)
        if '"mode": "play"' in r and playing(): note('somebody is playing, waiting'); time.sleep(20); continue
        return
    sys.exit('never opened')
ready(); note('open')
for st in ['1','look_Gold','look_AKM','look_DesertEagle','look_USP_Compact','look_R870','look_Uzi','2','3','4','5']:
    for tr in range(3):
        ready()
        try: p=subprocess.run(['python3','thehit_go.py',st],capture_output=True,text=True,timeout=170); o=(p.stdout+p.stderr[-500:]).strip()
        except Exception as e: o='STEP FAIL '+type(e).__name__
        print(st,re.sub(r'https?://\S+','<url>',o),flush=True)
        if 'WRONG PLACE' in o: sys.exit(1)
        if not any(x in o for x in('backgrounded','disconnected','NOANSWER','FAIL','still running')): break
        time.sleep(15)
    time.sleep(2)
print('ALL STEPS DONE')
