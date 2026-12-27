import sys,numpy as np,soundfile as sf
from kokoro_onnx import Kokoro
S='/tmp/claude-0/s/616169558719/scratchpad/promo/voice/'
L=["Actually good Roblox games to play!","In this game, you and your friends are stuck on an island,","and you have to survive with nothing but your hands.","Your main goal is to stay alive,","by hunting, crafting, and building a base.","Then you build a raft, and sail to new islands.","But watch out for the pirates, or else.","And this game is called, The Horizon."]
if __name__=='__main__':
    k=Kokoro(S+'kokoro.onnx',S+'voices.bin');v=sys.argv[1];sp=float(sys.argv[2])
    for i,t in enumerate(L):
        a,sr=k.create(t,voice=v,speed=sp,lang='en-us');e=np.abs(a);w=np.where(np.convolve(e,np.ones(240)/240,'same')>.006)[0];a=a[max(0,w[0]-400):w[-1]+900]
        sf.write(S+f'{v}_{i}.wav',a,sr);print(v,i,round(len(a)/sr,2),flush=True)
