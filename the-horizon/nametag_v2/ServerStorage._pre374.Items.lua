local Shared = {}

Shared.BACKPACK_SLOTS = 24
Shared.HOTBAR_SLOTS = 6
Shared.QUEUE_MAX = 8
Shared.STACK_MAX = 100
Shared.WEAR_SLOTS = { "Helmet", "Chest", "Gloves", "Legs", "Boots" }
Shared.EQUIP_SOUNDS = { leather = "rbxassetid://120254430870868", fur = "rbxassetid://87340736324207", iron = "rbxassetid://86891766533065" }

Shared.ITEMS = {
	planks = { Name = "Planks", Image = "rbxassetid://129088461418397" },
	stone = { Name = "Stone", Image = "rbxassetid://122804890575974" },
	leaves = { Name = "Leaves", Image = "rbxassetid://82470519762109" },
	rope = { Name = "Rope", Image = "rbxassetid://81966258522603", Desc = "Used in most tool recipes." },
	fiber = { Name = "Fiber", Image = "rbxassetid://113015461498077" },
	scrap = { Name = "Scrap", Image = "rbxassetid://118791823989532" },
	plastic = { Name = "Plastic", Image = "rbxassetid://98348879058478" },
	nails = { Name = "Nails", Image = "rbxassetid://72961033569368", Desc = "Used for building." },
	hide = { Name = "Hide", Image = "rbxassetid://118631008408737" },
	cup_clean = { Name = "Clean Water Cup", Image = "rbxassetid://136595056395928", Desc = "Safe drinking water." },
	cup_sea = { Name = "Seawater Cup", Image = "rbxassetid://118764254337614" },
	cup_empty = { Name = "Empty Cup", Image = "rbxassetid://119082157686558", Desc = "Fill it with water at a rain collector or a water barrel." },
	stone_axe = { Name = "Stone Axe", Image = "rbxassetid://110300861855927", Desc = "Chops trees for wood.", Durability = 100, Tool = "Stone Axe" },
	stone_pickaxe = { Name = "Stone Pickaxe", Image = "rbxassetid://84184771172270", Desc = "Mines stone from rocks.", Durability = 100, Tool = "Stone Pickaxe" },
	stone_spear = { Name = "Stone Spear", Image = "rbxassetid://138204638081343", Desc = "A long-reach thrusting weapon.", Durability = 100, Tool = "Stone Spear" },
	wooden_club = { Name = "Wooden Club", Image = "rbxassetid://77083485217621", Desc = "A heavy, simple striking weapon.", Durability = 100, Tool = "Club" },
	stone_sword = { Name = "Stone Sword", Image = "rbxassetid://88615123507235", Desc = "A basic slashing weapon.", Durability = 100, Tool = "Stone Sword" },
	torch = { Name = "Torch", Image = "rbxassetid://100571972523224", Desc = "Lights up the dark.", Durability = 100, Tool = "Torch" },
	bow = { Name = "Bow", Image = "rbxassetid://130103911939072", Desc = "A wooden bow for firing arrows.", Durability = 100, Tool = "Bow" },
	stone_arrows = { Name = "Stone Arrows", Image = "rbxassetid://74364960087355", Desc = "Stone-tipped arrows for a bow.", Stack = 24 },
	wooden_shield = { Name = "Wooden Shield", Image = "rbxassetid://104624286311499", Desc = "Blocks incoming attacks.", Durability = 100 },
	building_hammer = { Name = "Building Hammer", Image = "rbxassetid://76759990540222", Desc = "A tool for planning and placing structures.", Durability = 100, Tool = "Hammer" },
	hide_helmet = { Name = "Leather Helmet", Image = "rbxassetid://117121110655857", Desc = "Leather cap. +8 health, 3% harder to knock down, +2°C warmth.", Wear = "Helmet", HP = 8, Ragdoll = 3, Warmth = 2, Durability = 100, Equip = "leather" },
	hide_chest = { Name = "Leather Chestplate", Image = "rbxassetid://104913321021217", Desc = "Leather vest with shoulder pads. +17 health, 7% harder to knock down, +3°C warmth.", Wear = "Chest", HP = 17, Ragdoll = 7, Warmth = 3, Durability = 100, Equip = "leather" },
	hide_gloves = { Name = "Leather Gloves", Image = "rbxassetid://75089366205178", Desc = "Leather gloves. +5 health, 2% harder to knock down, +1°C warmth.", Wear = "Gloves", HP = 5, Ragdoll = 2, Warmth = 1, Durability = 100, Equip = "leather" },
	hide_legs = { Name = "Leather Leggings", Image = "rbxassetid://112153135369550", Desc = "Leather leggings. +12 health, 5% harder to knock down, +1°C warmth.", Wear = "Legs", HP = 12, Ragdoll = 5, Warmth = 1, Durability = 100, Equip = "leather" },
	hide_boots = { Name = "Leather Boots", Image = "rbxassetid://128266658952321", Desc = "Leather boots. +8 health, 3% harder to knock down, +1°C warmth.", Wear = "Boots", HP = 8, Ragdoll = 3, Warmth = 1, Durability = 100, Equip = "leather" },
	fur_helmet = { Name = "Reinforced Helmet", Image = "rbxassetid://127283964841228", Desc = "Leather helmet reinforced with fur. +16 health, 5% harder to knock down, +4°C warmth.", Wear = "Helmet", HP = 16, Ragdoll = 5, Warmth = 4, Durability = 150, Equip = "fur" },
	fur_chest = { Name = "Reinforced Chestplate", Image = "rbxassetid://103330538548199", Desc = "Leather chestplate reinforced with fur, with shoulder pads. +34 health, 10% harder to knock down, +6°C warmth.", Wear = "Chest", HP = 34, Ragdoll = 10, Warmth = 6, Durability = 150, Equip = "fur" },
	fur_gloves = { Name = "Reinforced Gloves", Image = "rbxassetid://133588759280218", Desc = "Leather gloves reinforced with fur. +10 health, 3% harder to knock down, +2°C warmth.", Wear = "Gloves", HP = 10, Ragdoll = 3, Warmth = 2, Durability = 150, Equip = "fur" },
	fur_legs = { Name = "Reinforced Leggings", Image = "rbxassetid://129513837280779", Desc = "Leather leggings reinforced with fur. +24 health, 7% harder to knock down, +2°C warmth.", Wear = "Legs", HP = 24, Ragdoll = 7, Warmth = 2, Durability = 150, Equip = "fur" },
	fur_boots = { Name = "Reinforced Boots", Image = "rbxassetid://127544292395636", Desc = "Leather boots reinforced with fur. +16 health, 5% harder to knock down, +2°C warmth.", Wear = "Boots", HP = 16, Ragdoll = 5, Warmth = 2, Durability = 150, Equip = "fur" },
	metal_helmet = { Name = "Metal Helmet", Image = "rbxassetid://119088424260203", Desc = "Metal helmet. +32 health, 8% harder to knock down, +1°C warmth.", Wear = "Helmet", HP = 32, Ragdoll = 8, Warmth = 1, Durability = 300, Equip = "iron" },
	metal_chest = { Name = "Metal Chestplate", Image = "rbxassetid://92345987826327", Desc = "Metal chestplate with shoulder plates. +68 health, 17% harder to knock down, +2°C warmth.", Wear = "Chest", HP = 68, Ragdoll = 17, Warmth = 2, Durability = 300, Equip = "iron" },
	metal_gloves = { Name = "Metal Gloves", Image = "rbxassetid://84350319899609", Desc = "Metal gauntlets. +20 health, 5% harder to knock down, +1°C warmth.", Wear = "Gloves", HP = 20, Ragdoll = 5, Warmth = 1, Durability = 300, Equip = "iron" },
	metal_legs = { Name = "Metal Leggings", Image = "rbxassetid://108944459176389", Desc = "Metal leggings. +48 health, 12% harder to knock down, +1°C warmth.", Wear = "Legs", HP = 48, Ragdoll = 12, Warmth = 1, Durability = 300, Equip = "iron" },
	metal_boots = { Name = "Metal Boots", Image = "rbxassetid://109473064591853", Desc = "Metal boots. +32 health, 8% harder to knock down, +1°C warmth.", Wear = "Boots", HP = 32, Ragdoll = 8, Warmth = 1, Durability = 300, Equip = "iron" },
	goggles = { Name = "Snorkel Goggles", Image = "rbxassetid://102701063505862", Desc = "Goggles with a snorkel. See much further under water.", Wear = "Helmet", ClearWater = true, Breath = 50 },
	map = { Name = "Map", Image = "", Desc = "Shows the islands and where you are." },
	compass = { Name = "Compass", Image = "", Desc = "Points the way while you explore." },

	grappling_hook = { Name = "Grappling Hook", Image = "rbxassetid://102285712083860", Desc = "Fires a hook to pull yourself up.", Tool = "Grappling Hook" },
	iron_sword = { Name = "Iron Sword", Image = "rbxassetid://78111284241816", Desc = "A strong metal blade.", Durability = 100, Tool = "Iron Sword" },
	cutlass = { Name = "Cutlass", Image = "rbxassetid://112284488051687", Desc = "A curved pirate blade.", Durability = 100, Tool = "Cutlass" },
	captain_cutlass = { Name = "Captain Cutlass", Image = "rbxassetid://135758669773644", Desc = "A captain's fine cutlass.", Durability = 100, Tool = "Captain Cutlass" },
	iron_spear = { Name = "Iron Spear", Image = "rbxassetid://79879936496416", Desc = "A metal-tipped spear.", Durability = 100, Tool = "Iron Spear" },
	metal_axe = { Name = "Metal Axe", Image = "rbxassetid://125777492394826", Desc = "Chops trees fast.", Durability = 100, Tool = "Metal Axe" },
	metal_pickaxe = { Name = "Metal Pickaxe", Image = "rbxassetid://140469688295433", Desc = "Mines rock fast.", Durability = 100, Tool = "Metal Pickaxe" },
	knife = { Name = "Knife", Image = "rbxassetid://137066772736595", Desc = "A small blade.", Durability = 100, Tool = "Knife" },
	fishing_rod = { Name = "Fishing Rod", Image = "rbxassetid://128362225839181", Desc = "Cast it into the water to catch fish.", Tool = "Fishing Rod" },
	hoe = { Name = "Hoe", Image = "rbxassetid://115021336591817", Desc = "Tills soil for planting.", Tool = "Hoe" },
	building_plan = { Name = "Building Plan", Image = "rbxassetid://131151985925398", Desc = "Plan the pieces of your base.", Tool = "Building Plan" },
	high_stone_wall = { Name = "High External Stone Wall", Image = "rbxassetid://78933244212353", Desc = "A tall stone wall.", Tool = "High External Stone Wall" },
	high_wood_wall = { Name = "High External Wooden Wall", Image = "rbxassetid://132305955671811", Desc = "A tall wooden wall.", Tool = "High External Wooden Wall" },
	high_stone_gate = { Name = "High External Stone Gate", Image = "rbxassetid://92726586271337", Desc = "A tall stone gate.", Tool = "High External Stone Gate" },
	high_wood_gate = { Name = "High External Wooden Gate", Image = "rbxassetid://73690647285641", Desc = "A tall wooden gate.", Tool = "High External Wooden Gate" },
	wood_barricade = { Name = "Wooden Barricade Cover", Image = "rbxassetid://116047983077857", Desc = "A low wooden cover.", Tool = "Wooden Barricade Cover" },
	crafting_table = { Name = "Crafting Table", Image = "rbxassetid://77660650469145", Desc = "Place it, then press E at it to craft stations.", Tool = "Crafting Table" },
	campfire = { Name = "Campfire", Image = "rbxassetid://93947364989112", Desc = "Cooks food and keeps you warm.", Tool = "Campfire" },
	forge = { Name = "Forge", Image = "rbxassetid://91620766368422", Desc = "Smelts metal ore into ingots.", Tool = "Forge" },
	drying_rack = { Name = "Drying Rack", Image = "rbxassetid://120068116177287", Desc = "Dries raw meat into jerky.", Tool = "Drying Rack" },
	compost_bin = { Name = "Compost Bin", Image = "rbxassetid://103964804193322", Desc = "Turns spoiled food into fertilizer.", Tool = "Compost Bin" },
	preserving_box = { Name = "Preserving Box", Image = "rbxassetid://79294207627116", Desc = "Keeps food from spoiling.", Tool = "Preserving Box" },
	fish_trap = { Name = "Fish Trap", Image = "rbxassetid://107607537583621", Desc = "Place it in water to catch fish.", Tool = "Fish Trap" },
	chest = { Name = "Chest", Image = "rbxassetid://70784583582289", Desc = "Small storage for your things.", Tool = "Chest" },
	big_chest = { Name = "Big Chest", Image = "rbxassetid://139782369718145", Desc = "Large storage for your things.", Tool = "Big Chest" },
	wooden_sign = { Name = "Wooden Sign", Image = "rbxassetid://132419593722671", Desc = "Place it and write on it.", Tool = "Wooden Sign" },
	wall_torch = { Name = "Wall Torch", Image = "rbxassetid://84819173291890", Desc = "Hangs on a wall and lights the room.", Tool = "Wall Torch" },
	ground_torch = { Name = "Ground Torch", Image = "rbxassetid://108607877043130", Desc = "Stands in the ground and lights the area.", Tool = "Ground Torch" },
	bed = { Name = "Bed", Image = "rbxassetid://76489627063424", Desc = "A bed to sleep in.", Tool = "Bed" },
	sleeping_mat = { Name = "Sleeping Mat", Image = "rbxassetid://136516912256855", Desc = "A simple mat to sleep on.", Tool = "Sleeping Mat" },
	wooden_table = { Name = "Wooden Table", Image = "rbxassetid://123332647540133", Desc = "A wooden table.", Tool = "Wooden Table" },
	chair = { Name = "Chair", Image = "rbxassetid://74027615161615", Desc = "A wooden chair.", Tool = "Chair" },
	cooking_pot = { Name = "Cooking Pot", Image = "rbxassetid://131599955851243", Desc = "A big pot for cooking.", Tool = "Cooking Pot" },
	rain_collector = { Name = "Rain Collector", Image = "rbxassetid://80909783306050", Desc = "Collects rain water.", Tool = "Rain Collector" },
	bear_trap = { Name = "Bear Trap", Image = "rbxassetid://136753581668149", Desc = "A spiked trap.", Tool = "Bear Trap" },
	armor_stand = { Name = "Armor Stand", Image = "rbxassetid://125171351783402", Desc = "A wooden stand. Press E on it to change its pose.", Tool = "Armor Stand" },

	raw_meat = { Name = "Raw Meat", Image = "rbxassetid://132967065978289", Desc = "Cook it on a campfire or dry it on a rack." },
	cooked_meat = { Name = "Cooked Meat", Image = "rbxassetid://121214031929295", Desc = "Cooked over a fire." },
	spoiled_food = { Name = "Spoiled Food", Image = "rbxassetid://126648767821539", Desc = "Gone bad. Good for the compost bin." },
	jerky = { Name = "Jerky", Image = "rbxassetid://95433575860289", Desc = "Dried meat. Keeps for a long time." },
	spoiled_jerky = { Name = "Spoiled Jerky", Image = "rbxassetid://108567777603534", Desc = "Gone bad. Good for the compost bin." },
	berries = { Name = "Berries", Image = "rbxassetid://117861979917399", Desc = "Fresh wild berries." },
	bread = { Name = "Bread", Image = "rbxassetid://100143290058866", Desc = "A baked loaf of bread." },
	soup = { Name = "Soup", Image = "rbxassetid://101561840508174", Desc = "A cup of vegetable soup." },
	bandage = { Name = "Bandage", Image = "rbxassetid://75081476016791", Desc = "A roll of cloth bandage." },
	wooden_bucket = { Name = "Wooden Bucket", Image = "rbxassetid://136749813499033", Desc = "A wooden bucket for carrying water.", Tool = "Wooden Bucket" },
	bucket_sand = { Name = "Bucket of Sand", Image = "rbxassetid://110822296475492", Desc = "A wooden bucket full of sand.", Tool = "Bucket of Sand" },
	bucket_seawater = { Name = "Bucket of Seawater", Image = "rbxassetid://97882506747401", Desc = "A wooden bucket of seawater. Not safe to drink.", Tool = "Bucket of Seawater" },
	barrel_storage = { Name = "Storage Barrel", Image = "rbxassetid://97604290698264", Desc = "A wooden barrel with a lid. Holds 46 stacks.", Tool = "Storage Barrel" },
	barrel_water = { Name = "Water Barrel", Image = "rbxassetid://122559868213528", Desc = "An open wooden barrel. Holds 10 buckets of water.", Tool = "Water Barrel" },
	string = { Name = "String", Image = "rbxassetid://74525926632919", Desc = "A ball of string." },
	vault = { Name = "Vault", Image = "rbxassetid://100597573148765", Desc = "A heavy metal vault. Holds 64 stacks.", Tool = "Vault" },
	fertilizer = { Name = "Fertilizer", Image = "", Desc = "Helps crops grow." },
	metal_ore = { Name = "Metal Ore", Image = "rbxassetid://120363095737311", Desc = "Smelt it in a forge." },
	coal = { Name = "Coal", Image = "rbxassetid://75577022616992", Desc = "Burns hot and long." },
	metal_ingot = { Name = "Metal Ingot", Image = "rbxassetid://120251139279768", Desc = "Smelted metal." },
	glass = { Name = "Glass", Image = "rbxassetid://124800573504389", Desc = "Sand melted down in a forge." },
	salt = { Name = "Salt", Image = "rbxassetid://97152920787432", Desc = "Boiled out of seawater in a forge." },
	carrot = { Name = "Carrot", Image = "rbxassetid://77236087233843", Desc = "Harvested from a crop plot." },
	potato = { Name = "Potato", Image = "rbxassetid://71429057009457", Desc = "Harvested from a crop plot." },
	wheat = { Name = "Wheat", Image = "rbxassetid://74495187023868", Desc = "Harvested from a crop plot." },
	carrot_seeds = { Name = "Carrot Seeds", Image = "rbxassetid://82989312491076", Desc = "Put them in a crop plot to grow carrots." },
	potato_seeds = { Name = "Potato Seeds", Image = "rbxassetid://80751593222607", Desc = "Put them in a crop plot to grow potatoes." },
	wheat_seeds = { Name = "Wheat Seeds", Image = "rbxassetid://72739257254088", Desc = "Put them in a crop plot to grow wheat." },
	raw_fish = { Name = "Raw Fish", Image = "rbxassetid://75522883477679", Desc = "Cook it on a campfire." },
	raw_clownfish = { Name = "Raw Clownfish", Image = "rbxassetid://124193573749956", Desc = "Cook it on a campfire." },
	raw_blue_tang = { Name = "Raw Blue Tang", Image = "rbxassetid://136113339450277", Desc = "Cook it on a campfire." },
	raw_damsel = { Name = "Raw Yellowbelly Damsel", Image = "rbxassetid://104950596914823", Desc = "Cook it on a campfire." },
	raw_sergeant_major = { Name = "Raw Sergeant Major", Image = "rbxassetid://118924954387782", Desc = "Cook it on a campfire." },
	cooked_fish = { Name = "Cooked Fish", Image = "rbxassetid://76633596253258", Desc = "Cooked over a fire." },
	cooked_clownfish = { Name = "Cooked Clownfish", Image = "rbxassetid://132052099846055", Desc = "Cooked over a fire." },
	cooked_blue_tang = { Name = "Cooked Blue Tang", Image = "rbxassetid://73714496568156", Desc = "Cooked over a fire." },
	cooked_damsel = { Name = "Cooked Yellowbelly Damsel", Image = "rbxassetid://107586290778062", Desc = "Cooked over a fire." },
	cooked_sergeant_major = { Name = "Cooked Sergeant Major", Image = "rbxassetid://104114599816258", Desc = "Cooked over a fire." },
}

