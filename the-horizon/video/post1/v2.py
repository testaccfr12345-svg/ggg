import sys,os,json,subprocess,numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageFilter
S='/tmp/claude-0/s/616169558719/scratchpad/promo/';A='/home/user/ggg/the-horizon/design/';W,H,FPS,SR=1080,1920,30,48000
WD=json.load(open(S+'voice/words2.json'));GAP=[.30,.12,.40,.18,.05,.30,.05,.28,.45,.24,.24,0]
def load(p,sr=SR):return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',p,'-ac','1','-ar',str(sr),'-f','f32le','-'],capture_output=True).stdout,'f4').copy()
V=[load(S+f'voice/b_{i}.wav') for i in range(12)];T=[];t=.16
for a,g in zip(V,GAP):T.append(t);t+=len(a)/SR+g
END=round(t+1.6,2);at=lambda l,k:T[l]+WD[l][k][1];LAST=lambda l:T[l]+len(V[l])/SR
G=(38,240,48);R_=(255,70,60);Y=(255,214,64);WH=(255,255,255)
CAP=[(1,0,4,{}),(1,4,9,{}),(1,9,11,{10:Y}),(2,0,3,{2:Y}),(3,0,5,{4:Y}),(3,5,8,{}),(4,0,3,{2:R_}),(4,3,5,{}),(5,0,4,{}),(5,4,7,{6:Y}),(6,0,5,{4:Y}),(6,5,8,{7:Y}),(7,0,5,{4:G}),(8,0,3,{}),(9,0,3,{}),(9,3,5,{4:R_}),(10,0,3,{}),(10,3,6,{5:Y}),(10,6,8,{}),(10,8,11,{}),(11,0,5,{})]
CLIP=[('beach, slowly look around','base',900),('you and your friend stand on the beach','base',520),('look at bare feet','cave',1100),('punch a tree','cave',800),('a bear runs at you','under',700),('your friend runs away','base',1150),('shoot the bow','under',1100),('place a wall','cave',500),('stand on top of your base','base',760),('pirates run at you','cave',950),('sail on the raft','under',900),('you both walk to the camera','base',1000)]
CUT=[0,at(1,0),at(2,0),at(3,0),at(4,0),at(5,0),at(6,0),at(6,5),at(7,0),at(9,0),at(10,0),at(11,0)];CUT=[0]+[round(c-.06,3) for c in CUT[1:]]+[END]
FRZ=at(8,0)-.08;PIR=at(9,4)-.02;CARD=at(11,5)-.05;SHOE=at(2,2);BYE=at(5,4)-.05;KING=at(7,4)-.08
def F(n,sz):return ImageFont.truetype(S+'fonts/'+n+'.ttf',sz)
ease=lambda x:1-(1-min(1,max(0,x)))**3
def shadowed(words,f,st,sp=None):
    d=ImageDraw.Draw(Image.new('L',(1,1)));sp=d.textlength(' ',font=f) if sp is None else sp;ws=[d.textlength(w,font=f) for w,_ in words];a,b=f.getmetrics();tw=int(sum(ws)+sp*(len(ws)-1));w,h=tw+2*st+40,a+b+2*st+40
    o=Image.new('RGBA',(w,h));dr=ImageDraw.Draw(o);x=st+20;P=[]
    for (tx,c),q in zip(words,ws):P.append((x,tx,c));x+=q+sp
    for x,tx,c in P:dr.text((x,st+20),tx,font=f,fill=(0,0,0,255),stroke_width=st,stroke_fill=(0,0,0,255))
    s=o.filter(ImageFilter.GaussianBlur(6));s.alpha_composite(o);dr=ImageDraw.Draw(s)
    for x,tx,c in P:dr.text((x,st+20),tx,font=f,fill=c+(255,))
    b=ImageDraw.Draw(Image.new('L',(1,1))).textbbox((0,st+20),'HX' if words[0][0].isupper() else 'hx',font=f);return s,(b[1]+b[3])/2
def fit(txt,n,width):
    d=ImageDraw.Draw(Image.new('L',(1,1)));z=40
    while d.textlength(txt,font=F(n,z+1))<=width:z+=1
    return F(n,z)
def fade(im,a):
    if a>=1:return im
    q=im.copy();q.putalpha(im.getchannel('A').point(lambda v:int(v*max(0,a))));return q
