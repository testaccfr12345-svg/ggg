import json,shutil,os,numpy as np,soundfile as sf
D='/tmp/claude-0/s/616169558719/scratchpad/promo/voice/'
os.makedirs(D+'kokoro_old',exist_ok=True)
WH=[[0,.36,.72,1.22,1.42,1.64],[0,.1,.2,.3,.56,.82,.98,1.12,1.2,1.44,1.86],[0,.2,.34],[0,.14,.24,.4,.58,1.08,1.22,1.54],[0,.16,.22,.5,.8],[.06,.16,.4,.74,1.1,1.42],[0,.12,.2,.38,.6,1.12,1.26,1.42],[0,.14,.38,.64,.78],[0,.06,.34],[0,.18,.36,.56,.7],[0,.08,.16,.3],[0,.34,.54,.66],[0,.18,.38,.58,.84,1.0],[0,.2,.42]]
W=json.load(open(D+'liam/w_a.json'));R=[]
rm=lambda a:np.sqrt((a[np.abs(a)>.01]**2).mean())
for i in range(14):
    if not os.path.exists(D+f'kokoro_old/c_{i}.wav'):shutil.copy(D+f'c_{i}.wav',D+f'kokoro_old/c_{i}.wav')
    k,_=sf.read(D+f'kokoro_old/c_{i}.wav');a,sr=sf.read(D+f'liam/a_{i}.wav');R.append((rm(k),rm(a)))
    for j,x in enumerate(W[i]):x[1]=round((x[1]+WH[i][j])/2,2)
g=np.mean([x[0] for x in R])/np.mean([x[1] for x in R])
for i in range(14):
    a,sr=sf.read(D+f'liam/a_{i}.wav');sf.write(D+f'c_{i}.wav',np.clip(a*g,-.98,.98),sr)
if not os.path.exists(D+'kokoro_old/words3.json'):shutil.copy(D+'words3.json',D+'kokoro_old/words3.json')
json.dump(W,open(D+'words3.json','w'));print('gain',round(g,2),[len(w) for w in W])
