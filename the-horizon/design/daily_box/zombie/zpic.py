from PIL import Image,ImageFilter
z=Image.open('../zp/d_cut.png'); pad=Image.new('RGBA',(z.width+60,z.height+60)); pad.alpha_composite(z,(30,30))
al=pad.getchannel('A').filter(ImageFilter.GaussianBlur(8)); e=Image.new('RGBA',pad.size,(12,12,10,0)); e.putalpha(al.point(lambda v:int(v*.6))); e.alpha_composite(pad); e.save('zombie_pic.png')
