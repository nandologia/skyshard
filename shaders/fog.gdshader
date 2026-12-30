shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Fog of war over the finished picture. R = visible now, G = seen before.
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D fog : filter_linear;
uniform float board = 0.0;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
void fragment() {
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0); v.xyz /= v.w;
	vec3 w = (INV_VIEW_MATRIX * vec4(v.xyz, 1.0)).xyz; vec2 u = w.xz / 160.0; float o = 0.9 / 80.0;
	vec2 f = texture(fog, u).rg * 0.4 + (texture(fog, u + vec2(o, 0)).rg + texture(fog, u - vec2(o, 0)).rg + texture(fog, u + vec2(0, o)).rg + texture(fog, u - vec2(0, o)).rg) * 0.15;
	float k = mix(mix(0.80, 0.50, board), mix(0.46, 0.22, board), smoothstep(0.1, 0.9, f.g)); k = mix(k, 0.0, smoothstep(0.15, 0.85, f.r));
	vec2 c = SCREEN_UV - 0.5; float vig = smoothstep(0.35, 0.95, length(c * vec2(1.1, 1.0))) * 0.35;
	ALBEDO = vec3(0.018, 0.028, 0.055); ALPHA = 1.0 - (1.0 - k) * (1.0 - vig);
}