Shared.SPOIL = {
	raw_meat = 1800,
	cooked_meat = 3600,
	jerky = 28800,
	raw_fish = 1200,
	raw_clownfish = 1200,
	raw_blue_tang = 1200,
	raw_damsel = 1200,
	raw_sergeant_major = 1200,
	cooked_fish = 2700,
	cooked_clownfish = 2700,
	cooked_blue_tang = 2700,
	cooked_damsel = 2700,
	cooked_sergeant_major = 2700,
}
for id, life in pairs(Shared.SPOIL) do
	Shared.ITEMS[id].Spoil = life
end
Shared.PRESERVE = { PreservingBox = 4 }

Shared.FISH_ITEM = { ["Raw Fish"] = "raw_fish", ["Clownfish"] = "raw_clownfish", ["Blue Tang"] = "raw_blue_tang", ["Yellowbelly Damsel"] = "raw_damsel", ["Sergeant Major"] = "raw_sergeant_major" }

Shared.RECIPES = {
	Tools = {
		{ id = "stone_pickaxe", mats = { { "planks", 3 }, { "stone", 5 }, { "rope", 2 } } },
		{ id = "stone_axe", mats = { { "planks", 3 }, { "stone", 4 }, { "rope", 2 } } },
		{ id = "stone_spear", mats = { { "planks", 4 }, { "stone", 2 }, { "rope", 1 } } },
		{ id = "wooden_club", mats = { { "planks", 4 } } },
		{ id = "stone_sword", mats = { { "planks", 2 }, { "stone", 6 }, { "rope", 2 } } },
		{ id = "crafting_table", mats = { { "planks", 10 }, { "stone", 4 }, { "rope", 2 } } },
	},
	Resources = {
		{ id = "rope", mats = { { "fiber", 3 } } },
		{ id = "nails", mats = { { "scrap", 1 } } },
	},
	Consumables = {
		{ id = "cup_clean", mats = { { "cup_sea", 1 }, { "planks", 1 } } },
		{ id = "cup_empty", mats = { { "planks", 2 } } },
	},
}

