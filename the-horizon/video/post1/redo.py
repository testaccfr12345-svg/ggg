import sys;sys.path.insert(0,'/tmp/claude-0/s/616169558719/scratchpad/promo/voice')
from say import *
k=Kokoro(S+'kokoro.onnx',S+'voices.bin');a,sr=k.create("by hunting. Crafting. And building a base.",voice='am_fenrir',speed=1.12,lang='en-us');e=np.abs(a);w=np.where(np.convolve(e,np.ones(240)/240,'same')>.006)[0];a=a[max(0,w[0]-400):w[-1]+900]
q=np.convolve(np.abs(a),np.ones(480)/480,'same')<.004;o=[];r=0
for i in range(len(a)):
    r=r+1 if q[i] else 0
    if r<int(.13*sr):o.append(a[i])
sf.write(S+'am_fenrir_4.wav',np.array(o,'f4'),sr);print(len(a)/sr,len(o)/sr)
