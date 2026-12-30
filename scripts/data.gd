class_name Data
## All game content: races, units, buildings, studies. Pure data, shared by sim, AI and UI.
extends RefCounted

const RACES := ["concord", "brood", "choir"]
const RACE_INFO := {
	"concord": {"name": "Meridian Concord", "tag": "Engineers of steel and patience",
		"color": Color(0.45, 0.72, 1.0),
		"strong": "Longest range. Units dig in when they hold still (+1 range, +2 armour). Riggers repair machines and buildings.",
		"weak": "Slowest army. Caught on the move, it loses its dug-in bonus and gets overrun.",
		"passive": "Entrench: +1 range and +2 armour after standing still for 2 seconds."},
	"brood": {"name": "Verdant Brood", "tag": "A living tide",
		"color": Color(0.55, 0.95, 0.35),
		"strong": "Fastest and most numerous. Everything heals by itself, and rippers hatch in pairs.",
		"weak": "Thin skin and short reach. Massed splash damage and turrets shred it.",
		"passive": "Regrowth: units and buildings heal when out of combat."},
	"choir": {"name": "Auric Choir", "tag": "Light given form",
		"color": Color(1.0, 0.82, 0.35),
		"strong": "Strongest unit for unit. Shields recharge in seconds, so every fight it walks away from costs nothing.",
		"weak": "Expensive and slow to field. Easily outnumbered, and losses are hard to replace.",
		"passive": "Radiance: shields recharge quickly 7 seconds after the last hit."},
}

## role order is the same for each race, so AI and hotkeys work for all of them.
const UNIT_ROLES := ["worker", "basic", "ranged", "heavy", "air"]
const BUILDING_ROLES := ["hq", "supply", "barracks", "extractor", "academy", "turret", "foundry"]

