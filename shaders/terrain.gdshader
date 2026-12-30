shader_type spatial;
// Ground: moss / dirt / rock / paving blended by height; also draws the board view's hex grid and territory.
uniform sampler2D moss_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pave_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pave_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D territory : filter_linear;
uniform float board = 0.0;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = VERTEX; wn = NORMAL; }
vec4 pick(vec4 w, vec4 h) { vec4 s = w * (0.25 + h); float m = max(max(s.x, s.y), max(s.z, s.w)) - 0.16; s = max(s - m, 0.0); return s / (s.x + s.y + s.z + s.w); }
float hexedge(vec2 p) { p = abs(p); return max(dot(p, vec2(0.5, 0.8660254)), p.x); }
void fragment() {
	vec2 uv = wp.xz * 0.13; vec3 big = texture(noise, wp.xz * 0.011).rgb; vec3 mid = texture(noise, wp.xz * 0.05).rgb;
	vec2 cuv = abs(wn.x) > abs(wn.z) ? wp.zy : wp.xy; cuv *= 0.16;
	vec2 dx = dFdx(wp.xz), dy = dFdy(wp.xz), cx = dFdx(cuv), cy = dFdy(cuv);
	float cliff = smoothstep(0.86, 0.66, wn.y + (mid.g - 0.5) * 0.12);
	vec4 w; w.y = clamp(COLOR.r + (big.r - 0.5) * 1.5 + (mid.r - 0.5) * 0.7, 0.0, 1.0); w.z = max(cliff, COLOR.g); w.w = clamp(COLOR.b + (mid.g - 0.5) * COLOR.b, 0.0, 1.0);
	w.x = 1.0 - w.y; w.xy *= (1.0 - w.w) * (1.0 - w.z); w.w *= 1.0 - w.z;
	vec4 ma = vec4(0.0), da = vec4(0.0), ra = vec4(0.0), pa = vec4(0.0);
	if (w.x > 0.02) ma = textureGrad(moss_a, uv, dx * 0.13, dy * 0.13);
	if (w.y > 0.02) da = textureGrad(dirt_a, uv * 0.9, dx * 0.117, dy * 0.117);
	if (w.z > 0.02) ra = textureGrad(rock_a, cuv, cx, cy);
	if (w.w > 0.02) pa = textureGrad(pave_a, wp.xz * 0.10, dx * 0.10, dy * 0.10);
	w = pick(w, vec4(ma.a, da.a, ra.a, pa.a));
	ma.rgb = mix(ma.rgb, vec3(0.085, 0.125, 0.065), 0.38); da.rgb = mix(da.rgb, vec3(0.13, 0.095, 0.075), 0.35);
	vec3 alb = ma.rgb * w.x + da.rgb * w.y + ra.rgb * w.z * 1.15 + pa.rgb * w.w;
	vec3 n = vec3(0.0);
	if (w.x > 0.02) n += textureGrad(moss_n, uv, dx * 0.13, dy * 0.13).rgb * w.x;
	if (w.y > 0.02) n += textureGrad(dirt_n, uv * 0.9, dx * 0.117, dy * 0.117).rgb * w.y;
	if (w.z > 0.02) n += textureGrad(rock_n, cuv, cx, cy).rgb * w.z;
	if (w.w > 0.02) n += textureGrad(pave_n, wp.xz * 0.10, dx * 0.10, dy * 0.10).rgb * w.w;
	alb *= mix(vec3(0.72, 0.80, 0.95), vec3(1.25, 1.12, 0.92), big.g) * mix(0.8, 1.15, mid.r);
	float lip = smoothstep(-2.6, -0.7, wp.y);
	vec2 q = n.xy * 2.0 - 1.0; vec3 t1 = w.z > 0.5 ? (abs(wn.x) > abs(wn.z) ? vec3(0, 0, 1) : vec3(1, 0, 0)) : vec3(1, 0, 0); vec3 t2 = w.z > 0.5 ? vec3(0, -1, 0) : vec3(0, 0, 1);
	vec3 nn = normalize(wn + (t1 * q.x - t2 * q.y) * 1.1);
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	ROUGHNESS = n.z; SPECULAR = 0.35; AO = mix(0.45, 1.0, COLOR.a); AO_LIGHT_AFFECT = 0.5;
	EMISSION = vec3(0.12, 0.75, 0.95) * (1.0 - lip) * 1.5 * (0.6 + 0.4 * mid.b);
	if (board > 0.001) {                       // 4 m hexes
		vec2 p = wp.xz / 4.0; const vec2 r = vec2(1.0, 1.7320508); vec2 h = r * 0.5;
		vec2 a = mod(p, r) - h, b = mod(p - h, r) - h; vec2 g = dot(a, a) < dot(b, b) ? a : b; vec2 id = p - g;
		vec4 t = textureLod(territory, id * 4.0 / 160.0, 0.0); float ed = 0.5 - hexedge(g);
		float line = smoothstep(0.035, 0.015, ed); float flat_ok = smoothstep(0.75, 0.9, wn.y);
		vec3 tile = mix(vec3(0.20, 0.24, 0.30), t.rgb, t.a) * mix(0.75, 1.1, fract(sin(dot(floor(id * 7.0), vec2(12.99, 78.23))) * 43.5));
		alb = mix(alb, alb * 0.55 + tile * 0.30, board * flat_ok);
		EMISSION += (mix(vec3(0.22, 0.32, 0.42), t.rgb, t.a) * line * (0.25 + 0.9 * t.a) + t.rgb * t.a * 0.10) * board * flat_ok;
	}
	ALBEDO = alb;
}
