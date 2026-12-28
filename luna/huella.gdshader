shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// El dibujo de una camara y un walkman en la madera: donde estuvieron quedo mas claro, con la orilla marcada.
#include "res://luna/planeta.gdshaderinc"
uniform sampler2D papel : repeat_enable, filter_linear_mipmap;
void vertex() { POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(curvar((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD), 1.0)); }
float caja(vec2 p, vec2 m, float r) { vec2 q = abs(p) - m + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(0.62, 0.36);
	float m = texture(papel, UV * vec2(0.9, 0.5)).g;
	p += (m - 0.5) * 0.010;
	float cam = min(caja(p - vec2(0.12, 0.02), vec2(0.115, 0.080), 0.02), caja(p - vec2(0.13, -0.075), vec2(0.045, 0.025), 0.01));
	float walk = caja(p - vec2(-0.16, 0.01), vec2(0.062, 0.092), 0.014);
	float cable = abs(length(p - vec2(-0.075, -0.075)) - 0.052) - 0.003;
	float d = min(min(cam, walk), max(cable, -p.y - 0.13));
	float adentro = smoothstep(0.004, -0.004, d);
	float linea = smoothstep(0.0075, 0.0025, abs(d)) * smoothstep(0.30, 0.52, m + 0.12);
	vec3 c = mix(vec3(0.97, 0.94, 0.95), vec3(0.24, 0.19, 0.36), linea);
	ALBEDO = c;
	ALPHA = max(adentro * 0.42 * (0.7 + 0.6 * m), linea * 0.75);
}
