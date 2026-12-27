import sys,json,numpy as np,soundfile as sf
sys.path.insert(0,'/tmp/claude-0/s/616169558719/scratchpad/promo/voice')
from kokoro_onnx import Kokoro
from faster_whisper import WhisperModel
S='/tmp/claude-0/s/616169558719/scratchpad/promo/voice/'
L=[("Actually good Roblox games to play!",1.18),("You and your friends wake up on an island, with nothing.",1.16),("Not even shoes.",1.05),("So you punch a tree, like that's normal.",1.14),("Then a bear shows up,",1.12),("and your best friend leaves you behind.",1.12),("So you craft a bow, build a base,",1.12),("and feel like a king!",1.08),("For five seconds.",1.0),("Because here come the pirates!",1.12),("So you jump on a raft, and sail to the next island.",1.18),("And this game is called, The Horizon.",1.14)]
k=Kokoro(S+'kokoro.onnx',S+'voices.bin');m=WhisperModel('base.en',device='cpu',compute_type='int8',cpu_threads=4,local_files_only=True);W=[];tot=0
for i,(t,sp) in enumerate(L):
    a,sr=k.create(t,voice='am_fenrir',speed=sp,lang='en-us');w=np.where(np.convolve(np.abs(a),np.ones(240)/240,'same')>.006)[0];a=a[max(0,w[0]-400):w[-1]+900]
    q=np.convolve(np.abs(a),np.ones(480)/480,'same')<.004;o=[];r=0
    for j in range(len(a)):
        r=r+1 if q[j] else 0
        if r<int(.13*sr):o.append(a[j])
    a=np.array(o,'f4');sf.write(S+f'b_{i}.wav',a,sr);tot+=len(a)/sr
    b=np.interp(np.linspace(0,len(a)-1,int(len(a)*16000/sr)),np.arange(len(a)),a).astype('f4');b=np.concatenate([b,np.zeros(8000,'f4')])
    ws=[(x.word.strip(),float(round(x.start,2)),float(round(x.end,2))) for s in m.transcribe(b,word_timestamps=True,beam_size=3)[0] for x in s.words];W.append(ws);print(i,round(len(a)/sr,2),' '.join(f'{x[0]}@{x[1]}' for x in ws))
json.dump(W,open(S+'words2.json','w'));print('total',round(tot,2))
