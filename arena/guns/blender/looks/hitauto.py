"""waits until Rustudio answers, then runs every step of thehit_go.py once"""
import time,subprocess,sys
from rlay import call
t0=time.time()
while time.time()-t0<6600:
    r=str(call('session_info',{},10))
    if '"title"' in r: break
    time.sleep(10)
else: sys.exit('never opened')
print('open',time.strftime('%H:%M',time.gmtime()),flush=True)
for st in ['1','look_Gold','look_AKM','look_DesertEagle','look_USP_Compact','look_R870','look_Uzi','2','3','4','5']:
    for tr in range(3):
        try: p=subprocess.run(['python3','thehit_go.py',st],capture_output=True,text=True,timeout=170); o=(p.stdout+p.stderr[-500:]).strip()
        except Exception as e: o='STEP FAIL '+type(e).__name__
        print(st,o,flush=True)
        if 'WRONG PLACE' in o: sys.exit(1)
        if not any(x in o for x in('backgrounded','disconnected','NOANSWER','FAIL','still running')): break
        time.sleep(15)
        while '"title"' not in str(call('session_info',{},10)): time.sleep(10)
    time.sleep(2)
print('ALL STEPS DONE')