Shared.CRAFT_TIME = {
	stone_pickaxe = 5, stone_axe = 4, stone_spear = 3, wooden_club = 2, stone_sword = 5,
	torch = 2, bow = 5, stone_arrows = 1, building_hammer = 3, rope = 2, nails = 1, cup_clean = 4, cup_empty = 2, soup = 4, bandage = 2,
	crafting_table = 6, campfire = 3, forge = 8, drying_rack = 4, compost_bin = 4, preserving_box = 5, fish_trap = 4,
	chest = 4, big_chest = 6, vault = 10, wooden_sign = 2, wall_torch = 2, ground_torch = 3,
	bed = 8, sleeping_mat = 3, wooden_table = 5, chair = 3, cooking_pot = 6, rain_collector = 6, bear_trap = 5, armor_stand = 4, wooden_bucket = 4, hoe = 4,
	barrel_storage = 6, barrel_water = 5,
	hide_helmet = 4, hide_chest = 8, hide_gloves = 3, hide_legs = 6, hide_boots = 4,
	fur_helmet = 6, fur_chest = 12, fur_gloves = 5, fur_legs = 9, fur_boots = 6,
	metal_helmet = 8, metal_chest = 16, metal_gloves = 6, metal_legs = 12, metal_boots = 8,
	goggles = 5,
}

