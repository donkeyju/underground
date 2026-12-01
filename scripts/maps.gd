extends RefCounted
## 1층의 맵 4개 데이터 표예요. (마을 / 폐허 들판 / 녹슨 땅굴 / 여왕의 둥지)
## 맵마다: 크기, 바닥 색, 길, 출구(다음 맵으로 가는 곳), 도착 위치, 지형물, 몬스터 굴, 마을 사람
## 좌표는 맵 왼쪽 위가 (0, 0)이에요.
##
## 지형물(props) 종류 t:
##   마을: house, smithy, shop, chief_house, well, lamp, tree, sign, crate
##   폐허: wall, pillar, rock, scrap
##   땅굴: pipe, machine, cart, beam, rock
##   둥지: scrapwall

const MAPS := {
	"village": {
		"name": "지표 마을",
		"size": Vector2(960, 640),
		"safe": true,
		"base": Color("7a6a4c"), "tiles": [Color("83734f"), Color("706146")],
		"roads": [
			{"pts": [Vector2(0, 320), Vector2(960, 320)], "w": 44},
			{"pts": [Vector2(460, 70), Vector2(460, 600)], "w": 40},
		],
		"road_color": Color("a08a66"),
		"plazas": [{"c": Vector2(460, 320), "r": 82}],
		"exits": [
			{"rect": Rect2(935, 290, 25, 60), "to": "field", "entry": "west", "label": "폐허 들판 →"},
		],
		"entries": {"start": Vector2(460, 390), "east": Vector2(895, 320)},
		"npcs": [
			{"id": "smith", "name": "조립공 할머니", "pos": Vector2(250, 250)},
			{"id": "shop", "name": "고물상", "pos": Vector2(690, 250)},
			{"id": "chief", "name": "촌장", "pos": Vector2(230, 525)},
		],
		"props": [
			{"t": "smithy", "p": Vector2(150, 150), "s": Vector2(170, 70)},
			{"t": "shop", "p": Vector2(610, 150), "s": Vector2(160, 70)},
			{"t": "chief_house", "p": Vector2(150, 430), "s": Vector2(160, 70)},
			{"t": "house", "p": Vector2(610, 430), "s": Vector2(130, 62)},
			{"t": "house", "p": Vector2(800, 150), "s": Vector2(110, 58)},
			{"t": "house", "p": Vector2(790, 440), "s": Vector2(120, 60)},
			{"t": "well", "p": Vector2(460, 320)},
			{"t": "lamp", "p": Vector2(110, 290)}, {"t": "lamp", "p": Vector2(350, 290)},
			{"t": "lamp", "p": Vector2(580, 290)}, {"t": "lamp", "p": Vector2(840, 290)},
			{"t": "tree", "p": Vector2(60, 110)}, {"t": "tree", "p": Vector2(905, 575)},
			{"t": "tree", "p": Vector2(60, 590)}, {"t": "tree", "p": Vector2(395, 120)},
			{"t": "tree", "p": Vector2(540, 560)}, {"t": "tree", "p": Vector2(910, 100)},
			{"t": "crate", "p": Vector2(780, 260)}, {"t": "crate", "p": Vector2(800, 268)},
			{"t": "sign", "p": Vector2(915, 280), "text": "폐허 들판"},
		],
		"spawns": [],
	},
	"field": {
		"name": "폐허 들판",
		"size": Vector2(1240, 720),
		"base": Color("68492f"), "tiles": [Color("70503a"), Color("5f432c")],
		"roads": [
			{"pts": [Vector2(0, 360), Vector2(200, 380), Vector2(420, 330), Vector2(640, 380), Vector2(860, 340), Vector2(1060, 370), Vector2(1240, 360)], "w": 38},
		],
		"road_color": Color("85654a"),
		"plazas": [],
		"exits": [
			{"rect": Rect2(0, 330, 25, 60), "to": "village", "entry": "east", "label": "← 지표 마을"},
			{"rect": Rect2(1215, 330, 25, 60), "to": "tunnel", "entry": "west", "label": "녹슨 땅굴 →"},
		],
		"entries": {"west": Vector2(50, 360), "east": Vector2(1190, 360)},
		"npcs": [],
		"props": [
			{"t": "wall", "p": Vector2(240, 170), "s": Vector2(100, 18)},
			{"t": "wall", "p": Vector2(700, 560), "s": Vector2(120, 18)},
			{"t": "wall", "p": Vector2(930, 190), "s": Vector2(70, 18)},
			{"t": "wall", "p": Vector2(520, 230), "s": Vector2(18, 70)},
			{"t": "pillar", "p": Vector2(180, 520)}, {"t": "pillar", "p": Vector2(420, 150)},
			{"t": "pillar", "p": Vector2(560, 610)}, {"t": "pillar", "p": Vector2(820, 120)},
			{"t": "pillar", "p": Vector2(1010, 550)}, {"t": "pillar", "p": Vector2(640, 250)},
			{"t": "pillar", "p": Vector2(330, 470)},
			{"t": "rock", "p": Vector2(330, 620)}, {"t": "rock", "p": Vector2(990, 120)},
			{"t": "rock", "p": Vector2(520, 90)}, {"t": "rock", "p": Vector2(1130, 600)},
			{"t": "rock", "p": Vector2(90, 120)},
			{"t": "scrap", "p": Vector2(770, 450)}, {"t": "scrap", "p": Vector2(150, 260)},
			{"t": "scrap", "p": Vector2(1080, 250)}, {"t": "scrap", "p": Vector2(450, 560)},
			{"t": "sign", "p": Vector2(40, 310), "text": "지표 마을"},
			{"t": "sign", "p": Vector2(1195, 310), "text": "녹슨 땅굴"},
		],
		"spawns": [
			{"pos": Vector2(300, 270), "kind": "mole", "count": 2},
			{"pos": Vector2(430, 520), "kind": "mole", "count": 2},
			{"pos": Vector2(600, 160), "kind": "rat", "count": 1},
			{"pos": Vector2(690, 460), "kind": "mole", "count": 3},
			{"pos": Vector2(860, 280), "kind": "rat", "count": 2},
			{"pos": Vector2(940, 600), "kind": "mole", "count": 2},
			{"pos": Vector2(1060, 160), "kind": "mole", "count": 2},
		],
	},
	"tunnel": {
		"name": "녹슨 땅굴",
		"size": Vector2(1140, 680),
		"base": Color("4a3a31"), "tiles": [Color("54433a"), Color("413229")],
		"roads": [
			{"pts": [Vector2(0, 340), Vector2(1140, 340)], "w": 40},
		],
		"road_color": Color("5a4a3e"),
		"rails": true,
		"plazas": [],
		"exits": [
			{"rect": Rect2(0, 310, 25, 60), "to": "field", "entry": "east", "label": "← 폐허 들판"},
			{"rect": Rect2(1115, 310, 25, 60), "to": "nest", "entry": "west", "label": "여왕의 둥지 →"},
		],
		"entries": {"west": Vector2(50, 340), "east": Vector2(1090, 340)},
		"npcs": [],
		"props": [
			{"t": "beam", "p": Vector2(200, 300)}, {"t": "beam", "p": Vector2(520, 300)},
			{"t": "beam", "p": Vector2(840, 300)},
			{"t": "pipe", "p": Vector2(160, 150), "s": Vector2(140, 16)},
			{"t": "pipe", "p": Vector2(620, 560), "s": Vector2(160, 16)},
			{"t": "pipe", "p": Vector2(900, 130), "s": Vector2(120, 16)},
			{"t": "machine", "p": Vector2(420, 170)}, {"t": "machine", "p": Vector2(980, 540)},
			{"t": "machine", "p": Vector2(260, 560)},
			{"t": "cart", "p": Vector2(700, 330)}, {"t": "cart", "p": Vector2(360, 335)},
			{"t": "rock", "p": Vector2(60, 600)}, {"t": "rock", "p": Vector2(770, 100)},
			{"t": "rock", "p": Vector2(1080, 90)}, {"t": "rock", "p": Vector2(560, 470)},
			{"t": "sign", "p": Vector2(40, 290), "text": "폐허 들판"},
			{"t": "sign", "p": Vector2(1095, 290), "text": "여왕의 둥지"},
		],
		"spawns": [
			{"pos": Vector2(300, 230), "kind": "bot", "count": 1},
			{"pos": Vector2(380, 500), "kind": "mole", "count": 3},
			{"pos": Vector2(600, 230), "kind": "bot", "count": 2},
			{"pos": Vector2(760, 470), "kind": "mole", "count": 2},
			{"pos": Vector2(900, 240), "kind": "bot", "count": 1},
			{"pos": Vector2(860, 600), "kind": "rat", "count": 1},
		],
	},
	"nest": {
		"name": "여왕의 둥지",
		"size": Vector2(820, 580),
		"base": Color("33261f"), "tiles": [Color("3c2d25"), Color("2b201a")],
		"roads": [
			{"pts": [Vector2(0, 290), Vector2(150, 290)], "w": 40},
		],
		"road_color": Color("4a382c"),
		"plazas": [{"c": Vector2(450, 290), "r": 220}],
		"plaza_color": Color("3a2a20"),
		"exits": [
			{"rect": Rect2(0, 260, 25, 60), "to": "tunnel", "entry": "east", "label": "← 녹슨 땅굴"},
		],
		"entries": {"west": Vector2(60, 290)},
		"npcs": [],
		"props": [
			{"t": "scrapwall", "p": Vector2(250, 90)}, {"t": "scrapwall", "p": Vector2(650, 90)},
			{"t": "scrapwall", "p": Vector2(250, 500)}, {"t": "scrapwall", "p": Vector2(650, 500)},
			{"t": "scrapwall", "p": Vector2(780, 290)},
			{"t": "sign", "p": Vector2(40, 240), "text": "녹슨 땅굴"},
		],
		"spawns": [],
		"boss": Vector2(470, 290),
	},
}
