shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// La cierva blanca: papel sin pintar con orilla de lapiz. Se borra a pedazos, como goma sobre el dibujo.
#include "res://luna/dibujo.gdshaderinc"
uniform float borrar = 0.0;
varying vec3 punto;
varying float lejos;
void vertex() {
	punto = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lejos = distance(punto, CAMERA_POSITION_WORLD);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(curvar(punto, CAMERA_POSITION_WORLD), 1.0));
}
void fragment() {
	float m = texture(papel, vec2(punto.x + punto.z, punto.y) * 0.45).g;
	if (m < borrar * 1.1 - 0.05) { discard; }
	float filo = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	vec3 c = mix(vec3(0.985, 0.985, 0.975), vec3(0.78, 0.80, 0.86), smoothstep(0.35, 0.75, filo + (m - 0.45) * 0.6));
	c = mix(c, TINTA, 0.75 * smoothstep(0.74, 0.88, filo));
	ALBEDO = alejar(mix(hora(c) * 1.7, c, dia), lejos * 0.6);
}
