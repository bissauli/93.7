shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Crema con la panza a lapiz de oxido: la ballena y las medias lunas de la marea. Con corteza = 1, abedul.
#include "res://luna/dibujo.gdshaderinc"
uniform vec3 tono = vec3(0.975, 0.925, 0.845);
uniform vec3 sombra = vec3(0.56, 0.23, 0.13);
uniform float corteza = 0.0;
varying vec3 punto;
varying vec3 normal;
varying float lejos;
void vertex() {
	vec3 mide = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	punto = (CUSTOM0.w > 1.5 ? CUSTOM0.xyz : VERTEX) * mide;
	normal = (MODEL_MATRIX * vec4(NORMAL / max(mide * mide, vec3(0.0000001)), 0.0)).xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lejos = distance(w, CAMERA_POSITION_WORLD);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(curvar(w, CAMERA_POSITION_WORLD), 1.0));
}
void fragment() {
	vec3 n = normalize(normal);
	float luz_ = dot(n, normalize(vec3(-0.35, 0.80, -0.35)));
	vec2 p = vec2(punto.x + punto.z * 0.7, punto.y);
	float grano = texture(papel, p * vec2(0.5, 1.1)).b * 0.6 + texture(papel, p * 0.9).g * 0.4;
	float s = smoothstep(0.55, -0.55, luz_ + (grano - 0.45) * 0.9);
	vec3 c = mix(tono, sombra, s * s * 0.92);
	if (corteza > 0.5) {
		float ang = atan(punto.z, punto.x) * 1.2;
		float marca = texture(papel, vec2(ang * 0.22, floor(punto.y * 7.0) * 0.137)).g;
		c = mix(tono, sombra, s * 0.45);
		c = mix(c, TINTA, 0.85 * smoothstep(0.55, 0.60, marca) * smoothstep(0.16, 0.08, abs(fract(punto.y * 7.0) - 0.5)));
	}
	ALBEDO = alejar(hora(c), lejos);
}
