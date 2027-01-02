import json,soundfile as sf,numpy as np
from faster_whisper import WhisperModel
S='/tmp/claude-0/s/616169558719/scratchpad/promo/voice/'
m=WhisperModel('base.en',device='cpu',compute_type='int8',cpu_threads=4,local_files_only=True);o=[]
for i in range(8):
    a,sr=sf.read(S+f'am_fenrir_{i}.wav');n=int(len(a)*16000/sr);b=np.interp(np.linspace(0,len(a)-1,n),np.arange(len(a)),a).astype('float32')
    b=np.concatenate([b,np.zeros(8000,'float32')])
    w=[(x.word.strip(),round(x.start,2),round(x.end,2)) for s in m.transcribe(b,word_timestamps=True,beam_size=3)[0] for x in s.words];o.append(w);print(i,round(len(a)/sr,2),w)
json.dump(o,open(S+'words.json','w'))