Shared.START_ITEMS = { { "planks", 12 }, { "stone", 9 }, { "leaves", 14 }, { "rope", 3 }, { "fiber", 6 }, { "scrap", 2 }, { "hide", 3 }, { "cup_clean", 1 } }

Shared.TABLE_ORDER = { "TableTools", "TableCrafting", "TableSurvival", "TableFurniture", "TableArmor" }
Shared.TAB_TEXT = { TableTools = "Tools", TableCrafting = "Crafting", TableSurvival = "Survival", TableFurniture = "Furniture", TableArmor = "Armor" }
Shared.RECIPES.TableTools = {
	{ id = "torch", mats = { { "planks", 1 }, { "leaves", 3 }, { "fiber", 1 } } },
	{ id = "bow", mats = { { "planks", 3 }, { "rope", 2 } } },
	{ id = "stone_arrows", mats = { { "planks", 1 }, { "stone", 1 }, { "fiber", 1 } } },
	{ id = "building_hammer", mats = { { "planks", 3 }, { "stone", 2 }, { "rope", 1 } } },
}
Shared.RECIPES.TableCrafting = {
	{ id = "forge", mats = { { "stone", 20 }, { "planks", 4 } } },
	{ id = "preserving_box", mats = { { "planks", 12 }, { "rope", 2 } } },
	{ id = "compost_bin", mats = { { "planks", 10 } } },
	{ id = "drying_rack", mats = { { "planks", 8 }, { "rope", 2 } } },
}
Shared.RECIPES.TableSurvival = {
	{ id = "campfire", mats = { { "planks", 4 }, { "stone", 6 } } },
	{ id = "fish_trap", mats = { { "planks", 6 }, { "rope", 3 } } },
	{ id = "cooking_pot", mats = { { "metal_ingot", 4 }, { "stone", 6 } } },
	{ id = "rain_collector", mats = { { "planks", 10 }, { "rope", 2 }, { "hide", 2 } } },
	{ id = "bear_trap", mats = { { "metal_ingot", 3 }, { "scrap", 2 } } },
	{ id = "wooden_bucket", mats = { { "planks", 6 }, { "rope", 2 } } },
	{ id = "barrel_water", mats = { { "planks", 12 }, { "nails", 4 }, { "metal_ingot", 1 } } },
	{ id = "hoe", mats = { { "planks", 4 }, { "stone", 2 }, { "rope", 1 } } },
	{ id = "soup", mats = { { "salt", 1 }, { "carrot", 1 }, { "berries", 2 }, { "cup_empty", 1 }, { "leaves", 2 } } },
	{ id = "bandage", mats = { { "fiber", 4 } } },
}
Shared.RECIPES.TableFurniture = {
	{ id = "chest", mats = { { "planks", 10 }, { "rope", 2 } } },
	{ id = "big_chest", mats = { { "planks", 20 }, { "rope", 4 } } },
	{ id = "barrel_storage", mats = { { "planks", 16 }, { "nails", 6 }, { "metal_ingot", 1 } } },
	{ id = "vault", mats = { { "metal_ingot", 12 }, { "nails", 6 } } },
	{ id = "wooden_sign", mats = { { "planks", 4 } } },
	{ id = "wall_torch", mats = { { "planks", 2 }, { "leaves", 3 }, { "fiber", 1 } } },
	{ id = "ground_torch", mats = { { "planks", 3 }, { "leaves", 3 }, { "fiber", 2 } } },
	{ id = "bed", mats = { { "planks", 20 }, { "hide", 4 }, { "rope", 2 } } },
	{ id = "sleeping_mat", mats = { { "hide", 3 }, { "fiber", 4 } } },
	{ id = "wooden_table", mats = { { "planks", 10 } } },
	{ id = "chair", mats = { { "planks", 6 } } },
	{ id = "armor_stand", mats = { { "planks", 8 }, { "rope", 2 }, { "stone", 4 } } },
}
Shared.RECIPES.TableArmor = {
	{ id = "hide_helmet", mats = { { "hide", 3 }, { "rope", 1 } } },
	{ id = "hide_chest", mats = { { "hide", 6 }, { "rope", 2 } } },
	{ id = "hide_gloves", mats = { { "hide", 2 }, { "fiber", 2 } } },
	{ id = "hide_legs", mats = { { "hide", 5 }, { "rope", 2 } } },
	{ id = "hide_boots", mats = { { "hide", 3 }, { "fiber", 2 } } },
	{ id = "fur_helmet", mats = { { "hide", 6 }, { "rope", 2 }, { "nails", 2 } } },
	{ id = "fur_chest", mats = { { "hide", 12 }, { "rope", 4 }, { "nails", 4 } } },
	{ id = "fur_gloves", mats = { { "hide", 4 }, { "rope", 2 }, { "nails", 1 } } },
	{ id = "fur_legs", mats = { { "hide", 10 }, { "rope", 4 }, { "nails", 3 } } },
	{ id = "fur_boots", mats = { { "hide", 6 }, { "rope", 2 }, { "nails", 2 } } },
	{ id = "metal_helmet", mats = { { "metal_ingot", 4 }, { "hide", 2 } } },
	{ id = "metal_chest", mats = { { "metal_ingot", 8 }, { "hide", 4 }, { "rope", 2 } } },
	{ id = "metal_gloves", mats = { { "metal_ingot", 3 }, { "hide", 2 } } },
	{ id = "metal_legs", mats = { { "metal_ingot", 6 }, { "hide", 3 } } },
	{ id = "metal_boots", mats = { { "metal_ingot", 4 }, { "hide", 2 } } },
	{ id = "goggles", mats = { { "glass", 2 }, { "plastic", 6 }, { "rope", 2 } } },
}
for _, name in ipairs(Shared.TABLE_ORDER) do
	for _, recipe in ipairs(Shared.RECIPES[name]) do
		recipe.table = true
	end