const UNITS := {
	# --- Meridian Concord
	"rigger": {"race": "concord", "role": "worker", "name": "Rigger", "hp": 50, "armor": 0, "tags": ["light", "mech"], "speed": 5.2, "range": 0.7, "dmg": 4, "cd": 1.2, "g": true, "a": false, "c": 50, "e": 0, "sup": 1.0, "time": 11.0, "era": 1, "radius": 0.5, "sight": 9.0, "fx": "melee", "desc": "Gathers, builds and repairs. Can study at the Academy."},
	"vanguard": {"race": "concord", "role": "basic", "name": "Vanguard", "hp": 68, "armor": 0, "tags": ["light"], "speed": 4.6, "range": 6.0, "dmg": 6, "cd": 0.84, "bonus": {"energy": 1}, "g": true, "a": true, "c": 60, "e": 0, "sup": 1.0, "time": 14.0, "era": 1, "radius": 0.5, "sight": 11.0, "fx": "bullet", "desc": "Rifle infantry in power armour. Its rounds disrupt energy units. Hits ground and air."},
	"bulwark": {"race": "concord", "role": "ranged", "name": "Bulwark", "hp": 185, "armor": 2, "tags": ["armored", "mech"], "speed": 4.4, "range": 1.0, "dmg": 12, "cd": 1.2, "bonus": {"light": 5, "energy": 4}, "splash": 1.1, "g": true, "a": false, "c": 110, "e": 20, "sup": 2.0, "time": 19.0, "era": 1, "radius": 0.8, "sight": 10.0, "fx": "slam", "desc": "Shield walker. Holds the front line; its hammer sweeps light units."},
	"longbow": {"race": "concord", "role": "heavy", "name": "Longbow", "hp": 145, "armor": 1, "tags": ["armored", "mech"], "speed": 3.4, "range": 13.0, "minr": 3.5, "dmg": 30, "cd": 2.8, "bonus": {"armored": 14}, "splash": 2.0, "g": true, "a": false, "c": 150, "e": 90, "sup": 3.0, "time": 32.0, "era": 2, "radius": 1.0, "sight": 11.0, "fx": "shell", "desc": "Siege artillery with the longest range in the game. Helpless up close and against air."},
	"kestrel": {"race": "concord", "role": "air", "name": "Kestrel", "hp": 150, "armor": 1, "tags": ["armored", "mech", "air"], "speed": 6.6, "range": 6.0, "dmg": 13, "cd": 1.0, "g": true, "a": true, "c": 130, "e": 80, "sup": 3.0, "time": 30.0, "era": 2, "radius": 0.9, "sight": 13.0, "fx": "bullet", "aura": "range", "desc": "Gunship. Targeting uplink gives nearby allies +1.5 range."},
	# --- Verdant Brood
	"tender": {"race": "brood", "role": "worker", "name": "Tender", "hp": 42, "armor": 0, "tags": ["light", "bio"], "speed": 5.8, "range": 0.7, "dmg": 4, "cd": 1.1, "g": true, "a": false, "c": 50, "e": 0, "sup": 1.0, "time": 11.0, "era": 1, "radius": 0.5, "sight": 9.0, "fx": "melee", "desc": "Gathers and seeds buildings, which then grow by themselves. Can study."},
	"ripper": {"race": "brood", "role": "basic", "name": "Ripper", "hp": 50, "armor": 0, "tags": ["light", "bio"], "speed": 8.2, "range": 0.7, "dmg": 6, "cd": 0.6, "g": true, "a": false, "c": 65, "e": 0, "sup": 0.5, "count": 2, "time": 16.5, "era": 1, "radius": 0.42, "sight": 9.0, "fx": "melee", "desc": "Hatches in pairs. Very fast claws, very little health."},
	"spitter": {"race": "brood", "role": "ranged", "name": "Spitter", "hp": 90, "armor": 0, "tags": ["light", "bio"], "speed": 5.6, "range": 5.5, "dmg": 10, "cd": 1.2, "bonus": {"armored": 7}, "g": true, "a": true, "c": 75, "e": 20, "sup": 1.0, "time": 19.5, "era": 1, "radius": 0.6, "sight": 10.0, "fx": "acid", "desc": "Acid that eats armour. Hits ground and air."},
	"behemoth": {"race": "brood", "role": "heavy", "name": "Behemoth", "hp": 410, "armor": 2, "tags": ["armored", "bio"], "speed": 5.0, "range": 1.3, "dmg": 28, "cd": 1.4, "splash": 1.7, "g": true, "a": false, "c": 210, "e": 120, "sup": 5.0, "time": 38.0, "era": 2, "radius": 1.3, "sight": 10.0, "fx": "slam", "desc": "Living siege beast. Tusks sweep everything in front of it."},
	"sporewing": {"race": "brood", "role": "air", "name": "Sporewing", "hp": 115, "armor": 0, "tags": ["light", "bio", "air"], "speed": 7.6, "range": 4.5, "dmg": 11, "cd": 1.0, "g": true, "a": true, "c": 110, "e": 70, "sup": 2.0, "time": 24.0, "era": 2, "radius": 0.8, "sight": 12.0, "fx": "acid", "aura": "heal", "desc": "Glider that sheds healing spores: nearby allies recover 4 health a second."},
	# --- Auric Choir
	"acolyte": {"race": "choir", "role": "worker", "name": "Acolyte", "hp": 28, "shield": 22, "armor": 0, "tags": ["light", "energy"], "speed": 5.4, "range": 0.7, "dmg": 4, "cd": 1.2, "g": true, "a": false, "c": 50, "e": 0, "sup": 1.0, "time": 11.0, "era": 1, "radius": 0.5, "sight": 9.0, "fx": "melee", "desc": "Gathers and opens warp-ins, which finish by themselves. Can study."},
	"sentinel": {"race": "choir", "role": "basic", "name": "Sentinel", "hp": 90, "shield": 62, "armor": 1, "tags": ["light", "energy"], "speed": 5.2, "range": 0.9, "dmg": 17, "cd": 1.1, "bonus": {"bio": 4}, "splash": 0.4, "g": true, "a": false, "c": 120, "e": 0, "sup": 2.0, "time": 28.0, "era": 1, "radius": 0.6, "sight": 10.0, "fx": "slash", "desc": "Floating blade guardian. Its light sears living things."},
	"prism": {"race": "choir", "role": "ranged", "name": "Prism", "hp": 70, "shield": 70, "armor": 0, "tags": ["light", "energy"], "speed": 4.9, "range": 6.5, "dmg": 9, "cd": 0.7, "bonus": {"armored": 6, "bio": 3}, "ramp": 0.12, "g": true, "a": true, "c": 110, "e": 45, "sup": 2.0, "time": 29.0, "era": 1, "radius": 0.6, "sight": 11.0, "fx": "beam", "desc": "Its beam gets stronger the longer it stays on one target. Hits ground and air."},
	"monolith": {"race": "choir", "role": "heavy", "name": "Monolith", "hp": 230, "shield": 160, "armor": 2, "tags": ["armored", "energy"], "speed": 3.9, "range": 8.0, "dmg": 24, "cd": 1.7, "bonus": {"light": 8}, "splash": 1.8, "g": true, "a": false, "c": 250, "e": 150, "sup": 5.0, "time": 48.0, "era": 2, "radius": 1.3, "sight": 11.0, "fx": "lance", "desc": "Walking obelisk. Its lance burns through packed light units."},
	"seraph": {"race": "choir", "role": "air", "name": "Seraph", "hp": 90, "shield": 90, "armor": 0, "tags": ["light", "energy", "air"], "speed": 6.4, "range": 5.5, "dmg": 12, "cd": 1.0, "g": true, "a": true, "c": 140, "e": 90, "sup": 3.0, "time": 32.0, "era": 2, "radius": 0.8, "sight": 13.0, "fx": "beam", "aura": "shield", "desc": "Projects light: nearby allies of any race gain up to 25 shield."},
}

