shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled, fog_disabled;
// El borde de tinta: la misma malla, dada vuelta y apenas mas grande. El trazo tiembla y engorda.
#include "res://luna/dibujo.gdshaderinc"
uniform float grosor = 0.0021; // radianes, para que se vea igual de cerca y de lejos
varying float lejos;
void vertex() {
	vec3 mide = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize((MODEL_MATRIX * vec4(NORMAL / max(mide * mide, vec3(0.0000001)), 0.0)).xyz);
	lejos = distance(w, CAMERA_POSITION_WORLD);
	vec3 q = (CUSTOM0.w > 1.5 ? CUSTOM0.xyz : VERTEX) * mide * 9.0; // juntada, guarda donde estaba
	float mano = 0.80 + 0.35 * sin(q.x * 1.7 + q.y * 2.3) * sin(q.z * 2.1 + q.y * 1.1 + 1.0);
	w += n * grosor * mano * clamp(lejos, 0.25, 26.0);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(curvar(w, CAMERA_POSITION_WORLD), 1.0));
}
void fragment() { ALBEDO = alejar(hora(TINTA), lejos); }
