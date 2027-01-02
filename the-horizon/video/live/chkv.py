import json,soundfile as sf,numpy as np
from faster_whisper import WhisperModel
D='/tmp/claude-0/s/616169558719/scratchpad/promo/voice/liam/';m=WhisperModel('base.en',device='cpu',compute_type='int8',cpu_threads=4,local_files_only=True)
for k in 'ab':
    W=json.load(open(D+f'w_{k}.json'))
    for i in range(14):
        a,sr=sf.read(D+f'{k}_{i}.wav');b=np.interp(np.linspace(0,len(a)-1,int(len(a)*16000/sr)),np.arange(len(a)),a).astype('f4');b=np.concatenate([b,np.zeros(8000,'f4')])
        ws=[(x.word.strip(),round(float(x.start),2)) for s in m.transcribe(b,word_timestamps=True,beam_size=3)[0] for x in s.words]
        print(k,i,round(len(a)/sr,2),' '.join(f'{x}@{t}' for x,t in ws),'| el',' '.join(str(x[1]) for x in W[i]),flush=True)
