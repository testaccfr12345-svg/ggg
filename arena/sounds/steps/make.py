import wave,numpy as np,subprocess,json
K=['concrete','tile','wood','metal','gravel','water','grass','dirt','sand','snow','carpet','gear']; S='/tmp/claude-0/s/616169558719/scratchpad/sfx/out/steps/'; O=[]; P={}; R=None; at=0
for k in K:
    R=44100; x=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',S+k+'.wav','-ac','1','-ar','44100','-f','f32le','-'],capture_output=True).stdout,np.float32).astype(np.float64); c=b=0; L=int(round(6.4*R)); y=np.zeros(L); y[:min(L,len(x))]=x[:L]; P[k]=round(at/R,4); O.append(y); at+=L
    g=[np.abs(y[int((i*.8+.6)*R):int((i*.8+.795)*R)]).max() for i in range(8)]; print(k,c,b,R,len(x)/R,'peak %.2f'%np.abs(y).max(),'gap max %.4f'%max(g))
x=np.concatenate(O); q=wave.open('steps.wav','wb'); q.setnchannels(1); q.setsampwidth(2); q.setframerate(R); q.writeframes((np.clip(x,-1,1)*32767).astype(np.int16).tobytes()); q.close(); subprocess.run('ffmpeg -y -v error -i steps.wav -c:a libvorbis -q:a 5 -ar 44100 steps.ogg',shell=True,check=True); json.dump(P,open('starts.json','w')); print(P,len(x)/R)
d=subprocess.run('ffmpeg -v error -i steps.ogg -ac 1 -ar %d -f f32le -'%R,shell=True,capture_output=True).stdout; z=np.frombuffer(d,np.float32); n=min(len(z),len(x)); c=np.fft.irfft(np.fft.rfft(x[:n])*np.conj(np.fft.rfft(z[:n]))); print('shift samples',int(np.argmax(c)),'len diff',len(z)-len(x))
