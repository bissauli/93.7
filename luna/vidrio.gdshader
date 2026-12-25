shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Lo que se transparenta: suero, fuelle, gotas.
#include "res://luna/objeto.gdshaderinc"
uniform float alfa = 1.0;
void vertex() {
	vec3 mide = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	punto = VERTEX * mide; // el lapiz queda pegado a la cosa
	normal = (MODEL_MATRIX * vec4(NORMAL / max(mide * mide, vec3(0.0000001)), 0.0)).xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lejos = distance(w, CAMERA_POSITION_WORLD);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(curvar(w, CAMERA_POSITION_WORLD), 1.0));
}
void fragment() {
	float filo = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	ALBEDO = mix(pintar(normalize(normal), UV), hora(TINTA), 0.65 * smoothstep(0.62, 0.88, filo));
	ALPHA = alfa;
}
