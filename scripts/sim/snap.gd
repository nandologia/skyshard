class_name Snap
## Turns the sim state into bytes and back. The host's own screen uses this too, so both players see the same thing.
extends RefCounted

static func encode(s: Sim) -> PackedByteArray:
	var b := StreamPeerBuffer.new(); var count := 0
	b.put_u32(s.n); b.put_u16(0)
	for arr: Array in [s.units, s.buildings]:
		for e: Sim.Ent in arr:
			if e.inside: continue
			count += 1
			var fl := e.state
			if e.st.unit: fl |= ((e.carry_k + 1) << 3 if e.carry else 0) | (32 if s.dug_in(e) else 0) | (64 if s.time < e.aura_r else 0) | (128 if e.bile else 0)
			else: fl = 1 if e.started else 0
			b.put_u16(e.id); b.put_u8(e.type); b.put_u8(e.owner); b.put_u16(int(e.pos.x * 256)); b.put_u16(int(e.pos.y * 256)); b.put_u8(int(fposmod(e.yaw, TAU) / TAU * 256) & 255)
			b.put_u16(ceili(maxf(e.hp, 0))); b.put_u16(int(e.sh)); b.put_u8(int(e.prog * 255)); b.put_u16(e.tgt); b.put_u8(fl)
	var res := PackedInt32Array()
	if s.n % 10 == 1: for e in s.nodes: res.append(e.id); res.append(int(e.hp))
	var pl := []
	for p in s.players: pl.append([int(p.c), int(p.e), int(p.k), p.sup, p.cap, p.mods.era, p.alive, p.done.keys(), p.kills, p.lost, p.team, p.race, p.name] if p.team >= 0 else [])
	var q := {}
	for e in s.buildings:
		if not e.queue.is_empty() or not e.scholars.is_empty() or e.rally.x >= 0: q[e.id] = [e.queue, e.qp, e.scholars.size(), e.rally]
	b.put_var([res, pl, q, s.ob_team, s.ob_prog])
	b.seek(4); b.put_u16(count)
	return b.data_array

## Returns {n, ents: [[id,type,owner,x,z,yaw,hp,sh,prog,tgt,flags]...], res, players, queues, ob_team, ob_prog} or {} if damaged.
static func pack(raw: PackedByteArray) -> PackedByteArray:
	var o := PackedByteArray([0, 0, 0, 0]); o.encode_u32(0, raw.size()); o.append_array(raw.compress(FileAccess.COMPRESSION_ZSTD)); return o
static func unpack(net: PackedByteArray) -> PackedByteArray:
	if net.size() < 8 or net.decode_u32(0) > 262144: return PackedByteArray()
	return net.slice(4).decompress(net.decode_u32(0), FileAccess.COMPRESSION_ZSTD)
static func decode(data: PackedByteArray) -> Dictionary:
	if data.size() < 8: return {}
	var b := StreamPeerBuffer.new(); b.data_array = data
	var out := {"n": b.get_u32()}; var c := b.get_u16(); var es := []
	if data.size() < 6 + c * 17: return {}
	for i in c: es.append([b.get_u16(), b.get_u8(), b.get_u8(), b.get_u16() / 256.0, b.get_u16() / 256.0, b.get_u8() / 256.0 * TAU, b.get_u16(), b.get_u16(), b.get_u8() / 255.0, b.get_u16(), b.get_u8()])
	var t: Variant = b.get_var()
	if not (t is Array) or t.size() != 5: return {}
	out["ents"] = es; out["res"] = t[0]; out["players"] = t[1]; out["queues"] = t[2]; out["ob_team"] = t[3]; out["ob_prog"] = t[4]
	return out
