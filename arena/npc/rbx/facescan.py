import json, urllib.request, time, concurrent.futures as cf, sys
def chk(i):
    for _ in range(3):
        try:
            d=json.load(urllib.request.urlopen(f'https://economy.roblox.com/v2/assets/{i}/details',timeout=10))
            if d.get('AssetTypeId')==18 and (d.get('Creator') or {}).get('Name')=='Roblox': return (i,d.get('Name'))
            return None
        except urllib.error.HTTPError as e:
            if e.code==429: time.sleep(2); continue
            return None
        except Exception: return None
centers=[int(x) for x in sys.argv[1:]]
ids=[i for c in centers for i in range(c-150,c+150)]
out=[]
with cf.ThreadPoolExecutor(12) as ex:
    for r in ex.map(chk, ids):
        if r: out.append(r)
for i,n in sorted(set(out)): print(i,n)
