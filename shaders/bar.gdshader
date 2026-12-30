shader_type spatial;
render_mode unshaded, depth_test_disabled, shadows_disabled, cull_disabled, fog_disabled;
instance uniform vec4 v = vec4(1.0, 0.0, 1.0, 0.0);   // health, shield, bar count, building progress (0 = none)
void vertex() { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0, 0, 0), vec4(0, length(MODEL_MATRIX[1].xyz), 0, 0), vec4(0, 0, 1, 0), MODEL_MATRIX[3]); }
void fragment() {
	vec2 u = UV; bool sh = v.y > 0.0; float top = sh ? 0.42 : 0.0; vec3 c; float a = 0.85;
	if (u.y < top) { c = u.x < v.y ? vec3(0.45, 0.80, 1.0) : vec3(0.05, 0.08, 0.14); }
	else { vec3 h = v.w > 0.0 ? vec3(1.0, 0.8, 0.3) : mix(vec3(1.0, 0.12, 0.08), vec3(0.2, 1.0, 0.3), smoothstep(0.2, 0.75, v.x)); float f = v.w > 0.0 ? v.w : v.x; c = u.x < f ? h * (0.75 + 0.4 * (1.0 - u.y)) : vec3(0.06, 0.07, 0.09); }
	if (fract(u.x * v.z) < 0.10 && u.x > 0.02) c *= 0.35;
	if (u.x < 0.015 || u.x > 0.985 || u.y < 0.08 || u.y > 0.92) c = vec3(0.0);
	ALBEDO = c; ALPHA = a;
}
