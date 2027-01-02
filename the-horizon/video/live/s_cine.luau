S.empty() S.sky(HOUR or 9.5)
S.tp(S.at(-24,-70,0))
if BASE then S.base() end
if SHIP then S.ship(SHIP[1],SHIP[2],SHIP[3]) print("SRV ship",S.shipm.model:GetPivot().Position-O,S.shipm.model:GetExtentsSize()) end