const BUILDINGS := {
	"hq": {"size": 6, "hp": 1500, "armor": 1, "c": 400, "e": 0, "time": 70.0, "era": 1, "supply": 14, "sight": 13.0, "makes": ["worker"], "territory": 20.0},
	"supply": {"size": 3, "hp": 400, "armor": 1, "c": 90, "e": 0, "time": 18.0, "era": 1, "supply": 10, "sight": 8.0, "territory": 7.0},
	"barracks": {"size": 4, "hp": 900, "armor": 1, "c": 150, "e": 0, "time": 34.0, "era": 1, "sight": 9.0, "makes": ["basic", "ranged"], "territory": 9.0},
	"extractor": {"size": 4, "hp": 450, "armor": 1, "c": 70, "e": 0, "time": 20.0, "era": 1, "sight": 7.0, "territory": 7.0},
	"academy": {"size": 4, "hp": 700, "armor": 1, "c": 120, "e": 0, "time": 30.0, "era": 1, "sight": 9.0, "territory": 9.0, "scholars": 5},
	"turret": {"size": 2, "hp": 380, "armor": 2, "c": 110, "e": 0, "time": 20.0, "era": 1, "sight": 11.0, "territory": 7.0, "range": 8.0, "dmg": 16, "cd": 0.9, "g": true, "a": true},
	"foundry": {"size": 4, "hp": 1000, "armor": 1, "c": 180, "e": 80, "time": 42.0, "era": 2, "sight": 9.0, "makes": ["heavy", "air"], "territory": 9.0},
}
const BUILDING_NAMES := {
	"concord": {"hq": "Command Citadel", "supply": "Depot", "barracks": "Barracks", "extractor": "Essence Pump", "academy": "War College", "turret": "Bastion Turret", "foundry": "Foundry"},
	"brood": {"hq": "Heartwood", "supply": "Nursery", "barracks": "Hatchery", "extractor": "Essence Root", "academy": "Memory Grove", "turret": "Spine Bloom", "foundry": "Titan Womb"},
	"choir": {"hq": "Grand Prism", "supply": "Beacon", "barracks": "Hall of Echoes", "extractor": "Essence Lens", "academy": "Archive of Light", "turret": "Sunspire", "foundry": "Star Forge"},
}
const BUILDING_DESC := {
	"hq": "Drop-off for resources. Trains workers. Lose your last one and you're out.", "supply": "Raises your supply limit by 10.",
	"barracks": "Trains front-line units.", "extractor": "Build on an essence vent, then send up to 3 workers.",
	"academy": "Send workers here as scholars (up to 5). They produce Knowledge, which pays for studies and new eras.",
	"turret": "Automatic defence. Hits ground and air.", "foundry": "Trains heavy and flying units. Needs Era II."}
