local F={}
F[1]=function() S.sky(8.8) S.tp(S.at(4,-20,125)) S.sched(1.8,function() S.animal("bear","SKM_Bear_Animations",S.w(-20,0,-3.5),1) end)
 S.sched(2.4,function() for _,m in ipairs(game:GetService("CollectionService"):GetTagged("Bear")) do if m:IsDescendantOf(WS) then S.bear=m end end end)
 S.sched(4.6,function() S.bear:SetAttribute("AttackTarget",P.UserId) S.bear:SetAttribute("AttackUntil",WS:GetServerTimeNow()+20) end) end
F[4]=function() S.sky(8.8) S.tp(S.at(-24,-70,0)) S.ship(-34,150,75) end
F[6]=function() S.sky(9.5) S.tp(S.at(-5.6,-29.2,0)) end
F[7]=function() S.sky(8.8) S.tp(S.at(-6.1,-37.6,180)) end
F[8]=function() S.sky(9.5) S.tp(S.at(6,-14,20)) S.sched(BT or 5.7,function() S.animal("bear","SKM_Bear_Animations",S.w(-4,0,-40),1) end) end
F[10]=function() S.sky(9.5) S.tp(S.at(0,-14,10)) S.give("planks",18) S.give("stone",9) S.give("rope",6) S.give("leaves",12) end
F[105]=function() S.sky(9.5) S.tp(S.at(0,-14,10)) S.give("stone_spear",1) end
F[11]=function() S.sky(15.5) S.tp(S.at(-24,-70,0)) S.base() end
F[13]=function() S.sky(15.5) S.tp(S.at(0,-34,180)) S.give("stone_spear",1) S.ship(-14,62,75) end
F[15]=function() S.sky(15.5) S.base() S.tp(S.at(-24,-70,0)) S.give("stone_spear",1) end
S.empty() F[SHOT]()