end

Shared.TOOL_ITEM = {}
for id, def in pairs(Shared.ITEMS) do
	if def.Tool then
		Shared.TOOL_ITEM[def.Tool] = id
	end
end

function Shared.findRecipe(id)
	for _, list in pairs(Shared.RECIPES) do
		for _, recipe in ipairs(list) do
			if recipe.id == id then
				return recipe
			end
		end
	end
	return nil
end

local LOOSE_ICONS = {
	["raw fish"] = "rbxassetid://75522883477679",
	["clownfish"] = "rbxassetid://124193573749956",
	["blue tang"] = "rbxassetid://136113339450277",
	["yellowbelly damsel"] = "rbxassetid://104950596914823",
	["sergeant major"] = "rbxassetid://118924954387782",
	["arrow"] = "rbxassetid://74364960087355",
	["wheat seeds"] = "rbxassetid://133255069134819",
	["potato seeds"] = "rbxassetid://92418361975838",
	["berry bush seeds"] = "rbxassetid://117277738217489",
	["pineapple seeds"] = "rbxassetid://75033328050442",
	["carrot seeds"] = "rbxassetid://93874106973377",
}

function Shared.looseName(toolName)
	local name = toolName:gsub("%s*%[%d+%]$", ""):gsub("%s*%(%d+%)$", ""):gsub("%s+%d+x$", "")
	return name
end

function Shared.looseCount(tool)
	local count = tool:GetAttribute("Count")
	if type(count) == "number" then
		return math.max(1, math.floor(count))
	end
	local n = tool.Name:match("%[(%d+)%]$") or tool.Name:match("%((%d+)%)$") or tool.Name:match("%s(%d+)x$")
	return math.max(1, tonumber(n) or 1)
end

function Shared.looseIcon(name, texture)
	return LOOSE_ICONS[name:lower()] or texture or ""
end

return Shared