## race multipliers for buildings
const BUILDING_MODS := {"concord": {"hp": 1.15, "c": 1.0, "time": 1.0, "shield": 0.0}, "brood": {"hp": 0.85, "c": 0.95, "time": 0.95, "shield": 0.0}, "choir": {"hp": 0.62, "c": 1.05, "time": 1.05, "shield": 0.5}}
const TURRET_FX := {"concord": "bullet", "brood": "acid", "choir": "beam"}

## Studies: k = knowledge, c/e = crystal/essence, fx = [scope, stat, op, value]
## scope: unit id, "army", "worker", "player"
const COMMON_STUDIES := [
	{"id": "era2", "name": "Era II", "k": 60, "c": 150, "e": 0, "time": 40.0, "era": 1, "desc": "Unlocks the foundry, heavy units, flyers and Era II studies.", "fx": [["player", "era", "set", 2]]},
	{"id": "era3", "name": "Era III", "k": 160, "c": 250, "e": 150, "time": 60.0, "era": 2, "desc": "Unlocks the final studies. Every unit gains 10% health.", "fx": [["player", "era", "set", 3], ["army", "hp", "mul", 1.1]]},
	{"id": "atk1", "name": "Weapons I", "k": 40, "c": 80, "e": 0, "time": 35.0, "era": 1, "desc": "All combat units deal 12% more damage.", "fx": [["army", "dmg", "mul", 1.12]]},
	{"id": "atk2", "name": "Weapons II", "k": 90, "c": 150, "e": 80, "time": 50.0, "era": 2, "needs": "atk1", "desc": "Another 12% damage for all combat units.", "fx": [["army", "dmg", "mul", 1.12]]},
	{"id": "arm1", "name": "Plating I", "k": 40, "c": 80, "e": 0, "time": 35.0, "era": 1, "desc": "All combat units gain +1 armour.", "fx": [["army", "armor", "add", 1.0]]},
	{"id": "gather", "name": "Better Tools", "k": 30, "c": 60, "e": 0, "time": 25.0, "era": 1, "desc": "Workers gather 20% faster.", "fx": [["player", "gather", "mul", 1.2]]},
]
const RACE_STUDIES := {
	"concord": [
		{"id": "entrench", "name": "Trench Doctrine", "k": 60, "c": 100, "e": 50, "time": 40.0, "era": 1, "desc": "Dug-in units also deal 15% more damage and dig in after 1 second.", "fx": [["player", "entrench", "set", 2]]},
		{"id": "optics", "name": "Siege Optics", "k": 90, "c": 150, "e": 100, "time": 45.0, "era": 2, "desc": "Longbow range +2.", "fx": [["longbow", "range", "add", 2.0]]},
		{"id": "servo", "name": "Servo Joints", "k": 150, "c": 200, "e": 150, "time": 55.0, "era": 3, "desc": "Covers the Concord's weakness: all units move 15% faster.", "fx": [["army", "speed", "mul", 1.15]]}],
	"brood": [
		{"id": "adrenal", "name": "Adrenal Sacs", "k": 60, "c": 100, "e": 50, "time": 40.0, "era": 1, "desc": "Rippers attack 20% faster.", "fx": [["ripper", "cd", "mul", 0.833]]},
		{"id": "bile", "name": "Caustic Bile", "k": 90, "c": 150, "e": 100, "time": 45.0, "era": 2, "desc": "Each acid hit removes 1 armour for 6 seconds, up to 3.", "fx": [["player", "bile", "set", 1]]},
		{"id": "carapace", "name": "Living Carapace", "k": 150, "c": 200, "e": 150, "time": 55.0, "era": 3, "desc": "Covers the Brood's weakness: all units gain 15% health and heal even in combat.", "fx": [["army", "hp", "mul", 1.15], ["player", "carapace", "set", 1]]}],
	"choir": [
		{"id": "stride", "name": "Phase Stride", "k": 60, "c": 100, "e": 50, "time": 40.0, "era": 1, "desc": "Sentinels blink up to 6 metres to reach a target, every 8 seconds.", "fx": [["player", "stride", "set", 1]]},
		{"id": "lattice", "name": "Focused Lattice", "k": 90, "c": 150, "e": 100, "time": 45.0, "era": 2, "desc": "Prism beams build up twice as fast.", "fx": [["prism", "ramp", "mul", 2.0]]},
		{"id": "swiftwarp", "name": "Swift Warp", "k": 150, "c": 200, "e": 150, "time": 55.0, "era": 3, "desc": "Covers the Choir's weakness: units train 25% faster.", "fx": [["player", "train", "mul", 1.25]]}],
}

