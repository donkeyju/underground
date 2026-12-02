extends RefCounted
## 1층의 맵 데이터 표예요. (마을 / 폐허 들판(허브) / 녹슨 땅굴 / 여왕의 둥지 + 히든맵 쥐굴·가라앉은 집)
## 맵마다: 크기, 바닥 색, 길, 출구(다음 맵으로 가는 곳), 도착 위치, 지형물, 몬스터 굴, 마을 사람
## 좌표는 맵 왼쪽 위가 (0, 0)이에요.
##
## 지형물(props) 종류 t:
##   마을: house, smithy, shop, chief_house, well, lamp, tree, sign, crate
##   폐허: wall, pillar, rock, scrap
##   땅굴: pipe, machine, cart, beam, rock
##   둥지: scrapwall
##
## 특별한 것(specials, special.gd가 그림): workshop(버려진 공방), crack(땅굴 균열), rathole(쥐굴 입구),
##   sunken(반쯤 묻힌 지붕·숨은 문), junk(잡동사니 더미), interior(집 안), heightmarks(키 눈금 문틀),
##   table(식탁), musicbox(오르골)
## 출구에 붙는 조건: "flag" = 이 표시가 켜져야 열림, "need_weapon" = 무기 강화 단계가 이만큼 있어야 통과
## "dark" = 어두운 정도(0~1, 헤드램프가 켜짐), "lights" = 고정 불빛 [[위치, 반지름, 세기], ...]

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
		"specials": [
			{"t": "castle", "p": Vector2(470, 96)},
			{"t": "wellglow", "p": Vector2(460, 322)},
			{"t": "wellseal", "p": Vector2(460, 338)},
			{"t": "letter", "p": Vector2(235, 232)},
			{"t": "silhouette", "p": Vector2(560, 62)},
		],
		"spawns": [],
	},
	"field": {
		"name": "폐허 들판",
		"size": Vector2(1240, 720),
		"base": Color("68492f"), "tiles": [Color("70503a"), Color("5f432c")],
		"roads": [
			{"pts": [Vector2(0, 360), Vector2(200, 380), Vector2(420, 330), Vector2(640, 380), Vector2(860, 340), Vector2(1060, 370), Vector2(1180, 380)], "w": 38},
			{"pts": [Vector2(640, 380), Vector2(655, 520), Vector2(640, 650)], "w": 30},   # 아래: 땅굴 균열
			{"pts": [Vector2(640, 380), Vector2(628, 290), Vector2(632, 232)], "w": 30},   # 위: 버려진 공방
		],
		"road_color": Color("85654a"),
		"plazas": [],
		"exits": [
			{"rect": Rect2(0, 330, 25, 60), "to": "village", "entry": "east", "label": "← 지표 마을"},
			{"rect": Rect2(612, 664, 56, 30), "to": "tunnel", "entry": "west", "need_weapon": 1, "flag": "stones_done", "hide_glow": true},
			{"rect": Rect2(1068, 270, 26, 18), "to": "rat_den", "entry": "in", "flag": "rat_hole", "hide_glow": true},
			{"rect": Rect2(1138, 646, 24, 20), "to": "sunken_house", "entry": "in", "flag": "sunken_door", "hide_glow": true},
		],
		"entries": {"west": Vector2(50, 360), "crack": Vector2(640, 628), "den": Vector2(1080, 306), "house": Vector2(1150, 694)},
		"rat_hole": Vector2(1081, 280),
		"npcs": [
			{"id": "forge", "name": "버려진 공방", "pos": Vector2(600, 228)},
		],
		"specials": [
			{"t": "workshop", "p": Vector2(645, 206), "s": Vector2(150, 62)},
			{"t": "crack", "p": Vector2(640, 680)},
			{"t": "rathole", "p": Vector2(1081, 280)},
			{"t": "sunken", "p": Vector2(1150, 652), "hidden": "sunken_door"},
			{"t": "herbs", "p": Vector2(110, 440)},
			{"t": "watch", "p": Vector2(470, 372), "hidden": "watch_seen"},
			{"t": "stone", "p": Vector2(330, 120), "sid": "stone1"},
			{"t": "stone", "p": Vector2(880, 650), "sid": "stone2"},
			{"t": "stone", "p": Vector2(1180, 170), "sid": "stone3", "hidden": "stone3_seen"},
		],
		"props": [
			{"t": "wall", "p": Vector2(240, 170), "s": Vector2(100, 18)},
			{"t": "wall", "p": Vector2(720, 560), "s": Vector2(120, 18)},
			{"t": "wall", "p": Vector2(930, 190), "s": Vector2(70, 18)},
			{"t": "wall", "p": Vector2(520, 230), "s": Vector2(18, 70)},
			{"t": "pillar", "p": Vector2(180, 520)}, {"t": "pillar", "p": Vector2(420, 150)},
			{"t": "pillar", "p": Vector2(540, 610)}, {"t": "pillar", "p": Vector2(840, 120)},
			{"t": "pillar", "p": Vector2(1010, 550)}, {"t": "pillar", "p": Vector2(730, 260)},
			{"t": "pillar", "p": Vector2(330, 470)},
			{"t": "rock", "p": Vector2(330, 620)}, {"t": "rock", "p": Vector2(990, 120)},
			{"t": "rock", "p": Vector2(480, 80)}, {"t": "rock", "p": Vector2(1190, 560)},
			{"t": "rock", "p": Vector2(90, 120)},
			{"t": "scrap", "p": Vector2(770, 450)}, {"t": "scrap", "p": Vector2(150, 260)},
			{"t": "scrap", "p": Vector2(1080, 250)}, {"t": "scrap", "p": Vector2(450, 560)},
			{"t": "scrap", "p": Vector2(1104, 258)},
			{"t": "sign", "p": Vector2(40, 310), "text": "지표 마을"},
		],
		"spawns": [
			{"pos": Vector2(300, 270), "kind": "mole", "count": 2},
			{"pos": Vector2(430, 520), "kind": "mole", "count": 2},
			{"pos": Vector2(460, 250), "kind": "rat", "count": 1},
			{"pos": Vector2(800, 480), "kind": "mole", "count": 3},
			{"pos": Vector2(860, 280), "kind": "rat", "count": 2},
			{"pos": Vector2(940, 610), "kind": "mole", "count": 2},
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
		"dark": 0.82,
		"lights": [[Vector2(200, 272), 70.0, 0.8], [Vector2(520, 272), 70.0, 0.8], [Vector2(840, 272), 70.0, 0.8]],
		"plazas": [],
		"exits": [
			{"rect": Rect2(0, 310, 25, 60), "to": "field", "entry": "crack", "label": "↑ 폐허 들판"},
			{"rect": Rect2(1115, 310, 25, 60), "to": "nest", "entry": "west", "label": "여왕의 둥지 →"},
		],
		"entries": {"west": Vector2(50, 340), "east": Vector2(1090, 340)},
		"npcs": [],
		"props": [
			{"t": "beam", "p": Vector2(200, 300)}, {"t": "beam", "p": Vector2(520, 300)},
			{"t": "beam", "p": Vector2(840, 300)},
			{"t": "pipe", "p": Vector2(160, 150), "s": Vector2(140, 16)},
			{"t": "pipe", "p": Vector2(790, 600), "s": Vector2(140, 16)},
			{"t": "pipe", "p": Vector2(900, 130), "s": Vector2(120, 16)},
			{"t": "machine", "p": Vector2(420, 170)}, {"t": "machine", "p": Vector2(980, 540)},
			{"t": "machine", "p": Vector2(260, 560)},
			{"t": "rock", "p": Vector2(60, 600)}, {"t": "rock", "p": Vector2(800, 100)},
			{"t": "rock", "p": Vector2(1080, 90)}, {"t": "rock", "p": Vector2(560, 470)},
			{"t": "sign", "p": Vector2(40, 290), "text": "폐허 들판"},
			{"t": "sign", "p": Vector2(1095, 290), "text": "여왕의 둥지"},
		],
		"specials": [
			{"t": "chasm", "p": Vector2(680, 0)},
			{"t": "oldbot", "p": Vector2(150, 200), "hidden": "bot_glyph"},
			{"t": "record", "p": Vector2(200, 632), "hidden": "record_seen"},
		],
		"spawns": [
			# 끊긴 철로 서쪽 (광차 부품은 여기 경비봇에게서)
			{"pos": Vector2(320, 230), "kind": "bot", "count": 1},
			{"pos": Vector2(380, 500), "kind": "mole", "count": 3},
			{"pos": Vector2(520, 210), "kind": "bot", "count": 1},
			{"pos": Vector2(480, 600), "kind": "bot", "count": 1},
			# 동쪽
			{"pos": Vector2(900, 240), "kind": "bot", "count": 1},
			{"pos": Vector2(880, 470), "kind": "mole", "count": 2},
			{"pos": Vector2(980, 620), "kind": "rat", "count": 1},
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
		"dark": 0.55,
		"lights": [[Vector2(470, 290), 260.0, 0.6]],
		"exits": [
			{"rect": Rect2(0, 260, 25, 60), "to": "tunnel", "entry": "east", "label": "← 녹슨 땅굴"},
		],
		"entries": {"west": Vector2(60, 290)},
		"npcs": [],
		"props": [
			{"t": "scrapwall", "p": Vector2(250, 90)}, {"t": "scrapwall", "p": Vector2(650, 90)},
			{"t": "scrapwall", "p": Vector2(250, 500)}, {"t": "scrapwall", "p": Vector2(650, 500)},
			{"t": "sign", "p": Vector2(40, 240), "text": "녹슨 땅굴"},
		],
		"specials": [
			{"t": "deephole", "p": Vector2(788, 290)},
		],
		"spawns": [],
		"boss": Vector2(470, 290),
	},
	# ───── 히든맵 ─────
	"rat_den": {
		"name": "쥐굴",
		"size": Vector2(760, 480),
		"base": Color("4a3626"), "tiles": [Color("553f2c"), Color("402e20")],
		"roads": [
			{"pts": [Vector2(380, 470), Vector2(380, 320), Vector2(240, 210), Vector2(380, 130), Vector2(560, 200), Vector2(380, 320)], "w": 44},
		],
		"road_color": Color("5e4630"),
		"plazas": [{"c": Vector2(380, 230), "r": 110}],
		"plaza_color": Color("5a422e"),
		"dark": 0.35,
		"lights": [[Vector2(140, 120), 90.0, 0.7], [Vector2(630, 110), 90.0, 0.7], [Vector2(120, 380), 90.0, 0.7], [Vector2(650, 390), 90.0, 0.7], [Vector2(380, 80), 100.0, 0.8]],
		"exits": [
			{"rect": Rect2(355, 455, 50, 25), "to": "field", "entry": "den", "label": "↓ 폐허 들판"},
		],
		"entries": {"in": Vector2(380, 420)},
		"npcs": [],
		"specials": [
			{"t": "junk", "p": Vector2(140, 130)}, {"t": "junk", "p": Vector2(630, 120)},
			{"t": "junk", "p": Vector2(120, 390)}, {"t": "junk", "p": Vector2(650, 400)},
			{"t": "junk", "p": Vector2(380, 92), "big": true},
		],
		"props": [
			{"t": "scrap", "p": Vector2(250, 330)}, {"t": "scrap", "p": Vector2(520, 340)},
			{"t": "rock", "p": Vector2(60, 250)}, {"t": "rock", "p": Vector2(700, 250)},
		],
		"spawns": [
			{"pos": Vector2(220, 200), "kind": "rat", "count": 3},
			{"pos": Vector2(550, 220), "kind": "rat", "count": 3},
			{"pos": Vector2(380, 330), "kind": "rat", "count": 2},
			{"pos": Vector2(380, 170), "kind": "ratking", "count": 1},
		],
		"treasure": Vector2(380, 120),   # 처음 들어오면 쌓여 있는 톱니 더미
	},
	"sunken_house": {
		"name": "가라앉은 집",
		"size": Vector2(440, 300),
		"safe": true,
		"base": Color("3a2e28"), "tiles": [Color("43352d"), Color("332822")],
		"roads": [],
		"road_color": Color("4a3a30"),
		"plazas": [],
		"dark": 0.9,
		"lights": [],
		"exits": [
			{"rect": Rect2(195, 280, 50, 20), "to": "field", "entry": "house", "label": "↓ 밖으로"},
		],
		"entries": {"in": Vector2(220, 250)},
		"npcs": [],
		"specials": [
			{"t": "interior"},
			{"t": "heightmarks", "p": Vector2(96, 96)},
			{"t": "table", "p": Vector2(250, 165)},
			{"t": "musicbox", "p": Vector2(244, 146)},
		],
		"props": [],
		"spawns": [],
		"wick": Vector2(268, 182),   # 오래된 심지가 놓인 곳
	},
}
