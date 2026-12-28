shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
// El vapor de las tazas: dos hilos de aguada que suben y se borran.
#include "res://luna/dibujo.gdshaderinc"
varying float lejos;
void vertex() {
	vec3 raiz = MODEL_MATRIX[3].xyz;
	vec3 lado = vec3(VIEW_MATRIX[0].x, 0.0, VIEW_MATRIX[2].x);
	vec3 w = raiz + normalize(lado) * VERTEX.x + vec3(0.0, VERTEX.y, 0.0);
	lejos = distance(w, CAMERA_POSITION_WORLD);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(curvar(w, CAMERA_POSITION_WORLD), 1.0));
}
void fragment() {
	float y = 1.0 - UV.y;
	float t = AHORA;
	float a = 0.0;
	for (float k = 0.0; k < 2.0; k += 1.0) {
		float x = 0.38 + 0.24 * k + (0.05 + 0.20 * y) * sin(y * (6.0 + k * 1.7) - t * (1.1 + 0.2 * k) + k * 2.1);
		float ancho = 0.035 + 0.075 * y;
		float m = texture(papel, vec2(UV.x * 0.5 + k * 0.3, y * 0.7 - t * 0.10)).g;
		a = max(a, smoothstep(ancho, ancho * 0.25, abs(UV.x - x)) * smoothstep(0.22, 0.62, m + 0.12));
	}
	a *= smoothstep(0.0, 0.16, y) * smoothstep(1.0, 0.45, y) * 0.62 * smoothstep(14.0, 5.0, lejos);
	ALBEDO = hora(vec3(0.985, 0.955, 0.94));
	ALPHA = a;
}
