shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled, fog_disabled;
// La linea clara que rodea lo que se puede tocar. Se redibuja unas veces por segundo.
#include "res://luna/planeta.gdshaderinc"
uniform sampler2D papel : repeat_enable, filter_linear_mipmap;
varying vec3 q;
void vertex() {
	vec3 mide = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize((MODEL_MATRIX * vec4(NORMAL / max(mide * mide, vec3(0.0000001)), 0.0)).xyz);
	q = VERTEX * mide * 40.0 + floor(TIME * 4.0) * 1.7;
	float mano = 1.0 + 0.45 * sin(q.x * 1.3 + q.y * 1.9) * sin(q.z * 1.7 + q.y);
	w += n * 0.0085 * mano * max(distance(w, CAMERA_POSITION_WORLD), 0.3);
	vec3 v = (VIEW_MATRIX * vec4(curvar(w, CAMERA_POSITION_WORLD), 1.0)).xyz;
	v *= 1.0 + 0.04 / max(length(v), 0.3); // un poco mas atras: solo el contorno, no los detalles de adentro
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
}
void fragment() {
	if (sin(q.x * 2.1 + q.y * 1.1) * sin(q.z * 1.6 - q.y * 0.9) > 0.55) { // trazos sueltos
		discard;
	}
	ALBEDO = vec3(1.0, 0.86, 0.50);
}
