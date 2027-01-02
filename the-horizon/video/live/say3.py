import sys,json,numpy as np,soundfile as sf
D='/tmp/claude-0/s/616169558719/scratchpad/promo/voice/'
sys.path.insert(0,D)
from kokoro_onnx import Kokoro
from faster_whisper import WhisperModel
S='/tmp/claude-0/s/616169558719/scratchpad/promo/voice/'
L=[("Actually good Roblox games to play!",1.18,2.0),("You and your friends wake up on an island, with nothing.",1.16,2.75),("Not even shoes.",1.0,1.05),("So you punch a tree, like that's normal.",1.12,2.05),("Then a bear shows up,",1.05,1.3),("and your best friend leaves you behind.",1.1,2.1),("So you craft a spear, build a base,",1.12,1.85),("and feel like a king!",1.08,1.3),("For five seconds.",0.95,1.25),("Because here come the pirates!",1.12,1.6),("And your best friend?",0.95,1.3),("Already on the raft.",1.0,1.45),("This game is called, The Horizon.",1.14,1.65),("Now on Roblox.",1.05,1.2)]
k=Kokoro(D+'kokoro.onnx',D+'voices.bin');m=WhisperModel('base.en',device='cpu',compute_type='int8',cpu_threads=2,local_files_only=True);W=[]
for i,(t,sp,mx) in enumerate(L):
    for _ in range(3):
        a,sr=k.create(t,voice='am_fenrir',speed=sp,lang='en-us');w=np.where(np.convolve(np.abs(a),np.ones(240)/240,'same')>.006)[0];a=a[max(0,w[0]-400):w[-1]+900]
        q=np.convolve(np.abs(a),np.ones(480)/480,'same')<.004;o=[];r=0
        for j in range(len(a)):
            r=r+1 if q[j] else 0
            if r<int(.11*sr):o.append(a[j])
        a=np.array(o,'f4')
        if len(a)/sr<=mx:break
        sp*=len(a)/sr/mx*1.02
    sf.write(S+f'c_{i}.wav',a,sr)
    b=np.interp(np.linspace(0,len(a)-1,int(len(a)*16000/sr)),np.arange(len(a)),a).astype('f4');b=np.concatenate([b,np.zeros(8000,'f4')])
    ws=[(x.word.strip(),float(round(x.start,2)),float(round(x.end,2))) for s in m.transcribe(b,word_timestamps=True,beam_size=3)[0] for x in s.words];W.append(ws);print(i,round(sp,2),round(len(a)/sr,2),mx,' '.join(f'{x[0]}@{x[1]}' for x in ws),flush=True)
json.dump(W,open(S+'words3.json','w'))
