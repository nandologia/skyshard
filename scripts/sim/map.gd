class_name MapData
## The one level, "Shardfall Basin": 160 x 160 m, mirrored on both axes so all four corners are equal.
## Everything here is a fixed function of position, so every peer builds the same map.
extends RefCounted

const SIZE := 160
const HALF := 80.0
## Corner of the south-west start; the others are mirrors.
const MAIN := Vector2(26, 26)
const NATURAL := Vector2(61, 24)
const STARTS := [Vector2(26, 134), Vector2(134, 134), Vector2(134, 26), Vector2(26, 26)]
const OBELISK := Vector2(80, 80)

static func _smin(a: float, b: float, k: float) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return minf(a, b) - h * h * k * 0.25
static func _wob(x: float, z: float) -> float:
	return sin(x * 0.31 + z * 0.17) * 0.9 + sin(z * 0.43 - x * 0.11 + 1.7) * 0.7 + sin((x + z) * 0.71) * 0.3
static func _seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))

## Terrain height. 0 = basin floor, 4 = high ground, below 0 = the glowing rift.
static func height(x: float, z: float) -> float:
	# fold into one quadrant: a = distance from x edge, b = distance from z edge
	var a := minf(x, SIZE - x); var b := minf(z, SIZE - z)
	var w := _wob(a, b)
	var p := Vector2(a, b)
	# main plateau (rounded box) with one ramp towards the natural
	var q := Vector2(absf(a - 22.0) - 20.0, absf(b - 24.0) - 19.0)
	var plate := Vector2(maxf(q.x, 0), maxf(q.y, 0)).length() + minf(maxf(q.x, q.y), 0.0) + w * 0.9
	var h := 4.0 * (1.0 - smoothstep(-0.6, 1.1, plate))
	var ramp := p - Vector2(37.0, 38.0)            # ramp runs diagonally out of the plateau corner
	var along := ramp.dot(Vector2(0.7071, 0.7071)); var across := absf(ramp.dot(Vector2(-0.7071, 0.7071)))
	if across < 7.0 and along > -7.0 and along < 12.0:
		var rh := 4.0 * (1.0 - smoothstep(-3.0, 10.0, along))
		h = lerpf(h, rh, 1.0 - smoothstep(4.2, 6.2, across))
	# side mesas that split the basin into lanes
	var m1 := p.distance_to(Vector2(20, 66)) - 8.0 + w
	h = maxf(h, 5.0 * (1.0 - smoothstep(-0.7, 1.0, m1)))
	var m2 := _seg(p, Vector2(63, 47), Vector2(69, 50)) - 3.6 + w * 0.7
	h = maxf(h, 4.4 * (1.0 - smoothstep(-0.7, 0.9, m2)))
	# rift: glowing cracks either side of the centre, with land bridges between
	var r1 := _seg(p, Vector2(41, 77), Vector2(56, 70)) - 3.6 + w * 0.6
	h -= 5.0 * (1.0 - smoothstep(-1.6, 0.6, r1))
	# raised centre dais
	var dc := Vector2(x - HALF, z - HALF).length()
	h += 0.7 * (1.0 - smoothstep(9.0, 11.5, dc))
	# rim mountains
	var rim := minf(a, b) + w * 0.6
	h += 9.0 * (1.0 - smoothstep(0.5, 4.2, rim)) + 3.0 * (1.0 - smoothstep(-6.0, 1.0, rim))
	# gentle rolling ground
	h += 0.16 * sin(x * 0.23 + 1.0) * sin(z * 0.19) + 0.07 * sin(x * 0.61) * cos(z * 0.53)
	return h

static func mirror(p: Vector2, i: int) -> Vector2:
	return Vector2(SIZE - p.x if i & 1 else p.x, SIZE - p.y if i & 2 else p.y)

## Resource nodes as [kind, pos, amount]; kind 0 crystal, 1 essence vent. Order is the entity id order.
static func resources() -> Array:
	var out := []
	for i in 4:
		for k in 8:                                         # main crystals: arc behind the HQ
			var ang := PI + (k - 3.5) * 0.215 + PI * 0.25
			out.append([0, mirror((MAIN + Vector2(cos(ang), sin(ang)) * (10.6 + 0.7 * (k % 2))).round(), i), 1500])
		out.append([1, mirror(Vector2(34, 13), i), 3000]); out.append([1, mirror(Vector2(13, 38), i), 3000])
		for k in 7:                                         # natural: arc against the outer rim
			var ang := -PI * 0.5 + (k - 3.0) * 0.23
			out.append([0, mirror((NATURAL + Vector2(cos(ang), sin(ang)) * (10.6 + 0.7 * (k % 2))).round(), i), 1500])
		out.append([1, mirror(Vector2(72, 24), i), 3000])
	for i in 2:                                             # rich crystals on the contested flanks
		for k in 6:
			out.append([0, Vector2(9 + k % 2 if i == 0 else 151 - k % 2, 75 + k * 2), 2200])
	return out

## 1 = walkable ground
static func passability() -> PackedByteArray:
	var g := PackedByteArray(); g.resize(SIZE * SIZE)
	var hs := PackedFloat32Array(); hs.resize((SIZE + 1) * (SIZE + 1))
	for z in SIZE + 1: for x in SIZE + 1: hs[z * (SIZE + 1) + x] = height(x, z)
	for z in SIZE:
		for x in SIZE:
			var i := z * (SIZE + 1) + x
			var a := hs[i]; var b := hs[i + 1]; var c := hs[i + SIZE + 1]; var d := hs[i + SIZE + 2]
			var lo := minf(minf(a, b), minf(c, d)); var hi := maxf(maxf(a, b), maxf(c, d))
			g[z * SIZE + x] = 1 if hi - lo < 0.95 and lo > -1.0 and minf(minf(x, z), minf(SIZE - 1 - x, SIZE - 1 - z)) > 2.0 else 0
	return g