## Slot colours, indexed by player id.
const TEAM_COLORS := [Color(0.10, 0.42, 1.0), Color(0.05, 0.80, 0.62), Color(1.0, 0.16, 0.10), Color(0.95, 0.35, 0.95)]
const DIFFICULTY := {
	"easy": {"name": "Easy", "income": 0.8, "wave0": 330.0, "every": 170.0, "size": 7.0, "grow": 5.0},
	"normal": {"name": "Normal", "income": 1.0, "wave0": 260.0, "every": 130.0, "size": 10.0, "grow": 7.0},
	"hard": {"name": "Hard", "income": 1.25, "wave0": 210.0, "every": 100.0, "size": 14.0, "grow": 10.0}}

const WORKER_CARRY := 5
const MAX_SUPPLY := 100.0

## Flat type table: every (unit) and (race, building role) has a stable small index for the network.
static var types: Array[Dictionary] = []
static var index := {}

static func _static_init() -> void:
	for id: String in UNITS:
		var d: Dictionary = UNITS[id].duplicate(true)
		d["id"] = id; d["unit"] = true; d["air"] = d.tags.has("air")
		_add(d)
	for race: String in RACES:
		var m: Dictionary = BUILDING_MODS[race]
		for role: String in BUILDING_ROLES:
			var d: Dictionary = BUILDINGS[role].duplicate(true)
			d["id"] = race + "_" + role; d["race"] = race; d["role"] = role; d["unit"] = false; d["air"] = false
			d["name"] = BUILDING_NAMES[race][role]; d["desc"] = BUILDING_DESC[role]
			d["shield"] = roundf(d.hp * m.shield); d["hp"] = roundf(d.hp * m.hp); d["c"] = int(roundf(d.c * m.c / 5.0) * 5); d["time"] = d.time * m.time
			d["tags"] = ["armored", "building"]; d["radius"] = d.size * 0.5; d["speed"] = 0.0; d["sup"] = 0.0
			if role == "turret": d["fx"] = TURRET_FX[race]
			if d.has("makes"):
				var mk := []
				for r: String in d.makes: mk.append(unit_of(race, r))
				d["makes"] = mk
			_add(d)

static func _add(d: Dictionary) -> void:
	d["idx"] = types.size(); index[d.id] = d.idx; types.append(d)

static func unit_of(race: String, role: String) -> String:
	for id: String in UNITS:
		if UNITS[id].race == race and UNITS[id].role == role: return id
	return ""

static func get_type(id: String) -> Dictionary: return types[index[id]]
static func building(race: String, role: String) -> Dictionary: return types[index[race + "_" + role]]
static func studies(race: String) -> Array: return COMMON_STUDIES + RACE_STUDIES[race]
