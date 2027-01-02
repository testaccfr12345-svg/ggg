import sys,json,subprocess,numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageFilter
S='/tmp/claude-0/s/616169558719/scratchpad/promo/';A='/home/user/ggg/the-horizon/design/';W,H,FPS=1080,1920,30
sys.path.insert(0,S)
from sound import T,END
WD=json.load(open(S+'voice/words.json'))
def F(sz,wd=125,wg=900):return ImageFont.truetype(S+f'fonts/A_{wd}_{wg}.ttf',sz)
word=lambda l,k:T[l]+WD[l][k][1]
#           line, words, clip text, picture, crop centre from/to, zoom from/to
CAP=[(1,0,3),(1,3,7),(1,7,11),(2,0,3),(2,3,5),(2,5,7),(2,7,9),(3,0,3),(3,3,7),(4,0,2),(4,2,3),(4,3,7),(5,0,3),(5,3,5),(5,5,7),(5,7,10),(6,0,3),(6,3,6),(6,6,8),(7,0,3),(7,3,5)]
CUT=[(0,None,'the beach, camera flies out','base'),(1,0,'you + a friend on the beach','base'),(1,7,'the island seen from the water','under'),(2,0,'punching a tree','cave'),(3,0,'an animal runs at you','under'),(3,4,'shooting an animal with the bow','base'),(4,2,'crafting an axe','cave'),(4,4,'placing walls and a roof','under'),(5,0,'on the raft, sailing','base'),(5,5,'a new island comes closer','under'),(6,0,'pirates run at you','cave'),(7,0,'you walk to the camera','base')]
cut=[0 if k is None else round(word(l,k)-.06,3) for l,k,_,_ in CUT]+[END]
PIR=word(6,5)-.03;CARD=word(7,5)-.05
json.dump({'whoosh':[cut[1],cut[3],cut[5],cut[8],cut[10],cut[11]],'boom':PIR,'card':CARD,'cuts':cut},open(S+'out/cuts.json','w'))
def label(t,f,fill=(255,255,255),st=7):
    d=ImageDraw.Draw(Image.new('L',(1,1)));b=d.textbbox((0,0),t,font=f,stroke_width=st);w,h=b[2]-b[0]+40,b[3]-b[1]+50;o=Image.new('RGBA',(w,h),(0,0,0,0));ImageDraw.Draw(o).text((20-b[0],18-b[1]),t,font=f,fill=(0,0,0,255),stroke_width=st,stroke_fill=(0,0,0,255));sh=o.filter(ImageFilter.GaussianBlur(7));s=Image.new('RGBA',(w,h),(0,0,0,0));s.alpha_composite(sh,(0,5) if False else (0,0));s.alpha_composite(o);ImageDraw.Draw(s).text((20-b[0],18-b[1]),t,font=f,fill=fill+(255,));return s
def fade(im,a):
    if a>=1:return im
    q=im.copy();q.putalpha(im.getchannel('A').point(lambda v:int(v*max(0,a))));return q
ease=lambda x:1-(1-min(1,max(0,x)))**3
def build():
    PIC={k:Image.open(A+f'thumb_title/{k}.png').convert('RGB') for k in('base','cave','under')}
    PIC={k:Image.eval(v,lambda x:int(x*.72)) for k,v in PIC.items()};f=F(54);caps=[]
    for i,(l,a,b) in enumerate(CAP):
        t=' '.join(w[0] for w in WD[l][a:b]).lower().strip('.,!').replace(',','');t0=word(l,a)-.04;n=CAP[i+1] if i+1<len(CAP) else None;t1=word(n[0],n[1])-.04 if n else CARD+.1;caps.append((t0,min(t1,T[l]+WD[l][b-1][2]+.35),label(t,f)))
    y=(233,185,73);w=(255,255,255);wr=WD[0];TI=[(T[0]+wr[0][1],label('ACTUALLY',F(84,100),w,9),0,0),(T[0]+wr[1][1],label('GOOD',F(84,100),y,9),1,0),(T[0]+wr[2][1],label('ROBLOX',F(172,112),w,13),0,1),(T[0]+wr[3][1],label('GAMES TO PLAY',F(84,104),w,9),0,2)]
    card=Image.new('RGBA',(520,690),(0,0,0,0));d=ImageDraw.Draw(card);d.rounded_rectangle((0,0,519,689),34,fill=(18,20,23,255));ic=Image.open(A+'icon/Icon_TheHorizon_1024.png').convert('RGB').resize((520,520),Image.LANCZOS);m=Image.new('L',(520,520),0);md=ImageDraw.Draw(m);md.rounded_rectangle((0,0,519,600),34,fill=255);card.paste(ic,(0,0),m);d.text((34,548),'The Horizon',font=F(52,100,800),fill=(255,255,255));d.text((34,618),'Survival on Roblox',font=F(32,100,500),fill=(176,180,186))
    return PIC,caps,TI,card
def frame(n,R):
    PIC,caps,TI,card=R;t=n/FPS;i=max(k for k in range(len(CUT)) if t>=cut[k]-1e-6);u=(t-cut[i])/(cut[i+1]-cut[i]);p=PIC[CUT[i][3]]
    z=(1.75-.55*ease(t/1.0)) if i==0 else 1.12+.10*u;cw,ch=607/z*1.0,1080/z;cx=[960,560,1250,820,1100,1380][i%6]+(40*u if i%2 else -40*u);cy=540;x=min(max(cx-cw/2,0),1920-cw);yy=min(max(cy-ch/2,0),1080-ch)
    im=p.resize((W,H),Image.BICUBIC,box=(x,yy,x+cw,yy+ch))
    if i==0 and t<.55:im=im.filter(ImageFilter.GaussianBlur(26*(1-t/.55)))
    im=im.convert('RGBA');fs=label(f'CLIP {i+1}: {CUT[i][2]}',F(34,100,700),(233,185,73),4) if (i not in LAB) else LAB[i];LAB[i]=fs;im.alpha_composite(fs,((W-fs.width)//2,150))
    if i==0:
        for t0,l,c,r in TI:
            a=ease((t-t0+.03)/.12)
            if a<=0:continue
            wa,wg=TI[0][1].width,TI[1][1].width;X0=(W-(wa+wg-44))//2;X=X0 if (r==0 and c==0) else X0+wa-44 if r==0 else (W-l.width)//2;Y=[770,850,1040][r];q=fade(l,a);im.alpha_composite(q,(X,int(Y+14*(1-a))))
    else:
        for t0,t1,l in caps:
            if t0<=t<t1:
                a=min((t-t0)/.09,(t1-t)/.07,1);im.alpha_composite(fade(l,a),((W-l.width)//2,1040))
    if t>=CARD:a=ease((t-CARD)/.25);q=fade(card,a);im.alpha_composite(q,((W-520)//2,int(560+26*(1-a))))
    return im.convert('RGB')
LAB={}
if __name__=='__main__':
    if sys.argv[1]=='cuts':print(cut,PIR,CARD,END);sys.exit()
    k,N=int(sys.argv[1]),int(sys.argv[2]);R=build();tot=int(END*FPS);a,b=tot*k//N,tot*(k+1)//N
    p=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',f'{W}x{H}','-r',str(FPS),'-i','-','-c:v','libx264','-preset','veryfast','-crf','19','-pix_fmt','yuv420p','-threads','1',S+f'out/p{k}.mp4'],stdin=subprocess.PIPE)
    for n in range(a,b):p.stdin.write(frame(n,R).tobytes())
    p.stdin.close();p.wait();print(k,'ok',b-a)
