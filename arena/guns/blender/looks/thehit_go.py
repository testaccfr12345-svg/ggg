"""thehit_go.py STEP: 1 = right place, gold gun, scripts; 2 = map base; 3 = houses; 4 = street things; 5 = report, save, play"""
import sys,re,time,subprocess
from rlay import call,lua
import guard,gm_inst
c=lambda *a:re.sub(r'/private\S*/','.../',re.sub(r'https?://\S+','<url>',str(call(*a))))
F='/private/var/mobile/Containers/Data/Application/4DE5F5E4-C0A7-4E05-9ACD-5A0A0DCA2C6A/Documents/TheHit.rbxl'; L='/home/user/ggg/arena/game/look/'; M='../m1/main/'
st=sys.argv[1]; big=lambda f,t=45:re.sub(r'https?://\S+','',str(lua(open(f).read(),'edit',t)))[:700]
if st=='1':
    r=c('session_info',{},8); print(re.findall(r'"(?:title|mode)": [^,\n]+',r) or r[:150])
    if 'TheHit' not in r:
        if '"mode": "play"' in r: call('stop',{},12); time.sleep(1)
        print(c('open_place',{'file':F},30)[60:130].replace('\n',' ')); time.sleep(1)
    elif '"mode": "play"' in r: call('stop',{},12); time.sleep(1)
    if not guard.ok(): raise SystemExit('WRONG PLACE')
    print('rain',gm_inst.put('ModuleScript','game.ReplicatedStorage','Rain',L+'Rain.lua'))
    print(subprocess.run(['python3','install3.py'],capture_output=True,text=True,timeout=40).stdout[-600:])
elif st=='2': print(big('oldmodels.lua',12)); print(big(M+'build.lua'))
elif st=='3': print(big(M+'houses.lua'))
elif st=='4': print(big(M+'things.lua'))
elif st.startswith('look_'): print(big(st+'.lua',28))
elif st=='5':
    print(subprocess.run(['python3','placed.py'],capture_output=True,text=True,timeout=25).stdout[-900:]); print(c('save_place',{'file':F,'copy':False},45)[:60]); print(str(call('play',{},15))[:20])
