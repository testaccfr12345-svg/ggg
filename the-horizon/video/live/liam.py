import json,subprocess,sys,numpy as np,soundfile as sf
D='/tmp/claude-0/s/616169558719/scratchpad/promo/voice/'
MX=[2.02,2.72,1.06,2.03,1.27,2.1,1.86,1.33,1.25,1.6,1.3,1.42,1.66,1.35]
W={'a':"""0.08 .48 .64 .88 .96 1.36 1.44 1.68 1.72 1.76 1.84 2.12|2.791 2.8 2.84 2.88 2.96 3.04 3.12 3.36 3.44 3.6 3.64 3.68 3.76 3.84 3.88 3.92 4 4.4 4.48 4.64 4.8 5.36|5.737 5.76 5.84 6.08 6.24 6.92|7.271 7.28 7.36 7.44 7.493 7.6 7.68 7.72 7.76 8.12 8.24 8.4 8.48 8.64 8.72 9.24|9.52 9.6 9.68 9.84 9.92 10.16 10.24 10.48 10.56 11|11.278 11.282 11.362 11.522 11.642 11.762 11.842 12.082 12.322 12.562 12.602 12.642 12.722 13.442|13.682 13.762 13.842 13.922 14.042 14.162 14.242 14.322 14.402 14.762 14.882 15.042 15.082 15.122 15.202 15.642|15.975 16.002 16.082 16.322 16.402 16.562 16.642 16.722 16.802 17.402|17.818 17.842 17.922 18.162 18.242 18.882|19.122 19.362 19.442 19.522 19.602 19.682 19.762 19.842 19.922 20.642|20.873 20.882 20.962 21.042 21.162 21.282 21.442 21.802|22.082 22.482 22.562 22.642 22.682 22.722 22.802 23.362|23.762 23.842 23.962 24.082 24.162 24.242 24.322 24.482 24.562 24.642 24.762 25.442|25.682 25.842 25.922 26.002 26.082 26.882""",
'b':"""0.446 .48 .64 .88 .96 1.36 1.44 1.68 1.72 1.76 1.84 2.12|2.8 2.88 2.92 2.96 3.04 3.12 3.28 3.44 3.52 3.6 3.68 3.76 3.84 3.92 3.96 4 4.08 4.52 4.56 4.8 4.88 5.44|5.817 5.84 5.92 6.16 6.32 7|7.351 7.36 7.44 7.52 7.573 7.68 7.76 7.84 8.04 8.28 8.32 8.48 8.56 8.8 8.96 9.36|9.68 9.76 10 10.04 10.08 10.32 10.4 10.64 10.72 11.16|11.438 11.442 11.522 11.762 11.882 12.002 12.082 12.402 12.562 12.802 12.882 12.962 13.082 13.847|13.975 14.002 14.082 14.162 14.282 14.402 14.482 14.562 14.642 15.082 15.122 15.282 15.362 15.442 15.602 15.922|16.295 16.322 16.402 16.562 16.642 16.802 17.042 17.082 17.122 17.722|18.138 18.162 18.242 18.482 18.562 19.202|19.442 19.682 19.762 19.842 19.922 20.002 20.082 20.162 20.242 20.922|21.202 21.282 21.322 21.362 21.482 21.602 21.762 22.122|22.402 22.722 22.802 22.882 22.922 22.962 23.042 23.767|23.949 24.002 24.082 24.242 24.322 24.482 24.602 24.722 24.762 24.802 24.922 25.689|25.762 25.922 26.002 26.082 26.202 26.882"""}
TX=["Actually GOOD Roblox games to play!","You and your friends wake up on an island with nothing","Not even shoes","So you punch a tree like that's normal","Then a bear shows up","and your best friend leaves you behind","So you craft a spear build a base","and feel like a king","For five seconds","Because here come the pirates","And your best friend","Already on the raft","This game is called The Horizon","Now on Roblox"]
for k in 'ab':
    a,sr=sf.read(D+f'liam/{k}.wav');P=[[float(x) for x in l.split()] for l in W[k].split('|')];J=[];R=[]
    e=np.convolve(np.abs(a),np.ones(int(.01*sr))/int(.01*sr),'same');th=.02*e.max()
    B=[0]
    for i in range(13):
        m=(P[i][-1]+P[i+1][0])/2;x0=int((m-.32)*sr);q=e[x0:int((m+.32)*sr)]<th;best=(0,0);r=0
        for j,y in enumerate(q):
            r=r+1 if y else 0
            if r>best[0]:best=(r,j)
        B.append((x0+best[1]-best[0]/2)/sr);R.append(f'gap{i}:{best[0]/sr:.2f}@{B[-1]:.2f}({m:.2f})')
    B.append(len(a)/sr)
    for i,p in enumerate(P):
        lo=B[i];hi=B[i+1]
        w=np.where(e[int(lo*sr):int(hi*sr)]>th)[0];s=max(0,int(lo*sr)+w[0]-int(.012*sr));f=min(len(a),int(lo*sr)+w[-1]+int(.03*sr));c=a[s:f].copy();q=int(.008*sr);c[:q]*=np.linspace(0,1,q);c[-q:]*=np.linspace(1,0,q)
        d=len(c)/sr;v=max(1,d/MX[i]);o=D+f'liam/{k}_{i}.wav';sf.write(o,c,sr)
        if v>1.005:subprocess.run(['ffmpeg','-v','error','-y','-i',o,'-af',f'rubberband=tempo={v}:formant=preserved:pitchq=quality',o+'.t.wav'],check=True);subprocess.run(['mv',o+'.t.wav',o])
        t=TX[i].split();assert len(t)*2==len(p),(i,len(t),len(p));ws=[(t[j],round(max(0,(p[2*j]-s/sr)/v),2),round((p[2*j+1]-s/sr)/v,2)) for j in range(len(t))]
        J.append(ws[1:] if i==5 else ws);R.append(f'{i}:{d:.2f}x{v:.2f}')
    json.dump(J,open(D+f'liam/w_{k}.json','w'));print(k,' '.join(R))