def build():
    P={k:Image.eval(Image.open(A+f'thumb_title/{k}.png').convert('RGB'),lambda x:int(x*.72)) for k in('base','cave','under')}
    f=F('A_125_900',54);C=[]
    for i,(l,a,b,col) in enumerate(CAP):
        ws=[(WD[l][k][0].lower().strip('.,!?'),col.get(k,WH)) for k in range(a,b)];t1=at(CAP[i+1][0],CAP[i+1][1])-.03 if i+1<len(CAP) else CARD+.05;C.append((at(l,a)-.03,min(t1,T[l]+WD[l][b-1][2]+.38),)+shadowed(ws,f,7,20))
    f1,f2,f3=fit('ACTUALLY GOOD','Rubik_700',772),fit('ROBLOX','Rubik_700',782),fit('GAMES TO PLAY','Rubik_700',732);d=ImageDraw.Draw(Image.new('L',(1,1)))
    x1,x3=(W-772)/2,(W-732)/2;ln=lambda s,f:d.textlength(s,font=f);TI=[]
    for k,tx,ff,x,y,c,st in((0,'ACTUALLY',f1,x1,820,WH,12),(1,'GOOD',f1,x1+ln('ACTUALLY ',f1),820,G,12),(2,'ROBLOX',f2,(W-782)/2,960,WH,15),(3,'GAMES',f3,x3,1096,WH,12),(4,'TO',f3,x3+ln('GAMES ',f3),1096,WH,12),(5,'PLAY',f3,x3+ln('GAMES TO ',f3),1096,WH,12)):
        im,cy=shadowed([(tx,c)],ff,st);TI.append((at(0,k),im,int(x-st-20),int(y-cy)))
    E={k:Image.open(S+k+'.png') for k in('cute','kiss')}
    card=Image.new('RGBA',(520,690));d=ImageDraw.Draw(card);d.rounded_rectangle((0,0,519,689),34,fill=(18,20,23,255));ic=Image.open(A+'icon/Icon_TheHorizon_1024.png').convert('RGB').resize((520,520),Image.LANCZOS);m=Image.new('L',(520,520),0);ImageDraw.Draw(m).rounded_rectangle((0,0,519,600),34,fill=255);card.paste(ic,(0,0),m);d.text((34,548),'The Horizon',font=F('A_100_800',52),fill=WH);d.text((34,618),'Survival on Roblox',font=F('A_100_500',32),fill=(176,180,186))
    L=[shadowed([(f'CLIP {i+1}: {c[0]}',Y)],F('A_100_700',34),4)[0] for i,c in enumerate(CLIP)]
    return P,C,TI,E,card,L
