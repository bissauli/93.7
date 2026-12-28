shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Un dibujo impreso en una cosa: la cara de un casete. Los dibujos salen de etiquetas.py.
#include "res://luna/objeto.gdshaderinc"
uniform sampler2D impreso : filter_linear_mipmap_anisotropic;
uniform sampler2D letras : filter_linear_mipmap; // la A y la B, una al lado de la otra
uniform float lado = 0.0; // 0 = A, 1 = B
void vertex() {
	vec3 mide = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	punto = VERTEX * mide;
	normal = (MODEL_MATRIX * vec4(NORMAL / max(mide * mide, vec3(0.0000001)), 0.0)).xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lejos = distance(w, CAMERA_POSITION_WORLD);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(curvar(w, CAMERA_POSITION_WORLD), 1.0));
}
void fragment() {
	vec3 sol = normalize(mix(vec3(0.10, 0.70, -0.70), vec3(0.55, 0.80, 0.25), dia));
	float s = aguada_en(dot(normalize(normal), sol), 0.42).x;
	vec2 p = UV * 0.8 + tono.rg;
	float mancha = texture(papel, p).g;
	vec3 c = texture(impreso, UV).rgb * (0.94 + 0.12 * mancha);
	vec2 q = (UV - vec2(0.833, 0.605)) / vec2(0.130, 0.204) + 0.5; // a la derecha de la ventanita
	if (q == clamp(q, 0.0, 1.0)) c = mix(c, vec3(0.125, 0.105, 0.20), texture(letras, vec2((q.x + lado) * 0.5, q.y)).a * 0.94);
	ALBEDO = alejar(hora(c * mix(vec3(1.0), vec3(0.88, 0.86, 0.95), s)), lejos);
}
