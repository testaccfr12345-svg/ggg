-- THE HIT: recorded people as numbers (ReplicatedStorage.PeopleClips). Made by arena/ch1/anim/tools (gaits.py, talk.py, styles.py, pack.py), do not write in here by hand.
-- Source: Motion Capture Database of the Carnegie Mellon University Graphics Lab (free, also in games that are sold; the raw recordings are not in here).
local D = {}
-- walks and runs: h = the waves of one stride (mean, cos, sin, cos 2x, sin 2x ...; 0 = the right heel lands), channels in the order of WAVES. way, high = how a foot flies
D.WAVES = { "hx", "hy", "hz", "tp", "tr", "kp", "ky", "kr", "vrx", "vry", "vrz", "frx", "fry", "frz", "vlx", "vly", "vlz", "flx", "fly", "flz" }
D.GAITS = {
	calm = { low = .1, wide = .36, back = .08, beat = 1.02, most = 2.3, duty = .6, long = 1.95, lift = .17, v = 3, lean = -.0524, look = -.0524, toe = .1047,
		way = { 0, .0215, .0639, .1282, .212, .3102, .4224, .5464, .6752, .7989, .903, .9725, 1 }, high = { 0, .2622, .5791, .8665, 1, .9192, .6764, .3784, .1389, .1131, .08, .0414, 0 },
		h = {
			{ 0, -.0127, .0085, 0, 0, -.0021, -.0041, 0, 0 }, -- hx
			{ 0, 0, 0, -.0199, -.0033, 0, 0, .0025, -.0061 }, -- hy
			{ 0, 0, 0, .0249, -.0119, 0, 0, .003, .0046 }, -- hz
			{ 0, 0, 0, -.0167, .005, 0, 0, -.003, -.0011 }, -- tp
			{ 0, -.0216, .0048, 0, 0, .0001, -.0052, 0, 0 }, -- tr
			{ 0, 0, 0, -.0047, .0147, 0, 0, .001, -.0016 }, -- kp
			{ 0, .043, .0848, 0, 0, -.0006, -.0015, 0, 0 }, -- ky
			{ 0, -.001, -.015, 0, 0, -.0017, .0023, 0, 0 }, -- kr
			{ .0589, .0135, .0048, -.0142, -.0045, .007, .0056, .0006, .0007 }, -- vrx
			{ -.9556, -.0089, -.0003, .0083, -.007, -.0041, .0019, .0005, -.0014 }, -- vry
			{ -.0043, .1147, -.0102, -.0342, .0425, .0043, .002, -.0036, -.0033 }, -- vrz
			{ -.0605, -.0141, -.005, .0148, .0049, -.0074, -.0057, -.0005, -.0006 }, -- frx
			{ .9878, .004, -.0012, -.004, .0024, .0024, -.003, -.0001, .0006 }, -- fry
			{ .0096, -.1204, .0098, .0373, -.0453, -.0063, -.0017, .0038, .0027 }, -- frz
			{ -.0589, .0135, .0048, .0142, .0045, .007, .0056, -.0006, -.0007 }, -- vlx
			{ -.9556, .0089, .0003, .0083, -.007, .0041, -.0019, .0005, -.0014 }, -- vly
			{ -.0043, -.1147, .0102, -.0342, .0425, -.0043, -.002, -.0036, -.0033 }, -- vlz
			{ .0605, -.0141, -.005, -.0148, -.0049, -.0074, -.0057, .0005, .0006 }, -- flx
			{ .9878, -.004, .0012, -.004, .0024, -.0024, .003, -.0001, .0006 }, -- fly
			{ .0096, .1204, -.0098, .0373, -.0453, .0063, .0017, .0038, .0027 }, -- flz
		} },
	tired = { low = .14, wide = .38, back = .06, beat = 1.03, most = 2, duty = .63, long = 1.8, lift = .1, v = 2.3, lean = -.1396, look = -.2618, toe = .1396,
		way = { 0, .0233, .0638, .1238, .2043, .3031, .4183, .5472, .6796, .8048, .9068, .9733, 1 }, high = { 0, .2701, .5753, .8575, 1, .9289, .6865, .3879, .1543, .1131, .08, .0414, 0 },
		h = {
			{ 0, -.0102, .0063, 0, 0, -.0018, -.0046, 0, 0 }, -- hx
			{ 0, 0, 0, -.0159, -.0035, 0, 0, .0037, -.0059 }, -- hy
			{ 0, 0, 0, .0212, -.0059, 0, 0, .0004, .0053 }, -- hz
			{ 0, 0, 0, -.0099, -.0024, 0, 0, -.0006, -.0009 }, -- tp
			{ 0, -.0116, -.0059, 0, 0, -.0003, -.0066, 0, 0 }, -- tr
			{ 0, 0, 0, -.0029, .0132, 0, 0, .0006, -.0026 }, -- kp
			{ 0, .0558, .1332, 0, 0, -.0008, -.0004, 0, 0 }, -- ky
			{ 0, .0158, -.0392, 0, 0, -.0007, .0028, 0, 0 }, -- kr
			{ .0565, .02, .0019, -.018, .0037, .0092, .0037, .0011, .0009 }, -- vrx
			{ -.9538, -.0045, -.0003, .0036, -.0088, -.0018, .0028, -.0009, -.001 }, -- vry
			{ -.0264, .0694, -.0096, -.0161, .0454, .0011, 0, -.0011, -.003 }, -- vrz
			{ -.058, -.0212, -.002, .019, -.0038, -.0097, -.0035, -.001, -.001 }, -- frx
			{ .9878, .0029, -.0015, -.0016, .0041, .0008, -.0027, .0007, .0003 }, -- fry
			{ .0342, -.0726, .0091, .0174, -.0512, -.0027, .0008, .0001, .0027 }, -- frz
			{ -.0565, .02, .0019, .018, -.0037, .0092, .0037, -.0011, -.0009 }, -- vlx
			{ -.9538, .0045, .0003, .0036, -.0088, .0018, -.0028, -.0009, -.001 }, -- vly
			{ -.0264, -.0694, .0096, -.0161, .0454, -.0011, 0, -.0011, -.003 }, -- vlz
			{ .058, -.0212, -.002, -.019, .0038, -.0097, -.0035, .001, .001 }, -- flx
			{ .9878, -.0029, .0015, -.0016, .0041, -.0008, .0027, .0007, .0003 }, -- fly
			{ .0342, .0726, -.0091, .0174, -.0512, .0027, -.0008, .0001, .0027 }, -- flz
		} },
	fast = { low = .15, wide = .34, back = .1, beat = 1.05, most = 2.7, duty = .57, long = 2.15, lift = .2, v = 5, lean = -.1047, look = -.0524, toe = .0873,
		way = { 0, .024, .0691, .1377, .2257, .327, .44, .563, .6915, .8153, .9172, .9793, 1 }, high = { 0, .2729, .6054, .8878, 1, .9134, .6794, .3875, .143, .1131, .08, .0489, 0 },
		h = {
			{ 0, -.0175, .0106, 0, 0, -.0014, -.0033, 0, 0 }, -- hx
			{ 0, 0, 0, -.0128, -.0053, 0, 0, .0024, -.0048 }, -- hy
			{ 0, 0, 0, .0147, -.0186, 0, 0, .0044, .0022 }, -- hz
			{ 0, 0, 0, -.0096, .0095, 0, 0, -.003, .0005 }, -- tp
			{ 0, -.0261, -.0003, 0, 0, .0015, -.0041, 0, 0 }, -- tr
			{ 0, 0, 0, -.0003, .0099, 0, 0, .0001, -.0018 }, -- kp
			{ 0, .0061, .0309, 0, 0, .0001, -.0006, 0, 0 }, -- ky
			{ 0, -.0043, -.0079, 0, 0, -.0004, .0017, 0, 0 }, -- kr
			{ .0754, .0168, -.0004, -.0034, -.0064, .0001, .0008, -.001, 0 }, -- vrx
			{ -.8888, -.0236, -.0089, .0298, .0197, -.0027, .0009, .0005, .0003 }, -- vry
			{ .0266, .1987, .0491, -.0108, .0172, .0006, -.0012, -.0023, -.0002 }, -- vrz
			{ -.0584, -.0327, -.0021, .0114, .0114, -.0016, -.0041, .0008, .0008 }, -- frx
			{ .9239, .0234, .005, -.0334, -.0227, .0057, .0028, -.0009, -.0017 }, -- fry
			{ .0143, -.236, -.0665, .0204, -.0036, 0, -.0026, .0017, 0 }, -- frz
			{ -.0754, .0168, -.0004, .0034, .0064, .0001, .0008, .001, 0 }, -- vlx
			{ -.8888, .0236, .0089, .0298, .0197, .0027, -.0009, .0005, .0003 }, -- vly
			{ .0266, -.1987, -.0491, -.0108, .0172, -.0006, .0012, -.0023, -.0002 }, -- vlz
			{ .0584, -.0327, -.0021, -.0114, -.0114, -.0016, -.0041, -.0008, -.0008 }, -- flx
			{ .9239, -.0234, -.005, -.0334, -.0227, -.0057, -.0028, -.0009, -.0017 }, -- fly
			{ .0143, .236, .0665, .0204, -.0036, 0, .0026, .0017, 0 }, -- flz
		} },
	wounded_free = { low = .16, wide = .4, back = .04, beat = 1.25, most = 2.2, duty = .6, long = 1.45, lift = .1, v = 2, lean = -.1396, look = -.1396, toe = .1396, off = .57, dutyl = .5,
		way = { 0, .0305, .074, .1355, .2155, .3105, .42, .5415, .67, .796, .902, .971, 1 }, high = { 0, .3883, .7419, .9564, 1, .9007, .6988, .4534, .2223, .1131, .08, .0414, 0 },
		h = {
			{ 0, -.0057, .0058, 0, -.0002, 0, -.0003, -.0006, -.0003 }, -- hx
			{ 0, -.0262, -.0219, .0069, .0029, .0035, -.0083, .0002, -.0017 }, -- hy
			{ 0, .008, -.0048, .0058, -.0019, -.0004, .0004, .0005, .0004 }, -- hz
			{ 0, .0136, -.0561, .0001, -.0046, -.0003, -.0004, -.0002, .0005 }, -- tp
			{ 0, .0413, -.0413, -.0002, -.002, .0013, .0002, .0002, -.0004 }, -- tr
			{ 0, .0096, -.022, .0001, .0062, -.0012, .002, -.0014, -.0011 }, -- kp
			{ 0, -.0027, .0239, .0017, .002, -.0005, -.0009, .0001, .0007 }, -- ky
			{ 0, .057, -.0304, -.0002, -.0039, -.0011, .0021, .0004, .0005 }, -- kr
			{ .093, .0434, .0158, .0057, -.001, .0002, -.002, .0002, -.0008 }, -- vrx
			{ -.9113, .0075, -.0012, .0043, .0058, .002, -.0001, .0006, -.0006 }, -- vry
			{ .0441, .0631, .0127, .004, -.0033, -.0002, -.0024, -.0007, .0014 }, -- vrz
			{ -.0948, -.0522, -.0223, -.0062, .0033, .0003, .0017, -.0006, .0006 }, -- frx
			{ .9898, -.009, -.0043, -.0042, -.0026, -.001, .0006, -.0001, .0002 }, -- fry
			{ -.0001, -.077, -.0228, -.0044, .0106, .0022, .0031, .0014, -.0025 }, -- frz
			{ -.0529, .1095, .1019, .0082, -.0134, -.0011, -.0033, -.0004, .0006 }, -- vlx
			{ -.8151, .074, .0022, .0204, .0417, .0098, -.001, .0001, -.0028 }, -- vly
			{ -.0785, -.1672, -.0607, -.0149, .0261, .0044, .0046, .0001, -.0019 }, -- vlz
			{ -.0773, -.2502, -.1607, -.0397, -.0296, -.0032, -.0022, -.0016, .0014 }, -- flx
			{ .8598, -.1866, -.0586, -.0666, -.0656, -.0113, -.019, -.0001, -.0024 }, -- fly
			{ .2437, .2612, .0717, .017, .003, -.0046, -.0106, -.0009, -.0046 }, -- flz
		} },
	sneaking = { low = .42, wide = .42, back = -.04, beat = 1.12, most = 2.3, duty = .66, long = 1.75, lift = .16, v = 2.6, lean = -.2967, look = -.0175, toe = .0873,
		way = { 0, .0275, .0735, .1395, .2245, .3245, .437, .5595, .6855, .805, .9025, .968, 1 }, high = { 0, .272, .5815, .8565, 1, .9295, .695, .4035, .1475, .1131, .08, .0414, 0 },
		h = {
			{ 0, -.0073, .0021, 0, 0, -.0001, -.0027, 0, 0 }, -- hx
			{ 0, 0, 0, -.0202, -.0052, 0, 0, .0027, -.0045 }, -- hy
			{ 0, 0, 0, .0151, .0017, 0, 0, -.0009, .0032 }, -- hz
			{ 0, 0, 0, -.012, -.0024, 0, 0, -.0005, -.0006 }, -- tp
			{ 0, -.0205, -.0099, 0, 0, .001, -.0048, 0, 0 }, -- tr
			{ 0, 0, 0, -.0022, .0025, 0, 0, .0006, -.0012 }, -- kp
			{ 0, .0172, .0621, 0, 0, -.0018, -.0001, 0, 0 }, -- ky
			{ 0, -.0042, -.006, 0, 0, .0007, .0014, 0, 0 }, -- kr
			{ .0677, .0078, .005, -.0032, -.0029, .0009, .0014, .0005, .0001 }, -- vrx
			{ -.9478, .0003, -.0003, .0036, -.002, -.0012, .0008, -.0002, -.0001 }, -- vry
			{ .0289, .0516, -.002, -.0061, .0096, -.0005, -.0006, -.0004, -.0016 }, -- vrz
			{ -.0706, -.0079, -.0052, .0032, .0032, -.001, -.0015, -.0005, -.0001 }, -- frx
			{ .9838, -.0033, -.0003, -.0025, .0009, .0008, -.0007, .0001, .0001 }, -- fry
			{ -.0278, -.0542, .0018, .0068, -.0107, .0002, .001, .0002, .0016 }, -- frz
			{ -.0677, .0078, .005, .0032, .0029, .0009, .0014, -.0005, -.0001 }, -- vlx
			{ -.9478, -.0003, .0003, .0036, -.002, .0012, -.0008, -.0002, -.0001 }, -- vly
			{ .0289, -.0516, .002, -.0061, .0096, .0005, .0006, -.0004, -.0016 }, -- vlz
			{ .0706, -.0079, -.0052, -.0032, -.0032, -.001, -.0015, .0005, .0001 }, -- flx
			{ .9838, .0033, .0003, -.0025, .0009, -.0008, .0007, .0001, .0001 }, -- fly
			{ -.0278, .0542, -.0018, .0068, -.0107, -.0002, -.001, .0002, .0016 }, -- flz
		} },
	old = { low = .17, wide = .45, back = 0, beat = 1.35, most = 2.3, duty = .66, long = 1.35, lift = .07, v = 1.9, lean = -.1571, look = -.1047, toe = .2094,
		way = { 0, .0203, .0552, .1096, .1879, .2869, .4061, .5369, .6722, .7996, .9033, .971, 1 }, high = { 0, .2393, .5077, .7827, .9841, 1, .8085, .5147, .2516, .1131, .08, .0414, 0 },
		h = {
			{ 0, -.0098, .005, 0, 0, -.0007, -.003, 0, 0 }, -- hx
			{ 0, 0, 0, -.0187, -.0016, 0, 0, .0028, -.0037 }, -- hy
			{ 0, 0, 0, .0171, -.0015, 0, 0, -.0024, .0041 }, -- hz
			{ 0, 0, 0, -.0012, .0028, 0, 0, .0007, -.0007 }, -- tp
			{ 0, -.009, -.0097, 0, 0, .0004, -.0042, 0, 0 }, -- tr
			{ 0, 0, 0, -.0045, .0145, 0, 0, .0004, -.0011 }, -- kp
			{ 0, .0732, .1353, 0, 0, -.0001, -.0035, 0, 0 }, -- ky
			{ 0, -.0053, -.0168, 0, 0, -.0003, .0019, 0, 0 }, -- kr
			{ .0917, .0082, .0035, -.0106, .0042, .0067, .0021, .0013, .0008 }, -- vrx
			{ -.9461, -.0022, -.0003, -.0013, -.0044, -.0007, .0021, -.0005, -.0003 }, -- vry
			{ -.0653, .0258, .0026, .0032, .0239, .0015, -.002, -.0001, -.0028 }, -- vrz
			{ -.0957, -.0087, -.0037, .0113, -.0042, -.0071, -.0022, -.0013, -.0009 }, -- frx
			{ .9862, .0018, -.0003, .0015, .0026, 0, -.0017, .0004, 0 }, -- fry
			{ .0725, -.0271, -.0036, -.0034, -.0272, -.0026, .0028, -.0005, .0025 }, -- frz
			{ -.0917, .0082, .0035, .0106, -.0042, .0067, .0021, -.0013, -.0008 }, -- vlx
			{ -.9461, .0022, .0003, -.0013, -.0044, .0007, -.0021, -.0005, -.0003 }, -- vly
			{ -.0653, -.0258, -.0026, .0032, .0239, -.0015, .002, -.0001, -.0028 }, -- vlz
			{ .0957, -.0087, -.0037, -.0113, .0042, -.0071, -.0022, .0013, .0009 }, -- flx
			{ .9862, -.0018, .0003, .0015, .0026, 0, .0017, .0004, 0 }, -- fly
			{ .0725, .0271, .0036, -.0034, -.0272, .0026, -.0028, -.0005, .0025 }, -- flz
		} },
	run = { low = .2, wide = .26, back = .3, beat = .97, most = 3.6, duty = .36, long = 2.25, lift = .42, v = 12.5, lean = -.2618, look = .0349, toe = .0524,
		way = { 0, .0293, .0692, .1281, .2131, .3187, .4329, .5443, .656, .7736, .8856, .9645, 1 }, high = { 0, .2505, .5158, .7665, .9457, 1, .9116, .7087, .4605, .2428, .1145, .0592, 0 },
		h = {
			{ 0, -.0071, .0085, 0, 0, -.0058, -.0063, 0, 0 }, -- hx
			{ 0, 0, 0, .0709, -.0408, 0, 0, -.0011, .0026 }, -- hy
			{ 0, 0, 0, -.0363, -.0191, 0, 0, .0045, .0004 }, -- hz
			{ 0, 0, 0, .0179, .002, 0, 0, -.0048, -.0002 }, -- tp
			{ 0, -.0082, -.0096, 0, 0, -.004, -.0061, 0, 0 }, -- tr
			{ 0, 0, 0, .0015, .008, 0, 0, .0033, .001 }, -- kp
			{ 0, -.0426, -.0102, 0, 0, -.0029, .0014, 0, 0 }, -- ky
			{ 0, .0024, .0025, 0, 0, -.0035, -.0001, 0, 0 }, -- kr
			{ -.0142, .0177, -.0087, -.001, .0003, .0031, .0054, -.0009, -.0002 }, -- vrx
			{ -.5623, -.0474, .0534, .0217, -.033, -.0004, -.0042, .004, .003 }, -- vry
			{ -.0634, .1411, -.0972, .0286, -.0071, .0024, .012, -.002, .001 }, -- vrz
			{ .1816, -.1537, .0318, .0031, -.0079, -.0224, -.0084, -.0003, -.0005 }, -- frx
			{ .2978, .3282, -.2676, -.038, .0862, .019, .0143, -.0147, -.0121 }, -- fry
			{ .704, -.1052, .0637, -.0062, .0353, -.0073, -.0218, -.0027, .0042 }, -- frz
			{ .0142, .0177, -.0087, .001, -.0003, .0031, .0054, .0009, .0002 }, -- vlx
			{ -.5623, .0474, -.0534, .0217, -.033, .0004, .0042, .004, .003 }, -- vly
			{ -.0634, -.1411, .0972, .0286, -.0071, -.0024, -.012, -.002, .001 }, -- vlz
			{ -.1816, -.1537, .0318, -.0031, .0079, -.0224, -.0084, .0003, .0005 }, -- flx
			{ .2978, -.3282, .2676, -.038, .0862, -.019, -.0143, -.0147, -.0121 }, -- fly
			{ .704, .1052, -.0637, -.0062, .0353, .0073, .0218, -.0027, .0042 }, -- flz
		} },
	run_scared = { low = .28, wide = .28, back = .24, beat = 1.04, most = 3.9, duty = .36, long = 2.1, lift = .36, v = 12.5, lean = -.3665, look = -.0349, toe = .0524,
		way = { 0, .0313, .0769, .141, .2264, .33, .442, .5545, .6693, .7863, .8927, .9666, 1 }, high = { 0, .2778, .5643, .8098, .9715, 1, .8938, .6849, .4391, .2349, .1262, .0681, 0 },
		h = {
			{ 0, -.0223, .0082, 0, 0, -.003, -.0074, 0, 0 }, -- hx
			{ 0, 0, 0, .0405, -.0103, 0, 0, -.0019, .0001 }, -- hy
			{ 0, 0, 0, -.0253, -.023, 0, 0, .0046, .0023 }, -- hz
			{ 0, 0, 0, .013, .004, 0, 0, -.0028, -.0015 }, -- tp
			{ 0, -.0144, -.0016, 0, 0, -.0016, -.008, 0, 0 }, -- tr
			{ 0, 0, 0, -.0031, .0032, 0, 0, .0011, .0002 }, -- kp
			{ 0, -.0297, .0026, 0, 0, -.0015, -.0003, 0, 0 }, -- ky
			{ 0, -.0025, .0007, 0, 0, -.0018, -.001, 0, 0 }, -- kr
			{ .015, .0478, -.023, .0061, -.0011, -.0006, .0061, -.0006, -.0011 }, -- vrx
			{ -.6402, -.0778, .058, .0429, -.0334, .0013, -.0045, -.0002, .0039 }, -- vry
			{ -.0756, .1854, -.0662, .0304, -.0124, -.002, .0122, -.0031, .0001 }, -- vrz
			{ .1192, -.1532, .0523, .0159, -.0058, -.015, -.0113, -.0004, .0003 }, -- frx
			{ .4385, .3458, -.2238, -.0844, .0949, .0072, .0062, -.0055, -.0204 }, -- fry
			{ .4455, -.1694, .064, -.0078, .0475, .0018, -.0442, -.002, .0107 }, -- frz
			{ -.015, .0478, -.023, -.0061, .0011, -.0006, .0061, .0006, .0011 }, -- vlx
			{ -.6402, .0778, -.058, .0429, -.0334, -.0013, .0045, -.0002, .0039 }, -- vly
			{ -.0756, -.1854, .0662, .0304, -.0124, .002, -.0122, -.0031, .0001 }, -- vlz
			{ -.1192, -.1532, .0523, -.0159, .0058, -.015, -.0113, .0004, -.0003 }, -- flx
			{ .4385, -.3458, .2238, -.0844, .0949, -.0072, -.0062, -.0055, -.0204 }, -- fly
			{ .4455, .1694, -.064, -.0078, .0475, -.0018, .0442, -.002, .0107 }, -- flz
		} },
	calm_w = { low = .09, wide = .24, back = .08, beat = 1.1, most = 2.5, duty = .6, long = 1.75, lift = .15, v = 2.8, lean = -.0349, look = -.0524, toe = .0698,
		way = { 0, .0262, .0759, .1457, .2335, .3344, .448, .5717, .699, .8196, .9174, .9788, 1 }, high = { 0, .3003, .6272, .8974, 1, .8915, .634, .3364, .1386, .1131, .08, .05, 0 },
		h = {
			{ 0, -.013, .0061, 0, 0, -.0016, -.0045, 0, 0 }, -- hx
			{ 0, 0, 0, -.0179, -.0054, 0, 0, .0038, -.0057 }, -- hy
			{ 0, 0, 0, .0221, -.0172, 0, 0, .0043, .0032 }, -- hz
			{ 0, 0, 0, -.0106, .0104, 0, 0, -.0029, -.0004 }, -- tp
			{ 0, .0062, -.0364, 0, 0, .0024, -.0026, 0, 0 }, -- tr
			{ 0, 0, 0, -.0056, .0075, 0, 0, .0017, .0008 }, -- kp
			{ 0, .0263, .0962, 0, 0, -.0011, -.003, 0, 0 }, -- ky
			{ 0, -.0029, -.0302, 0, 0, -.0016, .0032, 0, 0 }, -- kr
			{ .1063, .0051, .0078, -.0038, -.0086, .0009, .0034, .0003, .0003 }, -- vrx
			{ -.9522, -.0075, .0001, .0069, -.0052, -.0018, .0006, .0007, 0 }, -- vry
			{ -.0191, .0714, -.0061, -.0266, .0237, .0035, .0023, -.003, -.0014 }, -- vrz
			{ -.109, -.0048, -.0077, .0034, .0093, -.001, -.0033, -.0003, -.0003 }, -- frx
			{ .9827, .0052, -.0019, -.0034, .0026, .0019, -.0021, -.0005, .0002 }, -- fry
			{ .0235, -.0747, .0057, .0286, -.0248, -.0045, -.0025, .0033, .0014 }, -- frz
			{ -.1063, .0051, .0078, .0038, .0086, .0009, .0034, -.0003, -.0003 }, -- vlx
			{ -.9522, .0075, -.0001, .0069, -.0052, .0018, -.0006, .0007, 0 }, -- vly
			{ -.0191, -.0714, .0061, -.0266, .0237, -.0035, -.0023, -.003, -.0014 }, -- vlz
			{ .109, -.0048, -.0077, -.0034, -.0093, -.001, -.0033, .0003, .0003 }, -- flx
			{ .9827, -.0052, .0019, -.0034, .0026, -.0019, .0021, -.0005, .0002 }, -- fly
			{ .0235, .0747, -.0057, .0286, -.0248, .0045, .0025, .0033, .0014 }, -- flz
		} },
	fast_w = { low = .13, wide = .23, back = .1, beat = 1.14, most = 3, duty = .56, long = 1.95, lift = .18, v = 4.6, lean = -.0873, look = -.0524, toe = .0698,
		way = { 0, .0254, .0724, .1404, .2278, .3296, .4435, .5669, .6955, .8192, .9196, .9796, 1 }, high = { 0, .2806, .602, .877, 1, .9291, .7051, .415, .1602, .1131, .08, .0414, 0 },
		h = {
			{ 0, -.0215, .0109, 0, 0, -.0016, -.0047, 0, 0 }, -- hx
			{ 0, 0, 0, -.0144, -.0028, 0, 0, .0022, -.0046 }, -- hy
			{ 0, 0, 0, .0156, -.0193, 0, 0, .0032, .0029 }, -- hz
			{ 0, 0, 0, -.0069, .0109, 0, 0, -.0021, -.0005 }, -- tp
			{ 0, -.0213, -.0083, 0, 0, .001, -.0038, 0, 0 }, -- tr
			{ 0, 0, 0, -.0034, .0066, 0, 0, .0007, -.0006 }, -- kp
			{ 0, .0258, .0603, 0, 0, .0006, -.0016, 0, 0 }, -- ky
			{ 0, -.0156, -.013, 0, 0, -.0009, .0018, 0, 0 }, -- kr
			{ .1172, .0186, .0039, -.0032, -.009, .0007, .0022, -.0005, -.0001 }, -- vrx
			{ -.8901, -.021, -.0056, .0239, .0111, -.0027, .0007, .0004, .0005 }, -- vry
			{ -.0116, .1555, .0419, -.0115, .0176, .0012, -.0002, -.0021, -.0006 }, -- vrz
			{ -.1005, -.0325, -.0055, .0099, .0131, -.0021, -.0046, .0004, .0007 }, -- frx
			{ .9277, .0216, .0014, -.0265, -.0128, .0055, .0012, -.0011, -.0014 }, -- fry
			{ .0491, -.1854, -.0538, .0207, -.0094, -.0018, -.0027, .0017, .0005 }, -- frz
			{ -.1172, .0186, .0039, .0032, .009, .0007, .0022, .0005, .0001 }, -- vlx
			{ -.8901, .021, .0056, .0239, .0111, .0027, -.0007, .0004, .0005 }, -- vly
			{ -.0116, -.1555, -.0419, -.0115, .0176, -.0012, .0002, -.0021, -.0006 }, -- vlz
			{ .1005, -.0325, -.0055, -.0099, -.0131, -.0021, -.0046, -.0004, -.0007 }, -- flx
			{ .9277, -.0216, -.0014, -.0265, -.0128, -.0055, -.0012, -.0011, -.0014 }, -- fly
			{ .0491, .1854, .0538, .0207, -.0094, .0018, .0027, .0017, .0005 }, -- flz
		} },
	run_w = { low = .18, wide = .2, back = .28, beat = 1.02, most = 3.9, duty = .36, long = 2.1, lift = .38, v = 12, lean = -.2269, look = .0175, toe = .0524,
		way = { 0, .0293, .0683, .1263, .2113, .3188, .437, .5516, .6646, .7796, .8874, .964, 1 }, high = { 0, .193, .4183, .6384, .8374, .9753, 1, .8955, .6809, .4351, .2388, .1194, 0 },
		h = {
			{ 0, -.0028, .0037, 0, 0, -.0031, -.0075, 0, 0 }, -- hx
			{ 0, 0, 0, .0638, -.0448, 0, 0, -.0005, .0031 }, -- hy
			{ 0, 0, 0, -.0185, -.0174, 0, 0, .0045, .0014 }, -- hz
			{ 0, 0, 0, .0185, .0009, 0, 0, -.0033, -.0005 }, -- tp
			{ 0, .0093, -.0037, 0, 0, -.0017, -.0057, 0, 0 }, -- tr
			{ 0, 0, 0, .005, .007, 0, 0, .0009, .0023 }, -- kp
			{ 0, -.0737, -.0284, 0, 0, -.0016, -.0001, 0, 0 }, -- ky
			{ 0, .0111, .0158, 0, 0, -.0042, .0031, 0, 0 }, -- kr
			{ -.002, .0055, -.004, .0034, -.0016, .0022, .003, -.0003, -.0002 }, -- vrx
			{ -.5856, -.0305, .0433, .0091, -.0196, -.0006, -.0016, .003, .0035 }, -- vry
			{ -.1251, .0523, -.0522, .0206, -.0071, .0034, .0088, -.0015, .0015 }, -- vrz
			{ .1313, -.0597, .0023, -.0016, .0024, -.0219, .0002, .0002, -.0004 }, -- frx
			{ .2586, .1658, -.1835, -.0089, .0557, .0127, .0101, -.0131, -.0131 }, -- fry
			{ .7455, .0253, .031, .0001, .0172, -.0095, -.0086, .0002, .0023 }, -- frz
			{ .002, .0055, -.004, -.0034, .0016, .0022, .003, .0003, .0002 }, -- vlx
			{ -.5856, .0305, -.0433, .0091, -.0196, .0006, .0016, .003, .0035 }, -- vly
			{ -.1251, -.0523, .0522, .0206, -.0071, -.0034, -.0088, -.0015, .0015 }, -- vlz
			{ -.1313, -.0597, .0023, .0016, -.0024, -.0219, .0002, -.0002, .0004 }, -- flx
			{ .2586, -.1658, .1835, -.0089, .0557, -.0127, -.0101, -.0131, -.0131 }, -- fly
			{ .7455, -.0253, -.031, .0001, .0172, .0095, .0086, .0002, .0023 }, -- flz
		} },
}
-- gestures of people who talk. One sample = the channels of SIGNS, two letters for every number. hands = r l b, peak = seconds until the loud word, size = how far from hanging
D.SIGNS = { "vrx", "vry", "vrz", "frx", "fry", "frz", "vlx", "vly", "vlz", "flx", "fly", "flz", "hp", "hy", "hr", "tp", "tr", "bx", "by", "bz" }
D.TALK = {
	offer_r = { hands = "r", moods = { calm = true, angry = true }, fps = 15, n = 12, peak = 0.33, len = 0.733, d = [[OQHEJrQZWYWzOKE8NUPV[#QNP:P}PaP,OvOeO~OtO2JtIMS6R4ZHO2EBN,PrZwQzP4PzPcP+OsO_O~OtO-MBHyShKnYXNuEUMIQ0ZgR`O}PRPYO~OrOXP$OtODO)H_RdHwX.NbEpLZQCZLSOO^OsPTOrOxOVP&OxOWO|GAP~KbZ4NPF*L%QTZ6T+O8OTPUOoP%OWP(OzOcP1F$P?N|[(N?F8KdQgZ'TINxOXPAOmP0OYP*O~OVO`EaPNP.[,N1F;KbQvZ$TJNvOcOtOiP=ObP+P%N|NqEkQ1Q#[#M~F.L&R)Z/T)NyOlOAOjPIOrP(P&NAMRF'QnRNZbMvEtLSR0Z?SSNwO~NsOtPPP,P%P(M{KsF[R4T@Z#MxE`M&R,ZOS$O$P%NdO~PVPIP#P,MvJ'G_R:V<XuN2ELM^QsZcRGO7P#NeP'PWPdO~P1N5HAI-QzX-WBN_E=N;QEZuQiOUO}NeP(PTPuP#P6]] },
	aside_r = { hands = "r", moods = { calm = true, angry = true }, fps = 15, n = 16, peak = 0.33, len = 1.000, d = [[OcF,N<PcZoRKN@EfM*QfZUS#P~K#PZPLP$OhP$O|NMH/KCSYX@VINEEkLsQaZPS7P#K#QPPZOzOrP$P+N&JtI)U8T<XoNQEkLiQRZOS@NaK#R@PdOwO{P%P3OMM=GNRxQ4Z`NgElL`Q>ZOSJM3K#RMPaP#P#P&P2R,O+FlN>OWZ|NqElLXQ4ZNSPKhK#Q^PXP8P)P&P,SOP3GMKiNEZ/NhEjL^Q=ZOSKK#K#OrPGPHP)P&P'S{PwI3J7JvX$NJEeL|QYZTS-K#K=N/P+PGP(P$P&SmQ=J~L.EuRQN*E`MTQ}Z^RRK#NkLxOgP:P'O~P(SIQ>LKP|E&NRMuE^N.R3ZfQzK#PuL*OGP+P#O}P%S2Q:MJSaEpMKMpE`NSR;ZjQRK-QhKXO.P#O|O}O}S3QEM_SfF+L[MqE_NfR:ZmQAKAR-KPNxOzOuO~O|SZQ&L?OYDwOCMtETNkR4ZoQ;KSQ}L.NuP#OoP&O{T,NPI=J(N9Y7MpEFNsR6ZpQ0L,QKMHO'P9OpP'O}ScJZHNKsU{XIMpEAN~R5ZqQ%M#Q?O6O.PDOsP(O}R6GpIfMaXZV^M|E>O1R)ZtPrN-QYQ7O*PCO}P&OyOnFMK<P4Y{TyNBE7OAQbZ|PbO/R*RhO)P7P&P#Os]] },
	beat_r = { hands = "r", moods = { calm = true, angry = true, sad = true }, fps = 15, n = 15, peak = 0.60, len = 0.933, d = [[LJJlIgVGSsX7OIF0KRPXZ,TYNwTBPlOQOgP-O}O}J_KgJHY/S#UVNxEPM(Q+Z_R}OLRUPnOVObP+O}O{JqLMI^XbRDVRNJEBN;QYZrQiOTO}PTOdOiP*O~OzMXLnGIT#ROZ)MwEONzR1ZqQ+O,MFPCOuOyP&O}OyQtL{FiM{ReZWMNEwNrReZdQ8NoKcO}O{P1P#P#OoSHMFG`KCR/YsM8FCNHS6ZMQvO6K^OfOyP4OvP#OlRlMkGGKiQ2Z5M7F^MdSBZ7RnOaM+OpP&P-OxP%OqP0M^FGOhQoZ{MKFzLMS.YmT5P#N{O|P*OwOtP#P*NDMuF>R:QoZfMfG=KJRmYAUBPCP0P#P&OgOsP&P9O7NaEzQ0Q-[#MvGLK%RYY,UoPTP4OpO}OgOsP(PAR,NoEtMhQ3ZoMvG>K9RVY<UTP^O~O`P$OsOvP'P@SLMZFhL7RZZ.McFwL7RmYkTNPqP%OEP*P(OvP'P6SzKuH.KMTbY#MJFZMoS4Z:RpQ4O|O>P1P7O{P%P,SfIhIlKNV{WFMIFLOKS?ZTQ.QKOxOJP<PAP$P$O}RzGgL(L4Y'U7MbF=PLS$ZdO|QWOvOdPIPDP)P#Op]] },
	small_r = { hands = "r", moods = { calm = true, tired = true, cold = true, sad = true }, fps = 15, n = 10, peak = 0.40, len = 0.600, d = [[NrF=MiQBZUS6OaF(L}P@ZWSEPSNTOaO~OlP;O|P3NkF{MCQcYtTmO4EkN&PpZrR4PWO$OVPAOzPSP2OkN~GcLlQiX_ViNUEUO8QQZ}PoPVO_O_PSP(PePDO[OQHAKxQ6W9XBMyENPHR/ZvOWPUP2OsPQP-PmPHOeP6HuJnP.V?Y0MaE^QQRIZgNJPaPCP3P>P0PnP>OyPxI>InN{V*Y9M^F$RGRQZRMNPsP:PPP,P7PkP(P-QVIHIRN$V1Y&MeFAR^R_ZLMBPxP'PTP$P>PbOlP.Q|I'J1MIV[XSMoFCR9RaZWMuP_OwPFP-PAPKOdOmQ}H2K?MDW{W=N$F'QRRBZjNZP4O{P7P=P=P/OuOCQ_G(LJM{Y[U3NPEUPbQYZ}O?OyP0P+PDP4OmP*O-]] },
	give_r = { hands = "r", moods = { calm = true }, fps = 15, n = 14, peak = 0.33, len = 0.867, d = [[P/G&MOPGYrU,MnEOPVR:ZsOIOYP;P0OvOrP?P%PuP&H`L7Q{V8X~MoEPPbR:ZrO?O:P#P&OpOsPFP%PuO}JXK;T,OVZ@MpEPPkR9ZrO5NtO^OuOmOvPMP%PuP$LAJjUKJ'W_MqEOPsR7ZqO,NTO<OjOmO{PTO}PuP'MWJXUwGtThMsENP{R4ZqO%N?O&OdOnP'PZOvPuP)N<JUV)G;S8MvEMQ)R2ZqNwN4N|OfOqP0P`OnPuP*NSJYV*G)RZMzEKQ6R-ZpNiN3O.OmOtP9P`OhPuP-NJJcU~G&RcN#EIQGR'ZoNVN<OJOuOwP?PVOiPuP3N(JnUwG9SIN*EFQSQ{ZoNJNROnO|O}PAPGOqPtP:MEJ|UuGxTrN-ECQRQxZpNKNvP0P$P)P>P2O|PSPCLEK5UkISVzN'EBQ@Q~ZqN`OBPEP%P1P9OyP)P8PJK'KVT~MKYYM{EEPvR+ZtO*OgPOP&P8P3OgP/P#PPIOL0R}SGZ1MtELPBR4ZuO_O}PRP%P<P-OXP1OtPTG}L|PrX.WSMoEYOiR<ZsP:P)PQP$P:P)OQP1On]] },
	count_r = { hands = "r", moods = { calm = true, cold = true }, fps = 15, n = 10, peak = 0.33, len = 0.600, d = [[P'I7KLR>TmYiOlGtK|ORXRW-P&O~O|OxP*PKOmPlO^J3LcSMNqZOPIHNLCMlW.X8P4PNP[OzP.P7OhPCOEK8M9SGJ@XxQ1IML'KLT2Y9P#Q$Q4P*P/O{OlO}O=K}LnSoHDW.QgJTKMIlPwY2P&Q;QRP8P/ObOpOsO9LEKrT,GtVEQ}K,JtIVOyY(P/Q7QpPDP/OSP#OwO9LAJaT-IVX*QsJ~J:JYQDYZP>Q'QxPLP*OHP1P*O=KgI[SBNXZPQKJ;ImLFT)YcPMPlQmPLO}O>P5P>OIJXI4R,SIZCPjI$IiNBVwXSPSPKQUPDOtO:P-PSO[I'I_Q-VkXgOtGOJHP#Y'VLPRP2Q;P8OlO=OvP[OaGGJxPXY1V;NqF,L0Q4Z=T%P^OyQ#P,OhOIOdPN]] },
	left_out = { hands = "l", moods = { calm = true }, fps = 15, n = 22, peak = 0.00, len = 1.400, d = [[QXL[J3Q?JcYaOaRcFdOyKbZ8N3LrOZPJP<P(P#P%QsJvKHOONKZ~O:R@E_PhMNZmN:OOO&PPP4OmO~P/QgIhLlN3QSZrNyQYE/Q)NFZzNUPtO'POP+O_O}P7QLI6MnM?S;Z;NuPoE&Q-O3[%NwP|OPPKP#OUO~P9Q/H}NEM-T7YsNqPHE$Q1OX['NqPUOqPEO~OTO}P=Q#HwNKM;TQYkNhP3E&Q;Oo[&NoPKP0P>P$OYO~P>PxHrN@MTTiYgNkP*E:Q:Ov['O>POOUP:P$OcO~P;PmHlN8MsU$YbO.P0F)PrN~[&OUP=OQP4O~OjP#P5PZHgN3N/U;YZOPP,FXPCN&ZyOlP#OLP1P$OqO}P/PRHbN+N7ULYQOMOiF#PQOR[+OoP<OBP6P%OxO~P(PNHcN)N9UGYUO9OLELPlPR[)OmQ1N~P7P#O}P$P&PLHdN,N:UEYVO1OBE@PtPb[(OiQcNiP4OyO~P#P$PNHdN/N8UDYVO3O=EAPrPg[(OmQONvP1OuO~O~O~PQHeN/N6U@YXOBO7EGPcPn[(OuQ-O(P/OuO}P#O|PQHfN6N7U=YZO}O7EeOxPW[,P'PyO.P*OzO}P#OyPMHcN@N=UKYSQ,O2FLMsOqZvP3Q?O(O~P'O}P#OwPMHaN=NDUTYOR#O#G6KSOOZ2P8R#O8O{P-O|P#OtPNHdN+NGUFYXQfNzG)L2OWZIP*R=OWO}P&OzP#OsPNHjMvNLU*YiOmO*F-OjP>[,OwQhOwP$OtOzO~OvPSHqMvNPTdY{MFO5EmRhPpZgO|PYPAO|OjO~O~OzP[HrN9NEThYwLXO1F8S_PvZLP?O[PYOqOiP%P$O|PiHmNKN2U)YeLUO*F<SdP~ZJPKO9PcOlOqP(O~O{]] },
	right_low = { hands = "r", moods = { calm = true, tired = true }, fps = 15, n = 12, peak = 0.20, len = 0.733, d = [[Q*G4K9N|YHUnPQGYK(NrX~VJO1Q*P&O~O}P`P?P-R)H+JMMqXBW$OxHKJHO<WmWtO;Q;P0O}P(PcP6P5RiHuIwLoWKWZO,I4ItPGV[XwO@Q?P?OyP0PeP%P>S:IVIjKyVbWuNCImIIQiU`YGODQ0PROyP9P_OmPASIIkJ)KSVBW{M|ItIDROUWY<OWPlPZO~P?PNObP0S;IHJgK^VSWrM{I5ImRJVcXSP,PHPNP+P?P5OnOpRhHbKYLGW=WWN-H+JkR,XAW'PpP*P+P1P;OuO}O[QlGxLTMvXCW%NiG/L$Q:YZUJQ[OhOVP2P;OfP,OUP#GKMXPTY<V+OzFZL{OnZ;T9R%O:O3P6P;O^P4OTNSGHN/RpYAU?QGFVMGM~Z?S^R'NMN{P8P8OUP3O`NPGWMeS6XyUjREFuMALZYvSgQeM4NpP4P3OMP+OrPZGvLKPBXNW2RNG>LnL0YETSQ,KcNlP.P*O@P$P']] },
	open_b = { hands = "b", moods = { calm = true, tired = true, cold = true, sad = true, afraid = true }, fps = 15, n = 11, peak = 0.40, len = 0.667, d = [[PZFSP#O4ZxQsNIFCP-Q{ZtQ/Q[PiOYOeO{O}O}OwPOGaO,OHYGUvNNGFN}R(YjTtQDPcOcOgO~P%P$O}PPHPN$OnVjXnNIH;McQkWUW{PHP>P*O{P#P$P$P'PcHqLfOoUbYTN=HqLDQRV$Y7OFP0P>P5O~O~O~O~PhIFKpP'T/Z?NCIdKEPvSeZJO,OvPTP9O|O}O~P*PWJ:K_PkP[[)NUJ`JnO{P`[+OGOjPdP1P*P'P$P0PPJYKNQ)OA['N`K*JNO`OV[,O_OgPeP2P0P*P'P4PVJ8K1PcQLZ~NYJbJ:P?QV[#OmOaPcP5P0P$P'P8PiI=K-OoU,YsNIITJ=Q:U;YdO|OQP`P7P1P&P&P:Q'H(KgO%X.WRN5H%J{QuX@W.P)ORPNP;P/O~P&P5Q9FhL}N^Z*TMN#FTLLR0Z+T/P;OZP@P;P1P%P%P1]] },
	wide_b = { hands = "b", moods = { calm = true }, fps = 15, n = 18, peak = 0.40, len = 1.133, d = [[O_FGO:Q'ZpR7OIFTNmP%ZeRzPlP*OyP)OxO~P#P)OOGzMYS9XBVXO}G~M/MAX=VvPKP-OzP2OzO|P$P,P/J-KoTjR#YpOTIvKYKRS7Y_O~PcO}PBO~P&P#P,QmLMJ^SaLVYwNBL'J:L7NnZEOvPPP#PQO~P%P$P*S+NbJ4P@JTYaM6N;IBOULiZ[P*OcO}PWP#O}P#P$T#PNJKM#J:Y%L;P.I+RxLCZ*P5OcOyPPP$O~P#O{TSQQK5JQJOWzK[Q2IJU8LmY;P?P;OzPIP$P#O~OwTlQjL/HgK$VjK;QKJ3V_MAXPP?P>P#PAP'P'P#OuTwQMM(GHKhU[K.Q'JzWTN-WyP?OrP#P8P)P*P#OsTzQ/MZFpL-TxK)P2KSX2OMWQP7O_P+P5P&P+O~OtTyQ)MmFiL#TcK(O+KoXEQ;W4O}OrP&P4OxO}O}OtTyQ3MmFwKfTgK*N(KyX4RuVyOoO}OqP2OpOxO{OwTxQ9MiG&KVTqK.M8K}WuS~VfOsOuOvP*OoOzO}O{TwQ)M_G*KoU/K3LUL,W[TiVTOwOnO}O}OtO{P#P$TwP@MXF}LzUfK=KeLAW8USVDOqOkP#OpO|P#P%P+TrNgMiFyO[VHKRJELqVNVrUtOwOqP-OgP-P*P%P-TfLGN6GYS}V+K~HZM_U<XjTBOzOlP<ObP;P.P'P-THIqN|I9WzSpLiFvNmSpZ8R#O~OePTOZPFP0P&P,]] },
	wide2_b = { hands = "b", moods = { calm = true }, fps = 15, n = 17, peak = 0.47, len = 1.067, d = [[O>I&MKRSTRYpOLHNM.P'VWX{OXO0PHP-P,O~P$P(OFIOM&ReR[ZLORH|LTOQT}YxOfO.PCP5P+O}P#P*P:J*LcQ/P+[(N}I@L4P?S}ZDO{O6P5P6P+O~P%P+QyJsL`NAMAZ`MkIgL/RFS7ZCP$O6P(P2P,P#P%P*S<KeM#KbL>YTLXJ8L4ThS`YDOsO5O~P/P,O~P$P)T=LMMkHKN$WvK`JfLJVUUMW-OiO0P$P-P*O|P#P&TmLuNXF/RITOK4K&M/W;W*TTOlO/O~P-P)O|O~O{T|LwOMF7U,Q@K)K.M|WWWPS/OtO4OvP*P*O|O~OxT}LgP&FLUcP(K(K7N_WpWWR1P#OHOeP(P/P'O~OuT|LbP=FIU^OaK*K5NnWrWZQwP*OQOVP$P0P%O}OtTzLWP1FFUXP*K-J|NrWeWkQtP,O`OTP$P,P#O}OvTvLAOrFMUZQ(K2JWNnWIX%R%P1OhOLO}P)O}O~OyTmKpOHFqUfR_K>I}NoW$XAR7P:OwOGO{P'P#P$O}T[K%O6GeV@SpKVI-NmV;XnRVPKP/O;OtP#O|P$P&TBIrO7H|W_SzL(G~O'U3YVR9PfP<O4OoO{OxP$P)SvHIOPJNY:ReLjFmOSStZCQ.Q*PJO+OmO|OzP%P*S?G'P.KyZ?PiM^ElP2RTZnOuRSPpNqOeOwOvP$P+]] },
	plead_b = { hands = "b", moods = { angry = true, afraid = true }, fps = 15, n = 26, peak = 0.87, len = 1.667, d = [[S2FDQELSZLNSKsGGP<ToZ$OeP^N7OkOBO|PLP.O`SOFrPdKqZ>OQKtGgOCU)YoQ1P=NHOzOQP+P=P7OkSRH&OdJ`Y?RsL4HvNJU@X%UUP#NtP(OXP,OsP$P$RYI|O(LRRfZ4M<JPN#PzPr[&OiOGP2OaP%OHOrP;Q.K5NjR7MdZ_NqKEN,JnL_Y8O=O3PROyP%O-OnPLPzKAN$T$LtYtOFKQMdIKKuW}O&OBPfP>P$O-OwPVQ0KQMNT^LLYLO3K[M3I=KrWoO8O[PaPPP$O-OxP`Q'KeMMUNL0XsO'KoM$H~KfWNOROdP`P[P%O-O~P^PuKnMTV/K|XAO+KwLzHwKOW;OdOnP`PdP%O-P(PSP|K~M1V*KPX/O;KzLCI(K:W:OmP:PJPjP-O9P,PEQJL0K(TVLtY^PCL1JBI1M-X;ONQ?P/P~P3OUP-P7QnL<GcOKROZnQ{LLG^KtR>Z(NoQhOvQ:P?O~P+P4R$LVEwMzSPZBRzL[F3LzSJZ-NyQ7P)Q2PEP:P-P2R&LrEiMyS6ZJSUL{F0LES,Z&O<PvO}PwPIPOP3P:R$L{EvMxS/ZLSoM3F>L)RvY}OgPNP2PnPHPTP9P@QgM7FZNER7ZjSZMDF^K}RYZ%OtP;P?PkP@PGP7PVQ2MdG?OCP,[+S4MbG#KrQ`Z3P/P>P6PcP*O|O|PuQ2MOF:NxQ}ZtS>MKFHLFRPZ5O|P*P1PjP&O^OZPuQGM<EYNVRmZ`SEM.F4LRR|Z.O{P2P-PaO{O@OLPuQHM9EfNTRrZ_SKM'F?LIS)Z)P)PCOwPNP$OFOXPuQIM=EjNRRoZ_S?M%F<LVS,Z,P0P0O}P9P&OPOdPuQRMVEtNHRRZdS2M3F<LbRzZ4P@P0OyO~O|OcOfPuQNM^F/NTR8ZlR`M&FIM&S#Z<PQP5P#OkO{P0OnPaQRLmFwNhR[ZfR#L*G#MESkZ-PQOxP+OiP&PYO~P#Q[K7H@O#SsZDQ;JGH(M{UUYGPHOzP#OnO}PuP-ODQ^I0J8NpVbXnPLH>IhO*X0WPP5O~O{OtOtPuP9O-]] },
	shrug_b = { hands = "b", moods = { calm = true, tired = true }, fps = 15, n = 20, peak = 0.73, len = 1.267, d = [[S5FNP_LAZNOIL8F|ObTBZ6PMOVRUOZOkOtOXP&P'S}GcP=JqYqP+KZHeNnU~Y/R%OpPbOuOuO~OpP&O~TFI$OsIJXvQ%KBJSN6WOW9SrP#O=OxP&P+P2P&OsTUJ$OSHBWmQ}K>KoMSX*TlUzP#O)OmP.P5PVP$OiTZJYO/GnVyRvK@L@M2WwSIW$O{OROYP3P5PpP%OeTaJqNsGiVcS<KAL>LyWcSVW4O{OoORP1P-PuP&OhTfJwN|GmVzRoK?L-LeWRTEVwP%P'OLP,P(PuP(OlToK%N|G~WDR6K4KnM/WiUqUGOvP/OZP/OqPuP&OoT|K=O`GxWZPXK'KpM5WnVTTJO`P/OvP(OlPuP'OjU#KaPNG^W;O5J~LIMqXSV+SbOeOtP7P1OpPuP'ObU$L7Q;G?VUMmJ|M.N7Y7U<S;OvO[P6P6OuPuP(OXU%LkQrG)UgLdJzMdNPYiTLRvP#OAP9PBOxPuP(OSU%M9R.FsU$L1JyN-N`Z,SkRcP,NoP=PKOxPuP*OSU%MVR-F_TRL*JyN8N`Z3SURdP4NCPFPROvPhP&OXU%MaQ}FPTGL<JzMxN^Y|T+RdP?N.PPPROrPBO|OfU$MLQ|F^TfLBJ~LuNJY.UaRrP6P%PLPHOhOiOyOzT}L{REG3U?KoK+KCMjWbW9SNOSU#O*P8OXO:OuP6TzL+RMGtVHK{K7J-MFV[X1SZOLU#MYP.OZO-OpPNTwK'R$HNWVLxK<ISMaV=X[S,OHR}N&P*OoO-OuPbTuJGQIHpX7MwK9IWNIVPXiR1P+LzOwO{P%O-O{Po]] },
	press_b = { hands = "b", moods = { angry = true, calm = true }, fps = 15, n = 25, peak = 1.07, len = 1.600, d = [[OsIPO2P&S.ZaO`IRN(MDR%ZYONPxP4O}P-OWOwOwOcJ^NiR.NMZmP#JZMsKEM<YgO/PSPEP)P)O>O}O~OtK)NBS7LqZ1P%JwM`JfLHY+O+P4PJP-P.O>P(O}P:KAN)S$K~YwP$JsM8J<LQXrO-OkPIP,P2O=P,OvPNK$MBRoLdZ7PLJJLEITN}X~NnOaP:P0P@ORP/OgPZIsKTQ6RTZhQvITJ^JYU3X6NLO8PVP8PVOqP1OVPNIfJ:OxTWZ.SFIdI^J{V5WfNRO-PbO~P_P=P%ONP0JFJGPER%ZxT1J[IhIUTPWrO;O*PfOcPGPTOpO=OnJ<JbQ+Q|ZtT2JFJ*IKTaWaP*N_Q(OfP@PnOoO-OkIlK=QZS%ZVSYIcJNI{U[WJP:NePmOmP5PhP$O-P-IWL<QMRqZ^RoI?K0J&UcWKOnORP+OuP#PSP1O-PVJ-M5Q;Ol[&QcIQKdIwS~XGP1OlP,P#OrPGP*O-Q.KGM,QQKLZ%Q(JNKCIgPNY2P<P(P*O~OeOqOuODQILhKiRcHuX,Q<KiIuJ0O#YFP-P3P-P1ORO?OiO~QaMNIDQ^KYZ)Q}LqGzKXPxZ1OfPQOjPIOJO-OaPUQlMXFeNXQJZxRUM2FCM'RhZCO/Q(O%PeOVO-OhPuQVM<E^NFRkZ^R_M1ErM=RwZEOdPeOQPqOgO-OvPuQYM(EdNCS%ZVS$M>E{LwRkZ?P6PJOZPtOvO-P)PuQgLvEqN6S5ZOS%MBF&LtRhZ>PIP>OTPuO|O-P+PuQiLaF&N2SMZGRJM+F+MKS'ZEPIP7OVPyOyO-P1PuR$LBFaMwSXZ>QNLdFGN0S@ZJPqOlOvPzOuO-P2PuR7KoGzMoS1ZJP.L/G0NxSNZPPFP6O0PoOuO-P1PuR<JuIhMiRjZRN?K1HNPWT&ZAP^ObOGP^OuO2P.PuR<ITK}LpTEYeM8IiJDRgUqY'P^OWOEPFOvO>P+PuR.GxN8L8XSV&LgH4LhT*X[UePRORO6P4O}OSP%Pr]] },
	chop_b = { hands = "b", moods = { angry = true }, fps = 15, n = 10, peak = 0.27, len = 0.600, d = [[P>FpP_O1ZyQmQ`FuMyLaZ'SFP8O+OvO[P.OTP#PuP_HBO%N=W[WvRsH&M8IeX0T4P7NxP/ObP9OoOsPuQxIWM-LDRzZ*T:I)LMH*VDTOOuNmPCOuPBO~OuPkRmJ3K7KGSBYTU1I;KaHaVaU$OwN{P?P8PFP9P'PGSNJEJ4K1U,XYUHI1JwIWW0UWPOO3P,PMP?PDP/P(SdJ:J4K=UoX6U&HvJCJLWNV(PtO[OQPPP;PUP3OpSTIqJnKaV2X2S{HIJ0KZX#VBQ4OzO4PJP8PcP8OcS%H{KzL>W*WgR9G_JJMGXtV2QEP4O3PCP>PmP7O_RGGeM&L{X{UpP?FhKIOWYsU+Q@P@OBP9P<PcP/O_QqFNNLMfZQRkN[EzM7QKZZR|Q+PEOOP0P4P>O|Oa]] },
	chop2_b = { hands = "b", moods = { angry = true }, fps = 15, n = 11, peak = 0.27, len = 0.667, d = [[QeGtM+N@XeVdP_F2NNNrZpR2N-P1OoOxOhPuP8O-RyJ2JLL_U$YASjHIKOJeX$UXMWP-P/P*OrPmP2ORSyL0HXKBS{Y<V*K2IYHyTtW'MkO^PFP6P#PKP2OtT7M5GuK,S9YIW#L|H_H_S2WeN>OAPOP?P,O}P&P=T$MFG{KAR`YgVnMwH:HkR0X2NvO.PRPAP-OZP#P^STLsHWL+QyZ7UzN'H+I.Q^XVOFN{PJPDP+O;OyPuS*K`IaM/R>ZOTSM?G}IuQtY+OhO$P7PFP,O-OsPuRbI{K2McTcYmRhKjH=K:S:YPO}O,P4PCP/O-OoPuR4H*LvMrXFV|PPIbI9N7V&Y1P%O7P(P7P5O.OyPuQjF[O#N#ZYRbNwGmJyPtXeVqP7OAOnP.P3O-OzPuQ7EqPvN^[$OEN7FXLmQxZ1T*PCOUOkP#P5O-OyPu]] },
	lay_b = { hands = "b", moods = { angry = true, calm = true, afraid = true }, fps = 15, n = 11, peak = 0.20, len = 0.667, d = [[QTILL/O4TPZ.QZGCLtL`YHTsNOOCPTOhOyO-OyPnR^KQI/MRRbZPSxItJcIDUJW)N6OlPZOkOxO-OwPuS)M4FqLfRfZ:U%L&HTIdSTXKNMP(POOoP(O-OwPuS(MzEyLpR/ZJU-L|G'JeS.Y:O+P?PNOtP=OLO}PuRoN)EtM)R$ZSTbM;F[K5RmY[OKP^PBP(PNP#P2PURbM{F(M3R0ZST0M<FMKfRnYrOiPzPAP:PPPKP5P<RfMKFTM1RUZJSHLjFWLESDYzP(Q7PFPCPGPhP6P,RmL=GaM;SAZ9RHKTG7M(TPYfP7QUPIPEP>PuP1O{RfJUIGMETqY`Q(IgHTN3VGXvPDR$P9P=P8PuP)OsRGHGKZMAWvWAOLGbJfP;XxVZPeR,P)P0P4PuP#OhQsFXN5MhZIS/N8F5MaQyZVRrPtQ{OhP&P.PbO|OP]] },
	throw_b = { hands = "b", moods = { angry = true }, fps = 15, n = 11, peak = 0.27, len = 0.667, d = [[R>H<PcI.X/S1MdH@O=S_WtVyORP/PgO~PQO-P.OoRuKCOgHrKyWNNcJ7NlOgOv[-OKP_PiP9PNO-P&OjRbMTMpO8FgV+OWK[MiKNJaX^O4Q3PhPcPIO8O~OhR0N0L=SZG(URP'LZLCJYH5UlN{QoP[Q(PLOTOvOkR-NQL$SDFHTPP'M3KkJmGETdOHRGP2Q)PROsOtOjR'NBL7S&F<TKOAM6L$KMG?U8P/RwP#P}PUP;OqOeR/MfLkRZG,V-NNLVL>L~HTWbPMS$OdPpPPPROqOWR^MHMrOLG*VYMTKDLjQ,K|Z>P`S:OJPUP@P`OpOPS9LMO(K?HtW.LlIOMhU?TeXTPbSDO<P@P-PhOoOGSdJTPIF;QXU-LPGRODTsYjR,PYR|O2P4OwPhOsO:ShH@R(IoY-NOLlF=Q>SQZLN`PUR+O3P.OhP_OwO0]] },
	tell_b = { hands = "b", moods = { calm = true }, fps = 15, n = 21, peak = 0.80, len = 1.333, d = [[RiGJNlLpY}SgMYG%N>S(Z(SZPZPYP2OWO*P2O}OtS4HXM;LrXNVMM:GsLmR|X~UoP,PYP7OVO0P4O~P$S?ImKkM=VJX_M3I$KARaW5X&OXPTP:OTO:P9P#P.S$JeJ^N+T=Z)MTJ*J6R*TnYmO:POPBOUOEP<P$P4R<K4J%O@R(ZvNSJxIePxR%ZuNsP@PTO_OKP;P%P4PmK?J#QFP5[%P#K>InNyOz[(N`P8PoOiOQP:P#P.OTK6J;S/O`Z`Q-K;J1M#OKZbNXP;Q*OoOVP9O}P+NxK)JFS_O|ZPQYK+J<KuP.Z@NbP:Q;OsO[P4O~P(NUJ{JET+PSZ@QyK$J4K7PqZ#NqP:QEOwOgP2P#P*NOJjJ6TLQhZ%R0K$J%K$QFYpOAPBQ:P%OrP-P$P)NxJtI~T0QfZ2R0K&IzK-QNYsP%PLPsP/P#P'P&P'ObK:ImSSPpZPQUKRI|L$O8ZBPQPPPUP6P.O|P&P$P;KXImSFO}ZWQ7KUJ/LENRZGPePMP<P@P=OvP#P$PaKlIjSQOtZTQOK=JDKWO0Z1PBP7P'PLPFOiO~O|PlKoImT1P=Z>Q`KGJDK+NqYvO[OpOnPVPSO^P#O{PdKjIzTXP2Z.R$KVJOJ`N/YUO)OROIP[PfOSO~O~P<KcJ1T?O&Z5ROKaJfJlMVYPNpOBO(PWPzOPP#P$OZKOJVT;N-Z*R~KhK-JmL}YBNlO3NwPNQ/OOP#P)O+K&JuToO4Y}SIKLKMIrM}Y&N}O#N{PIQ9ONO}P/O9JtJxTPOgZ1S4K+KZIuNrY6OGNkO%PAQ=OPP#P1OzK6JySmNEZ?RLJ~KSJkNSYdOjN_O&P/Q<ORP&P6]] },
	low_b = { hands = "b", moods = { calm = true, tired = true, sad = true }, fps = 15, n = 32, peak = 0.80, len = 2.067, d = [[T$HVM{JOXlS}L1HkMUUHX5U5Q^OPP7OxOTP(P&P3S|HhMiJJXKTZL7HyM8U:WnUvQeOTP:OyOYP#P&P-SgHdMWJ[X3U:LGH}M$U#WMVRQdOTPAOzOdO~P&P'S3HMMPK1X#V#LjHrLoTPW7W0QeONPKO|OnP&P&P#RBH*MQL6X:VGMIHTLWSLWBWXQWOMPOP#OyP-P'O|QIGoMRMiX_VZNEH-LFQTX+WMQHOOP_P+P#P+P(OwQ'H@MENMWDX3OPH&L9OVX1WSQFOfPhP,P#P*P(OxQIICLnNST&Z9P7HMKtNwW)XQQDOzPlP)P)P'P(O|R)JMKvO(Pz[&PNI(KBO5UWYWQ1P'PjP+PAP5P'P#RTKYK%OkOS[,PgI-K$O.UdYPPxP2PnP>PSP7P&OzRuL|JBPDNCZ}Q/HeJqNIVxXTPhP@PqPMPiPBP%OzS=N5IiOFN/ZyQiH7JyMTW{WCPAPCPpPeP}PCP&OlSjNxI&M$O-ZaROGyK*LeXMVGOFOxPxPrQ5P@P&OnT$NyHlKuOuZ@R|GrK;L2XWUxNLO2Q/PuQAP;P$OoSvN0I@LAP*ZOS2H%KPKaX?U|N)NWQ:PhQAP9P#OrSMLRJ/MHQ%ZiS4H,KUKUX3V)MxNOQ2PcQAP2P#OvRxJXJeMfSuZ1SAG~K,KsXGU}MPNmP|PZQAP(P#P&RRHuJLMNW=X#SSGeJLL:XaUsLuO%PuPXQAOsO}P3R<H&JCMXXMVkSRG`J.LEXXV(LcNuPwPKQAOcO{P;R)H'JKMoXIVwSWGvJ,L:XKV3MEO^POP/QAOVO|PEQ{H0JLN$X=W/SNH)J@L4XDV9N+QSOKOtQAONO{PIR$H(J.MyXGV|SFH(JTL3XEV7NCS?N[O`Q7OMOzPMR%GxITMtXMVsSNGyJIL:XQV*NJT2NAOHQ+ONOwPPQ{GrI)N#X@W+SSGkJ1L@XTV*NYTLNBO5PuOTOtPOQaGxHlN?X4W?SPG^J&LIXVV-NnTdNBN{PcO`OsPNQ=G|HdNdX2WISKGRJ,LOX_V%N|TwN?NjPSOtOrPKQ,GxHkNtX8WESUGNJ<LDXfUrO0TvN;NbPEP&OuPDQ&GwHzNyXAW;SZGLJIL=XjUgO9TiN:NdP9P0OyP4Q.H$I5NoXFW4SZGSJTL:XmUaOATVN;NlP.P8O|P,QGGsIWNPXXVuSPGVJgL>XsUWOGTDN;N~O}P=P$O{Q`G`J/N5XoVQS/GaK#LLXnUjOPT(N7O7OqP=P&OsQaHBJhN*WjWeR-HIK6L`WMWROoS[NGOAObP>P(On]] },
	form_b = { hands = "b", moods = { calm = true }, fps = 15, n = 18, peak = 0.40, len = 1.133, d = [[QLIhLyM.R&ZSN?H>MVR[WJWpPGOcPJOTP:P+P$P$QJJ1L[LmP>Z^NLHYMCR9VOXgP/ORP^OWPAP.P%P&Q_J3L>M=PdZiNAH_M4QwVNXoP)OOPhOcPAP+P$O~Q^J$K}N0Q|ZkNIHRLxQGV{XTP%O[PvOtP@P,P%OwPeJ(KXPJQ}ZxO=HKLZO[W/XQP%OwP{P'P9P)P$OvN|JOKLU%PNYvPpHZLLL=VZX.OrP`PbP8P5P+P%OpNFK+KdWfN,WjQTI3L)J9U)X'OxQ<P'PJP2P+P$OfOUKKKaV#LGX^PEIjKjKWS&YgOaOxOtP^P6P/P$OTQEK8KJQJMuZnN#J)KbPHRkZiO5MSP8PcP/P-P$OIQ|JtK3NYOv[%M@ImK_RvTEYlNxL[P@PhP%P*P#OKP>JgJtQOP:[$NWI7KQPpUMY^NzMhO|PiOnOwO{O[NjJOK2UJQ-Y[PsHvKqLxUwXuO#OTO9PfOaO`OxOkO-J@KKUBQ?Y`QNHwL+K}UeX^O6PtNbPTOaOHOyP%PYJ6KEQsQoZmP2HoL2N6U{Y6OEP|NmP;OcO>O}P=QdJ)KONsRRZiNTHVLJQ7VtX_OSPBO6P'OhO8P'PIQ7IgKdO7S=ZXN`HRL^Q5VwXZOpP/O;OzOrO<P%PQP&I.L#QIU-YjOzHvLXNVUIYXP%P@O%OzOtO=P'PMOFH`LFROVLXcP/IgLBM+R1ZPP4PONzP#OmOEP&PF]] },
	low2_b = { hands = "b", moods = { calm = true, tired = true, afraid = true }, fps = 15, n = 21, peak = 1.20, len = 1.333, d = [[QGK$LUSZN(ZAO%J_MbOQMYZpOsO{OROuO`OzP#P&R?K&LjP1NK[#N7JIMiQuNhZtOtOqOoOuOpO|O~O}RxJILoM1Q{ZUMIIbMrT0S*YqOVOsP'OyOyO~O~O}S#J9M<LLRIZ9M2ISN4TvT/Y*OdO|P*OqP#P$O~O{RdJ:MZL<Q6ZGM8IhNIU^RoY1OvO~P*OgP%O~P#OzRIIcMRKjRzYqMDIDNBV$T*XHOkO~P(OfP(P%P#O~R6H`M:LDV[X1MVH>N3TYWaVYOWP)P,OmP%O~P#P$Q}H1M@M,WyW6MsGfN2S3X~UeOXP)P0OnP#P$P#P%QiH4MEM?WmWJN9GpN)RmXaVCOqO~P-OiO~O~P#P(QlH6MMM6WjWJNMG}N#RcX=VuOzOxP*OiO|O|P$P(QtH.MLM3X#W3NLH%M{RTX5W(P$O~P&OjO|O{P#P&QqH0MCM>WzW=N>H.MuRoW{W7P(P+P#OlP#P#P#P$QlH>M2MEWUWfN)H>MoSIWJWQP6P.O{OsP%P$P#O}QmHTM%MFVrXBMsHUMhS~VgWuPBP%P'O|P(P&O~O{QrI-LsMDU$YUMgHkMYT2V.X=PZO|P4P%P'P$O~OwQmJ2LXN6PpZyMgHhMBT)V9X9PwP&P;P)P$O|P#OxQaK=L.OwLHZRMsHELkSZW;WXP|P.PCP1P$OzP$OxQTKxKBQAKGZ%N-GuL<R{XDVbQ'P5PIPEP%OyP%OwQFL%JCQaM9Z^NRGQKrR.Y%V.Q?P0PTPZP*OxP$OvQ)L+J4R@M@ZSO0GlK`QKXVVyR.P#PMPbP/OxP%OvP_L%JBRxLtZ:OdH9KaPkW`X%S7OeP?PeP5OxP%Os]] },
	ask_b = { hands = "b", moods = { angry = true }, fps = 15, n = 14, peak = 0.27, len = 0.867, d = [[Q[FqOBNAZTS*O?GsNRPuXZV{P1OoP4Q4OoP%P9O6QjIPN*P%T$ZDNhJVM`OPNU[$PGOiP-Q#OsOqP8O-R'LOM*R'J5Y:M}M3M-MbGxW;PSOmP%PbOxOlP:O-RgNFK9PMGtWWM5NwKoNaFKUPPDOhOrPLP#OjP7O-S7O?IBMpJpYYLHOkJEQ}HiX4O{OWOrP9P$OjP*O9S)OjI(MnJ@Y>L;P+JYRAHCWfPJOXO~OlP&OoO~OLRtNpHMMALsZ@LCOCJfRGH^W|P.OUOxOpP/OwO|OQRYM&HSMzP4ZxLQMWJqRuKHYdO_ONOxP0P/P#P$ORR*L,I{PfNy[&M$LHL/QQK(YpOmOcP$P;P-P*O}OVQNM.KbSgH{WhMVM3MYO)H(WePWOsP/P(P+P9OrOuQKNoLNTsFERcMdN^N1KnF>SKPjOvP>O{P%PCOaPKQgO~L)VBF~QGMVOtMuItFiPiP5P)PCO}OzPMOMPuQpPXL+WrH9Q5MUPUMdH_GbPDOiP>P4P#OvPQOMPuQvPqLcXWHzP6MPPcM{H;H(PdORPWP+OyOuPUO^Pu]] },
	ask2_b = { hands = "b", moods = { angry = true, calm = true }, fps = 15, n = 17, peak = 0.33, len = 1.067, d = [[RBHIO|KLXDUgNAG`PeSJZ&S?OrP^O?P2OqP4OyOcR2I<O2K|T{Y+N~H{OkR0V1Y#O[PQO%PDOzPOOxOLR$JdMwO6Nl[$O@JWNONDNjZxNoPFOMPfOzPaOvO>Q+KzLwT{K_XyO^KuMYI}K(WxN#P>O~Q*P#PqOzO5PALNLfXIKPUcOvL_M'GTJ<TFMVOuP8QAP'PtO{O.P%LXLQX{KJTfP&LvLeG.J5S@MbO_P8QKP.PuP%O-OoL`LIXpK#TRP.LuLiG@IySDMmOeP7QTP)PhP(O-OtL[LXXSJjToP'LnL|GvITT%N#P+P2QTOzPRP&O-P9LXLrX&JnU_O`LjMCHlIAU5N?PMP&QAOqP6P&O-PiLPM6W<K4VtO/LhMuInISVXNXPaOwP~OmOvO~O3Q@L5MOUVKwXdNILeNPLeIdXTNsPNOtPTOpOYP&OOR)KWN#QnM>Z[MYLCO4R(JFYDO/O~OlP%O|ODP1OuRgJlO0LFOnZQLoK@P<VmMjXPOUO<OxO^P'OCP4P3SDJ,P^H7TDV[LHIxQrXvV,R^OzNaP-OJP$ODP4PBS`IXQuGlWCQGLJH`S+U~Y+MmP*NPP.ODP%OSP.PJSbI5RFH_X>O@LhGcSdT5YYL?P0NMP'O=P'OnP-PTSWHdR-IIXyOHM4G$SoS8YrL%P.NQP$O6P1P3P'Ph]] },
	hold_b = { hands = "b", moods = { angry = true, calm = true }, fps = 15, n = 14, peak = 0.27, len = 0.867, d = [[QSJ$NZO>QWZ}O<JNMGL9NoZFP)N7OkP+OtOcOhO{Q$KEN#RCLqZFOMKkM$JhK)XLO`NMOnP(OxOJO~PBPzL[LYSOI>X1OWLvL$J2HzV=N[NbOlP=P#O>P/PSPjM?J7S0IjX_P'M^J-J(IWVrMRNhOyPdP&O3P6P_POMAH+QKO%Z}PQMtH@KkMTY}L}N|P'Q.P+O4PKPUP2MJGbQIOt[%PKN-H.L9MWZ3MGO>P)Q6P+OAP8PPOlM1G8QDQBZzOwN#H@LIMGZ4MuOlP3Q=P,ONP5PHOeLkGuR<PtZqO@MZI1KfL8YSN8PJOrQ2P.O`P1PDOfL2IASiO-ZINPLrJ[L$JdXwNqQ4OfPvP*OrP(PEOeK+JbT@ObZ8MmKXL0NnLMZMOBQTOlPWP'P'OsPROoIwKkS}RWZ'MTJ)MbRJQbZeOhQoOrP4O|P1OdPlP1I#LuRfUDYBMdHhN~T*VjWnP&QoP#OZOvP-O^PuP>HENBQSWSX%N1H(P8T1Y+TrP8QeP%OFOzP<OfPuPGH.O[PIXyVXNtH&PgSWYRTNP;QVP%O3O{P;OqPu]] },
	short_b = { hands = "b", moods = { calm = true, angry = true, afraid = true }, fps = 15, n = 11, peak = 0.33, len = 0.667, d = [[RsGKObKVYtRRM9G`OPS}Y`SlP(OhP-P<P,PXP)O-S)I(NVJOVIW6M=IINOSLTwYBP%OUP-PTP*PRP*O-S/JjLeKXPxZ1MDK)LqPgNz[&OxOJP(PjP*PCP'O-R{L2IMLhPqZXMfL=IyOrNj['NwO@P6Q,P)P%OzO-RgM)FyM/R`ZGM~LyG1QMR0ZmN:O1P9Q/O}OQOhO-RuMVFVL{ROZFMjMBFSR.RPZ[NUNuP-P[OsO-OyO_S6MOGULkQ{ZLM=MMGXQ~QZZnNvNpP5O~OqO-P9P1S^LSIBL3R.Z6LmLkILQkQ'ZxO8O4P#OTOtO-P;PISqJaKQK(TjXgLGKAKyS#R[ZDO[OVOuOJO|O-P6PJSiHfN$J[XFTxLGI6NZU)WQVJOyOtO{OQP$O-P+PAS=GQPZKBZ)PhLpGXQBTYZ-P2P$PHO|ObO|O-P'P1]] },
	turn_b = { hands = "b", moods = { calm = true, angry = true }, fps = 15, n = 16, peak = 0.60, len = 1.000, d = [[K5KhJ<XCR$W'M)K<LPR6NdZnOYNXPIPLO8PuP0PuL.JiKoY/QJV1MZJ_N>R+NuZrO^MyP8P8OHPsP1PuLbJHLFXOQ#W,MwJ3O&RpPWZgOuM2P7P(OYPmP3PuM.J7K|VSQgXoMaIVNkS{SIYmP%LgPXP*OdPVP1PuN%IPKRSvTJYHM2HgN2TdVwW@P'LiPiP/OhP>P,PuO@HNKoQnW1X?LfH2MnTdX_U2P&LfPiP%OqP'P*PuQ@GxM5O.XeVqLJHDMlTuX[U&P+N=P;OiO|OxP%PuS9HiO4J}X;UNL$ISN#V+W*V%P3RoNyOJP&OvO}PuTCJuPwFFUAQ_KOKYN^XfSRUwP&R1NwO?P1O}O{PcT^M8QgECNRM1KDMSOeYhM/TQP,NwOqONP9P*P%P=TANPQ.I<GCQsKnMqOwUSHuVPPXMDP6OlP.P2O~OkSCMxOpMxHrX9M&LeOER/JWYMPtN3P'P&P#PGOoOJR;KbO:Q3O-[$N5K%NtO*Nf[#PFQ%ONP.P#PjOoO>RVIfOTNxUfYMMmIgNbPRSWZPP@OvOTP'P-PuOuO;SaHTP:J|YHS+LZI+OKTqWeVDP2NQP9OuP9PuO~ODTAHWQjJ:YBN6KoHgPxV$YAPPOuOlP)OoP<PuP.O>]] },
	mind_b = { hands = "b", moods = { sad = true, tired = true, calm = true }, fps = 15, n = 22, peak = 0.53, len = 1.400, d = [[QiKvG)MtSoZ6MoFFMtRkZIRbP7M1P|P1P<P)P%O|Q*K%GWNZTaY~NCF0N,R-Z_REP[MxP[P#P6P#P$P%PGJCG{OGUKYaNyF,MwQHZdR^PjNoP=OzP/OyP#P+OnIbHLP3V;Y3OcFUL|PWZ=T2PwOWP'O{P/OwO~P2O9IJI/Q/V:Y-PuGbKpN`XoVZQ<P^OqO}P3OyO}P7NeJ)IeRTT,Z$RNIRJiKGUMXQQpRVOYP#P8O~O}P:NyKfIdS+NCZTR|KqIPJ>PyYPQYT4OJP(P6P%O|P?PLMzIzQ}G'V;Q2NAHsLoJaY6PMTAOVP0P*P'O}P;R%OkJyQjE'PSNtPOInOtEMSRNhScOQP9P#P)P$P'R;PWKdQoEGM5N*QPK;PGE)N'LuRtOJPEP%P.P%OnQzP1K>Q-E,N0NWQ:K;P,E'N0K5QwOYPYP)P0P#ObQXNXI'O<HAX$OBOjI'O_G?VxK#P^P<PwP.P.O~O^QrL.FzN,SBZIO[M,FfP)QxZzK#OUQ$Q4P0P+O|O_R4KDG2McTZYqO4L<FEPjSjZIK#NyQVP|P*P&O~OeRIM3H>MqO0ZsNJN$G5Q,Oy[(K#NHR0P:O|O~O~OuRdOEJEP1F%TtMlPMI>P>G1VfK#MnRoOGOuOzP$P)RjPRL@R-EDMTMfQYKfO<E0MiK#M>SFNfOqOwP(P5RUP>LfR?EyKwN.Q/LIO:EgKnK#MGSDNSOnOuP'P9RHO7KCPHD{Q,NWP'J^OFE/R7K#N+R_NdOuOxP%P8RTM:ICM8KrYyNYMZH&P^NIZ}K#OGQUO(O}O~O~P6RIK9HjLtS/Z4NeJ_GVQ9UHY[K#QLPAOCO|P'P$P-Q+J@I0NWT?Z0OAHGHnPdX%W`LzSKO^OLOrP*P$P%]] },
	both_b = { hands = "b", moods = { calm = true, angry = true }, fps = 15, n = 14, peak = 0.87, len = 0.867, d = [[Q?KTJKNpM*Z`OsLRJgP<IeY1QxNfP5P$O~OlO}OnPtMlJZQ^F:U+P1NDJsNkF*TrQ@N-PGP%P#OgO~OhPWO,K2RCE0P*PUOIJhN'EDRUPmN+PSP#P#OaP#OfPUP)J4Q@E#PpP{P.ILMvF<TzP<O8PXP$P&OfP$OiPsPLH4O/HKX,Q4PRH,M~IVXpO|P6P^O|P+OvP*OsQ-PHGKNEK7YvQ0PfGbN.JbYVP'PJPVOqP1P1P.O|P~PIGGNkK?Z#Q-PvGlN$J3Y:P3P?PJOiP4PFP$P%PjP@GGO@K@Z(QQP{H=LnI#X$P)OHP1OgP9P`O~P+P1PPGzPxI=XmQ}Q&H|J{GvUdOhMnP$OdP<PsP%P2OWPdI#S,FATRQmQ8IIJ.G:SRO8LIP8OjP:PuP'P4OZPMIfSzEaQ.Q6QXIKJLFxS7NDL,P^P#P4PoP)P.P;OTIYSpF6SXPZR4HeL;GSV0MRMUPrP>P4PWP&P)Q)N%IaRnH;WMP&R^GWNbIkY-LbPWP:PSP4P>O}P(QfL1JJPlK[Z4OUR_FHP6L9ZLLKSkOKP`P1P&P$P(]] },
	end_b = { hands = "b", moods = { calm = true, angry = true }, fps = 15, n = 21, peak = 0.00, len = 1.333, d = [[QoR*L%S>G;I}KaIgLLV5WQUBONNYQlP'OwP%O}OkQEQ5I:OKEGS=K}IqJiU9VyVwO&N:QbP%P,P'O}P&Q1O#E~NeP6[&LKInIZT@VeWgNoNCQ:P)P9P'O|P6P[M>EvOCRiZhM#IqH{SXVKX?O9NQP`P$P>P&P%P<OJLzF=PfRvZdMvJ@HGRXUQY=O^N}P,P'PFP&OzP6N#LiFfRSR}ZGPyK{H$N8RUZaOiO9OkP0POP$O}P/L?MEGQU2QlYaTAMuH}HQO=X3O~OOOqP+PZP)P#P,K#N:HYWcOuX%VBN|JmEhM{SjO~ONP/O}P`P(P'P)JHNSIOY-NqV:V{O2L8E2MTPAOGO&PrO~POP#P*O}JLN+IQY%OIVMVoNwL?E4MLP/NGNJQeO}P=O~P)O~K`LeG~UwRWY'V(NAJPF%NcTfMLN'R/O}P4P%P&P-O6JlFkPqUJY`SHLzGZK3RIYeM5NQQhP%P/P%P%P6RvIwH(LvVPXMNzK_FpQ,TQZ+NGOYP_OrO}O}P%P/T/IrItK6W,W+LkK(GxSYU=Y+OaP8OVOfOvO{P$P$TAJEJAJ^VfW&LCJqHYT6UXX^P)PCO:OmOwO|P$O{T9K-I~JOUKW|LHJzHaT7UAXkP3PMO+OxOwO}P$O{S|KfIvJaSCY1L^KCHuT6T-YIP>PJNmP#O|P&P$O~SKL1JMKbO(Z4M&K^IlT&QCZ;PYPENTP#P$P(P%P$RbL:KtN4ISXrM_KZKDS6M0Z9Q4PDNIOwP%P*P$P#QnL%MYO;HIX+NSK?M%RmK{Y|QuPBNFOlP%P+P#O|PkKaNwNrIuY6OBJcN5S1NHZSRKPCNPOjO~P&O|Oy]] },
}
return D
