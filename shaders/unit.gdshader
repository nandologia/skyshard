shader_type spatial;
// Every unit, building and plant. Vertex data: COLOR = swing, phase, edge wear, turret mask; UV2 = AO, wing flap.
#ifdef FX
render_mode cull_disabled;
#endif
uniform vec3 base : source_color = vec3(0.5);
uniform vec3 edge_color : source_color = vec3(0.8);
uniform vec3 glow : source_color = vec3(0.0);
uniform float glow_power = 0.0;
uniform float glow_team = 0.0;         // how much the glow takes the player's colour
uniform float team_mix = 0.0;          // how much the surface takes the player's colour
uniform float rough = 0.6;
uniform float metal = 0.0;
uniform float edge_wear = 0.6;
uniform float bump = 0.7;
uniform float rim = 0.25;
uniform float wind = 0.0;
uniform float subsurface = 0.0;
uniform int style = 0;                 // 0 concord, 1 brood, 2 choir: how it builds and dies
uniform sampler2D detail : filter_linear_mipmap_anisotropic, repeat_enable;
instance uniform vec4 team : source_color = vec4(0.5, 0.5, 0.5, 1.0);
instance uniform vec4 anim = vec4(0.0);     // walk phase, walk amount, kick, turret yaw
instance uniform vec4 fx = vec4(1.0, 0.0, 0.0, 2.0);   // progress, hit flash, dissolve, height
varying vec3 obj;
varying float edge;
void vertex() {
	obj = VERTEX; edge = COLOR.b;
	float a = (anim.x + COLOR.g) * TAU;
	VERTEX.z += -sin(a) * COLOR.r * 0.34 * anim.y;
	VERTEX.y += max(0.0, cos(a)) * COLOR.r * 0.26 * anim.y;      // feet lift, the body stays level
	float flap = max(0.0, 1.0 - UV2.y - 0.004);                   // glTF stores V upside down: 1 in the file means "no flap"
	VERTEX.y += sin(TIME * (wind > 0.0 ? 1.6 : 7.0) + NODE_POSITION_WORLD.x * 0.1) * flap * (wind > 0.0 ? 0.05 : 0.4);
	if (wind > 0.0) VERTEX.x += sin(TIME * 1.3 + MODEL_MATRIX[3].x * 0.4 + MODEL_MATRIX[3].z * 0.3) * flap * wind;
	if (COLOR.a > 0.5) {
		VERTEX.z += anim.z * 0.22;
		float c = cos(anim.w), s = sin(anim.w);
		VERTEX.xz = mat2(vec2(c, -s), vec2(s, c)) * VERTEX.xz; NORMAL.xz = mat2(vec2(c, -s), vec2(s, c)) * NORMAL.xz; TANGENT.xz = mat2(vec2(c, -s), vec2(s, c)) * TANGENT.xz;
	}
#ifdef FX
	if (style == 1) { float g = smoothstep(0.0, 1.0, fx.x); VERTEX *= vec3(mix(0.35, 1.0, g), mix(0.12, 1.0, g), mix(0.35, 1.0, g)) * (1.0 + 0.03 * sin(TIME * 5.0) * (1.0 - fx.x)); }
#endif
}
void fragment() {
	vec4 d = texture(detail, UV);
	vec3 alb = mix(base, team.rgb, team_mix) * mix(1.0, d.a * 1.75, 0.75);
	float e = edge * edge_wear * smoothstep(0.25, 0.75, d.a + 0.15);
	ALBEDO = mix(alb, mix(edge_color, team.rgb * 1.3, team_mix * 0.6), e);
	ROUGHNESS = clamp(rough + (d.b - 0.5) * 0.45 - e * 0.15, 0.06, 1.0);
	METALLIC = metal; SPECULAR = 0.5;
	AO = mix(0.25, 1.0, UV2.x); AO_LIGHT_AFFECT = 0.45;
	NORMAL_MAP = vec3(d.rg, 1.0); NORMAL_MAP_DEPTH = bump;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 g = mix(glow, team.rgb * 1.2 + 0.08, glow_team);
	EMISSION = g * glow_power * (0.55 + 0.6 * d.a + 0.9 * f) * (0.9 + 0.1 * sin(TIME * 2.2 + obj.y * 2.0));
	EMISSION += f * rim * mix(vec3(0.45, 0.6, 0.8), team.rgb, 0.5) + fx.y * vec3(1.0, 0.45, 0.25) * 0.7;
	if (subsurface > 0.0) BACKLIGHT = ALBEDO * subsurface;
#ifdef FX
	float n = d.a * 0.6 + 0.4 * fract(sin(dot(floor(obj.xz * 9.0) + floor(obj.y * 9.0), vec2(12.9, 78.2))) * 437.5);
	vec3 hot = style == 0 ? vec3(1.0, 0.55, 0.15) : (style == 1 ? vec3(0.45, 1.0, 0.25) : vec3(1.0, 0.85, 0.45));
	if (style != 1 && fx.x < 1.0) {
		float line = fx.x * (fx.w + 0.3) - obj.y + (n - 0.5) * 0.25;
		bool grid = style == 0 && (fract(obj.y * 2.2) < 0.09 || fract((obj.x + obj.z) * 1.5) < 0.07 || fract((obj.x - obj.z) * 1.5) < 0.07);
		if (line < 0.0 && !grid && !(style == 2 && f > 0.35 && n > 0.45)) discard;
		if (line < 0.0) { ALBEDO = vec3(0.05); EMISSION = hot * (style == 0 ? 0.5 : 0.8); }
		else EMISSION += hot * 5.0 * smoothstep(0.22, 0.0, line);
	}
	if (fx.z > 0.0) { if (n < fx.z) discard; EMISSION += hot * 6.0 * smoothstep(0.14, 0.0, n - fx.z); }
#endif
}
