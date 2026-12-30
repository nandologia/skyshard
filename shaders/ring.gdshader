shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
varying float sz;
void vertex() { sz = length(MODEL_MATRIX[0].xyz); }
instance uniform vec4 col : source_color = vec4(0.3, 1.0, 0.4, 1.0);
void fragment() { vec2 p = UV * 2.0 - 1.0; float r = length(p); float wd = 0.17 / sz; float a = smoothstep(1.0 - wd * 1.6, 1.0 - wd, r) * smoothstep(1.0, 1.0 - wd * 0.4, r); float seg = step(0.12, fract((atan(p.y, p.x) / TAU + TIME * 0.05) * 4.0)); ALBEDO = col.rgb * 1.4; ALPHA = (a * mix(0.4, 1.0, seg) + 0.05 * smoothstep(0.2, 0.9, r) * min(1.0, 1.2 / sz) * step(r, 0.9)) * col.a; }
