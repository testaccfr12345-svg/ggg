# the spear alone, lit from one side, for the flat print: cut.py <px> <out.png>
import sys; sys.path.insert(0,'/home/user/ggg/the-horizon/design/discord/logo'); from rock import *
L,sx,W=GL.word(); FW=W/.86; spear(FW*.87,0,0,-FW*.87/2,1.80,58.,0.); m,t,b=new('w',1.,0.); b.inputs['Base Color'].default_value=(.8,.8,.8,1)
light('SUN',(-3,-3.2,1.2),(0,0,0),3.4,(1,1,1),.02); world((1,1,1),.05); camera((0,-26,0),(0,0,0),36*26/FW); s.render.film_transparent=True; s.render.image_settings.color_mode='RGBA'
render(int(sys.argv[1]),32,sys.argv[2],2); s.view_settings.view_transform='Standard'
