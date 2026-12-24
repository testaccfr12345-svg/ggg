import json,sys
G="1568885595869151345";CAT_T,CAT_V="1568885597777436752","1568885597777436753";GEN="1568885597777436754"
J=json.load(open(sys.argv[1]));VOICE=sys.argv[2]
B=lambda *n:str(sum(1<<x for x in n))
VIEW,SEND,REACT,MENTION=10,11,6,17;THREADS=(35,36,38)
ops=[]
def op(m,p,b=None,**k):
    o={"method":m,"path":p};
    if b is not None:o["body"]=b
    o.update(k);ops.append(o)
C=lambda h:int(h[1:],16);key=lambda s:"r_"+s.lower().replace(" ","_")
base=2248473465835073&~(1<<MENTION)
op("PATCH",f"/guilds/{G}/roles/{G}",{"permissions":str(base)})
mod=B(1,2,7,13,22,23,24,27,34,40,51)
perm={"Moderator":mod}
for n in reversed(J["pings"]):op("POST",f"/guilds/{G}/roles",{"name":n,"permissions":"0","mentionable":False},save=key(n))
for n,c in reversed(J["roles"]):op("POST",f"/guilds/{G}/roles",{"name":n,"color":C(c),"hoist":n!="Survivor","permissions":perm.get(n,"0"),"mentionable":False},save=key(n))
op("POST",f"/guilds/{G}/roles",{"name":"Bot","color":C("#E9B949"),"permissions":"0"},save="r_bot")
R=lambda n,a="0",d="0":{"id":"{{%s}}"%key(n) if n!="all" else G,"type":0,"allow":a,"deny":d}
post=B(SEND,38,MENTION)
def read(react):return [R("all","0",B(SEND,*THREADS,*(() if react else (REACT,))))]+([R("Owner",post),R("Developer",post)] if react else [])
staff=[R("all","0",B(VIEW)),R("Owner",B(VIEW)),R("Developer",B(VIEW)),R("Moderator",B(VIEW))]
OV={"welcome":read(0),"rules":read(0),"announcements":read(1),"update-log":read(1),"sneak-peeks":read(1),"creator-chat":staff+[R("YouTuber",B(VIEW))],"staff-chat":staff,"mod-log":staff}
TOP={"welcome":"Start here","rules":"Short and simple","announcements":"Big news about the game","update-log":"Every change to the game","sneak-peeks":"See what is coming next","find-a-team":"Find people to play with","screenshots":"Show your best pictures","clips":"Post your videos","off-topic":"Talk about anything else","tips-and-help":"Ask for help or share a trick","suggestions":"One idea per post. Search first, someone may have posted it already.","bug-reports":"Say what happened, what you were doing, and if you are on mobile, PC or console.","creator-chat":"For YouTubers only","staff-chat":"Staff only","mod-log":"Discord sends safety notices here"}
ck=lambda n:"c_"+n.split(" (")[0].lower().replace("-","_")
order=[]
op("PATCH",f"/channels/{CAT_T}",{"name":"COMMUNITY"});op("PATCH",f"/channels/{CAT_V}",{"name":"VOICE"})
cats={"COMMUNITY":CAT_T,"VOICE":CAT_V}
late=[]
for cat,l in J["channels"]:
    if cat not in cats:
        b={"name":cat,"type":4}
        if cat in("CREATORS","STAFF"):b["permission_overwrites"]=OV["creator-chat" if cat=="CREATORS" else "staff-chat"]
        op("POST",f"/guilds/{G}/channels",b,save="k_"+cat.lower().replace(" ","_"));cats[cat]="{{k_%s}}"%cat.lower().replace(" ","_")
    for n,k in l:
        if n=="general":order.append(GEN);continue
        if n=="Campfire":op("PATCH",f"/channels/{VOICE}",{"name":"Campfire"});order.append(VOICE);continue
        b={"name":n.split(" (")[0],"type":{"voice":2,"forum":15}.get(k,0),"parent_id":cats[cat]}
        if n in TOP:b["topic"]=TOP[n]
        if n in OV:b["permission_overwrites"]=OV[n]
        if "max" in n:b["user_limit"]=int(n.split("(")[1][0])
        order.append("{{%s}}"%ck(n));o=(("POST",f"/guilds/{G}/channels",b),{"save":ck(n)});(late if k=="forum" else ops).append(o if k=="forum" else {"method":"POST","path":o[0][1],"body":b,"save":ck(n)})
op("PATCH",f"/guilds/{G}",{"features":["COMMUNITY"],"rules_channel_id":"{{c_rules}}","public_updates_channel_id":"{{c_mod_log}}","safety_alerts_channel_id":"{{c_mod_log}}","verification_level":1,"explicit_content_filter":2,"default_message_notifications":1,"preferred_locale":"en-US"},save="guild")
for n in("announcements","update-log"):op("PATCH","/channels/{{%s}}"%ck(n),{"type":5})
for a,k in late:op(*a,**k)
op("PATCH",f"/guilds/{G}/channels",[{"id":cats[c],"position":i} for i,(c,_) in enumerate(J["channels"])]+[{"id":x,"position":i} for i,x in enumerate(order)])
op("PATCH","/users/@me",{"avatar":"@data:discord/avatar.jpg"});op("PATCH",f"/guilds/{G}/members/@me",{"nick":"The Horizon"});op("PUT",f"/guilds/{G}/members/1585689023291330682/roles/{{{{r_bot}}}}",{})
w=J["welcome"]
def msg(ch,img,text):
    op("POST","/channels/{{%s}}/messages"%ck(ch),{"flags":32768,"allowed_mentions":{"parse":[]},"components":[{"type":17,"accent_color":C("#E9B949"),"components":[{"type":12,"items":[{"media":{"url":"attachment://"+img}}]},{"type":10,"content":text}]}]},files=["discord/"+img])
msg("welcome","welcome.jpg",f"{w[0]}\n{w[1]}\n\n"+"\n".join("<#{{%s}}> %s"%(ck(a[1:]),t) for a,t in w[2]))
msg("rules","rules.jpg","\n\n".join(f"**{i+1}. {a}**\n{t}" for i,(a,t) in enumerate(J["rules"]))+"\n\nBreak a rule: warning, then timeout, then ban.")
msg("update-log","updates.jpg","Every change to the game gets posted here.")
S="{{r_survivor}}";o=lambda i,t,r:{"id":str(i),"title":t,"description":None,"role_ids":r,"channel_ids":[]}
pub=[GEN if n=="general" else "{{%s}}"%ck(n) for c,l in J["channels"] if c in("START HERE","COMMUNITY","THE GAME") for n,_ in l]
op("PUT",f"/guilds/{G}/onboarding",{"enabled":True,"mode":0,"default_channel_ids":pub,"prompts":[{"id":"1","type":0,"title":"What do you play on?","single_select":False,"required":True,"in_onboarding":True,"options":[o(i+10,n,["{{%s}}"%key(n),S]) for i,n in enumerate(J["pings"][2:])]},{"id":"2","type":0,"title":"Want a ping for these?","single_select":False,"required":False,"in_onboarding":True,"options":[o(i+20,n.replace(" pings","s"),["{{%s}}"%key(n)]) for i,n in enumerate(J["pings"][:2])]}]})
json.dump(ops,open(sys.argv[3],"w"));print(len(ops),"ops",len(json.dumps(ops)),"chars")
