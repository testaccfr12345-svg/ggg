import subprocess,json,re
from PIL import ImageFont
S='/tmp/claude-0/s/616169558719/scratchpad/';R='/home/user/ggg/the-horizon/'
f=ImageFont.truetype(R+'design/objectives/PatrickHand-Regular.ttf',1000)
W={chr(c):f.getlength(chr(c))/1354 for c in range(32,127)}
src=open(S+'adm/run.lua').read()
i=src.index('local K, S, UI, Q = _G_K'); src=src[:i]
tab='{'+','.join('[%d]=%.4f'%(ord(k),v) for k,v in W.items())+'}'
src+='''
local K,S,UI,Q=_G_K,_G_S,_G_UI,_G_Q
local CW=%s
local ts=game:GetService("TextService")
function ts:GetTextSize(t,size) local w,best=0,0 for i=1,#t do local b=string.byte(t,i) if b==10 then w=0 else w+=(CW[b] or .4)*size end best=math.max(best,w) end return Vector2.new(best,size) end
local function q(s) return '"'..string.gsub(string.gsub(string.gsub(tostring(s),'\\\\','\\\\\\\\'),'"','\\\\"'),'\\n','\\\\n')..'"' end
local function col(c) return c and string.format('"%%d,%%d,%%d"',c.R*255+.5,c.G*255+.5,c.B*255+.5) or 'null' end
local function dump(o) local u=function(v) return v and string.format("[%%g,%%g,%%g,%%g]",v.X.Scale,v.X.Offset,v.Y.Scale,v.Y.Offset) or "null" end
 local a=o.AnchorPoint local kids={} local cor,st,gr="null","null","false" for _,c in ipairs(o:GetChildren()) do if c.ClassName=="UICorner" then cor=string.format("[%%g,%%g]",c.CornerRadius.Scale,c.CornerRadius.Offset) elseif c.ClassName=="UIStroke" then st=tostring(c.Transparency) elseif c.ClassName=="UIGradient" then gr=c.Color and '"time"' or (c.Name~="EdgeFade" and '"sel"' or gr) elseif not ({UIScale=1,BindableEvent=1})[c.ClassName] and c.Visible then table.insert(kids,dump(c)) end end
 local ro=o.ImageRectOffset
 return string.format('{"c":%%s,"n":%%s,"p":%%s,"s":%%s,"a":[%%g,%%g],"b":%%g,"bc":%%s,"t":%%s,"ts":%%g,"tc":%%s,"tt":%%g,"xa":%%s,"wr":%%s,"img":%%s,"ro":[%%g,%%g],"ic":%%s,"it":%%g,"r":%%s,"st":%%s,"g":%%s,"z":%%g,"ph":%%s,"k":[%%s]}',q(o.ClassName),q(o.Name),u(o.Position),u(o.Size),a and a.X or 0,a and a.Y or 0,o.BackgroundTransparency,col(o.BackgroundColor3),q(o.Text),o.TextSize or 0,col(o.TextColor3),o.TextTransparency,q(o.TextXAlignment and o.TextXAlignment.Name or ""),o.TextWrapped and "true" or "false",q(o.Image or ""),ro and ro.X or 0,ro and ro.Y or 0,col(o.ImageColor3),o.ImageTransparency,cor,st,gr,o.ZIndex or 1,q(o.PlaceholderText or ""),table.concat(kids,",")) end
RUN(1) K.show(true) RUN(1)
local function snap(n) RUN(1) print("@@"..n.."@@"..dump(UI.window)) end
S.on.fly=true S.on.ghost=true S.on.freebuild=true for _,p in ipairs(S.paints) do p(true) end snap("1 Me")
K.goto(2) RUN(1) snap("2 Items") K.goto(3) RUN(1) snap("3 Animals")
S.weather="Storm" K.goto(4) snap("4 World") S.who=2 K.goto(5) snap("5 Players") UI.players.choose({id="all",name="Everyone",user="e"},UI.players.list.rows[1].f) snap("5b Everyone") S.who=2 K.goto(5) K.goto(7) RUN(1) UI.inventory.choose("bag",1) snap("6 Inventory") K.goto(6) snap("7 Servers")
K.goto(5) RUN(1) K.message("Big message","Send to everyone",function() end) snap("8 Big message") S.closeCover() RUN(1) K.goto(2) K.choose(UI.items.card,"Who gets it?",function() end) snap("9 Who gets it") K.goto(3,function() S.animalFor={id=2,kind="send"} end) snap("10 Send animal") K.ask("Remove all animals","Every animal and zombie in this world goes away.","Remove",function() end) snap("11 Ask")
'''%tab
open(S+'adm/dump.lua','w').write(src)
r=subprocess.run([S+'luau/luau',S+'adm/dump.lua'],capture_output=True,text=True,timeout=55)
if r.stderr: print(r.stderr[-800:])
P=[l[2:].split('@@',1) for l in r.stdout.splitlines() if l.startswith('@@')]
json.dump([[a,json.loads(b)] for a,b in P],open(S+'adm/dump.json','w'));print(len(P))
