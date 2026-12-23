import json,sys
D='/home/user/ggg/the-horizon/'
its=json.load(open('/tmp/claude-0/s/616169558719/scratchpad/crea/items.json')) if not __import__('os').path.exists(D+'admin/items.json') else json.load(open(D+'admin/items.json'))
json.dump(its,open(D+'admin/items.json','w'))
tools='stone_axe stone_pickaxe stone_spear wooden_club stone_sword torch bow stone_arrows wooden_shield building_hammer map compass grappling_hook iron_sword cutlass captain_cutlass iron_spear metal_axe metal_pickaxe knife fishing_rod hoe wooden_bucket bucket_sand bucket_seawater bear_trap building_plan'.split()
build='high_stone_wall high_wood_wall high_stone_gate high_wood_gate wood_barricade crafting_table campfire forge drying_rack compost_bin preserving_box fish_trap chest big_chest wooden_sign wall_torch ground_torch bed sleeping_mat wooden_table chair cooking_pot rain_collector armor_stand barrel_storage barrel_water vault'.split()
food='cup_clean cup_sea raw_meat cooked_meat spoiled_food jerky spoiled_jerky berries bread soup carrot potato bandage'.split()
def kind(i):
    if i in tools: return 'Tools'
    if i in build: return 'Build'
    if i in food or i.startswith(('raw_','cooked_')): return 'Food'
    if i=='goggles' or i.startswith(('hide_','fur_','metal_')) and i.split('_')[1] in('helmet','chest','gloves','legs','boots'): return 'Armor'
    return 'Parts'
items=';'.join('|'.join([i['id'],i['name'],i.get('img') or '',kind(i['id'])]) for i in its)
assert '"' not in items
animals='Land:Bear,Beaver,Boar,Buffalo,Camel,Capybara,Chimpanzee,Cockroach,Cow,Deer,Elephant,Giraffe,Goat,Hippo,Lion,Panda,Pig,Rabbit,Rat,Reindeer,Snake,Squirrel,Tiger,Wolf;Sea:Crab,Crocodile,Dolphin,Fish,Octopus,Orca,Penguin,Seal,Shark,Starfish,Walrus,Whale;Birds:Dove,Eagle,Hen;Zombies:Zombie;'
names=' '.join(json.load(open(D+'design/admin/icon_names.json')))
test=sys.argv[1] if len(sys.argv)>1 else 'false'; sheet=sys.argv[2] if len(sys.argv)>2 else 'rbxassetid://0'
s=''.join(open(D+'admin/part%d.lua'%k).read() for k in(1,2,3))
for a,b in(('@TEST@',test),('@SHEET@',sheet),('@ICONS@',names),('@ITEMS@',items),('@ANIMALS@',animals)): assert a in s,a; s=s.replace(a,b)
out=sys.argv[3] if len(sys.argv)>3 else D+'roblox/HorizonAdmin.client.lua'
open(out,'w').write(s)
import collections;print(len(s),collections.Counter(x.split('|')[3] for x in items.split(';')),sum(len(x.split(':')[1].split(',')) for x in animals.strip(';').split(';')))
