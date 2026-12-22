import json,urllib.request,concurrent.futures as cf,io,os
from PIL import Image
T={'male_hat_c':101740371521201,'male_hat_r':133550844717171,'male_body_c':85382503616717,'male_body_n':100618517006755,'male_body_r':132668576894685,'male_larm_c':110031074148415,'male_rarm_c':133899687373926,'male_face':125259098039410,
'cave2_hat_c':138544653786189,'cave2_hat_r':84369774228448,'cave2_body_c':126662545459429,'cave2_body_n':132159601733578,'cave2_body_r':96924568256581,'cave2_rarm_c':117277176385432,'cave2_rarm_n':138609963587804,'cave2_face':1928771830,
'mc_t_c':124060353988120,'mc_t_r':87176733635982,'mc_body_c':99272768304572,'mc_body_n':86950455725818,'mc_lleg_c':134286428580239,'mc_rleg_c':108420293501686,'mc_face':118199000695572,
'mc2_hat_c':103447031742284,'mc2_hat_r':111465859071925,'mc2_body_c':91141394712007,'mc2_body_n':113443912712163,'mc2_lleg_c':104212553243199,'mc2_rleg_c':102863196980534,'mc2_face':81656992192630,
'spear_c':104031218240461,'spear_n':111391586895248,'spear_r':100442797342490,'club_c':115063274582576,'club_n':82318975894007,'club2_c':79469504716029}
need={k:v for k,v in T.items() if not os.path.exists('tex/%s.png'%k)}
if need:
    ids=','.join(str(v) for v in need.values()); d=json.loads(urllib.request.urlopen('https://thumbnails.roblox.com/v1/assets?assetIds=%s&size=700x700&format=Png&isCircular=false'%ids,timeout=20).read())['data']; U={x['targetId']:(x['state'],x.get('imageUrl')) for x in d}
    def g(k):
        st,u=U[T[k]]
        if st!='Completed' or not u: return k,st
        im=Image.open(io.BytesIO(urllib.request.urlopen(u,timeout=20).read())); im.save('tex/%s.png'%k); return k,'ok'
    print([r for r in cf.ThreadPoolExecutor(10).map(g,need) if r[1]!='ok'],len(need))
W=Image.new('RGB',(9*160,((len(T)+8)//9)*160),(70,95,85))
for i,k in enumerate(T):
    if os.path.exists('tex/%s.png'%k):
        im=Image.open('tex/%s.png'%k).convert('RGBA').resize((156,156)); W.paste(im,((i%9)*160+2,(i//9)*160+2),im)
W.save('tex_sheet.jpg',quality=88); print(W.size)