def frame(n,B):
    P,C,TI,E,card,L=B;t=n/FPS;i=max(k for k in range(len(CLIP)) if t>=CUT[k]-1e-6);u=(t-CUT[i])/(CUT[i+1]-CUT[i]);p=P[CLIP[i][1]];frz=FRZ<=t<CUT[9]
    if frz:u=(FRZ-CUT[8])/(CUT[9]-CUT[8])
    z=(1.75-.55*ease(t/1.0)) if i==0 else 1.10+.07*u+.10*(1-ease((t-CUT[i])/.22))
    if frz:z+=.16*(t-FRZ)
    if t>=SHOE and i==2:z+=.22*ease((t-SHOE)/.12)
    sx=sy=0
    if t>=PIR and i==9:k=26*max(0,1-(t-PIR)/.45);z+=.16*ease((t-PIR)/.1);sx,sy=k*np.sin(t*92),k*np.cos(t*77)
    cw,ch=607/z,1080/z;cx=CLIP[i][2]+(40*u if i%2 else -40*u);x=min(max(cx-cw/2+sx,0),1920-cw);yy=min(max(540-ch/2+sy,0),1080-ch);im=p.resize((W,H),Image.BICUBIC,box=(x,yy,x+cw,yy+ch))
    if i==0 and t<.55:im=im.filter(ImageFilter.GaussianBlur(26*(1-t/.55)))
    if frz:g=im.convert('L').convert('RGB');im=Image.blend(im,g,min(1,(t-FRZ)/.1))
    im=im.convert('RGBA')
    if not os.environ.get('CLEAN'):im.alpha_composite(L[i],((W-L[i].width)//2,150))
    def ball(k,cx,cy,side,a,r=0):
        e=E[k];e=e.rotate(r,Image.BICUBIC) if r else e;q=cx+(1-a)*side*(cx+200 if side<0 else W-cx+200);xx=int(q-168);
        if -336<xx<W:bx=Image.new('RGBA',(W,H));bx.paste(e,(xx,int(cy-168)));im.alpha_composite(bx)
    if i==0:
        s=at(0,2)+.05;ball('cute',300,594,-1,ease((t-s)/.4),0);ball('kiss',782,1328,1,ease((t-s)/.4),0)
        for t0,l,X,Yy in TI:
            a=ease((t-t0+.03)/.1)
            if a>0:im.alpha_composite(fade(l,a),(X,Yy+int(12*(1-a))))
    else:
        for t0,t1,l,cy in C:
            if t0<=t<t1:im.alpha_composite(fade(l,min((t-t0)/.08,(t1-t)/.06,1)),((W-l.width)//2,int(1075-cy)))
    for k,s,e,cx,cy,sd in(('kiss',BYE,CUT[6],800,1390,1),('cute',KING,CUT[9],280,1390,-1)):
        if s<=t<e:ball(k,cx,cy,sd,ease((t-s)/.32),4*np.sin((t-s)*9))
    if t>=CARD:a=ease((t-CARD)/.25);im.alpha_composite(fade(card,a),((W-520)//2,int(540+26*(1-a))))
    return im.convert('RGB')
def mix():
    n=int(END*SR);m=np.zeros(n);x=np.arange(int(2.4*SR))/SR;b=np.sin(2*np.pi*np.cumsum(46+60*np.exp(-x*22))/SR)*np.exp(-x*2.4);b=np.tanh(b*2.8);r=np.random.default_rng(3);b=b*.85+np.convolve(r.standard_normal(len(x)),np.ones(60)/60,'same')*np.exp(-x*5)*1.1
    from scipy.signal import fftconvolve as cv
    ir=r.standard_normal(int(.9*SR))*np.exp(-np.arange(int(.9*SR))/SR*6);w=np.convolve(cv(b,ir)[:len(x)],np.ones(90)/90,'same');b=b+w/abs(w).max()*.4;b/=abs(b).max()
    def put(a,t,g):s=max(0,int(t*SR));a=a[:n-s];m[s:s+len(a)]+=a*g
    K='/tmp/claude-0/s/616169558719/scratchpad/kenney/x1/Audio/';pop=load(K+'drop_002.ogg');pop/=abs(pop).max();wh=load(S+'fs/169867.mp3');wh/=abs(wh).max();pk=np.argmax(np.convolve(abs(wh),np.ones(1200),'same'))/SR;ws=wh[int((pk-.22)*SR):int((pk+.35)*SR)];ws=ws*np.hanning(len(ws))**.4
    th=np.sin(2*np.pi*np.cumsum(70+110*np.exp(-x[:9600]*60))/SR)*np.exp(-x[:9600]*26)+r.standard_normal(9600)*np.exp(-x[:9600]*90)*.35
    v=np.zeros(n)
    for a,t in zip(V,T):s=int(t*SR);v[s:s+len(a)]+=a/np.sqrt((a[abs(a)>.01]**2).mean())*.13
    bed=load(S+'fs/531015.mp3')[int(6*SR):][:n];bed=bed/np.sqrt((bed**2).mean())*.018;e=np.ones(n);e[:int(.4*SR)]=np.linspace(0,1,int(.4*SR));e[-int(.8*SR):]=np.linspace(1,0,int(.8*SR));a,c=int(FRZ*SR),int((CUT[9])*SR);e[a:c]=0;e[a-1500:a]=np.linspace(1,0,1500)
    put(wh[:int(1.6*SR)],0,.18)
    for k in(1,2,3,5):put(pop,at(0,k)-.02,.26)
    put(ws,at(0,2)-.02,.16)
    for c in(1,4,5,6,8,10,11):put(ws,CUT[c]-.22,.12)
    put(b,SHOE-.01,.24);put(th,at(3,2)+.02,.4);put(th,at(3,4)+.02,.34);put(pop,at(6,4),.3);put(pop,at(6,7),.3);put(ws,BYE-.1,.14);put(b,PIR,.46);put(pop,CARD,.34)
    m+=v+bed*e;m=np.tanh(m*1.05);import soundfile as sf;sf.write(S+'out/mix2.wav',m.astype('f4'),SR);print('mix',END,round(float(abs(m).max()),2))
if __name__=='__main__':
    a=sys.argv
    if a[1]=='mix':print([round(c,2) for c in CUT]);mix();sys.exit()
    B=build()
    if a[1]=='chk':
        s=[frame(int(q*30),B).resize((270,480)) for q in(.5,1.35,2.1,SHOE+.3,BYE+.5,KING+.4,PIR+.1,CARD+1)];o=Image.new('RGB',(8*274,480));[o.paste(q,(j*274,0)) for j,q in enumerate(s)];o.save(S+'out/check2.jpg',quality=92);sys.exit()
    k,N=int(a[1]),int(a[2]);tot=int(END*FPS);p=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',f'{W}x{H}','-r',str(FPS),'-i','-','-c:v','libx264','-preset','veryfast','-crf','19','-pix_fmt','yuv420p','-threads','1',S+f'out/q{k}.mp4'],stdin=subprocess.PIPE)
    for n in range(tot*k//N,tot*(k+1)//N):p.stdin.write(frame(n,B).tobytes())
    p.stdin.close();print(k,'ok',p.wait())
