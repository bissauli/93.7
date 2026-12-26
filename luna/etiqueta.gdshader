shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Un dibujo impreso en una cosa: la cara de un casete, la tapa de un disco. Los dibujos salen de etiquetas.py.
#include "res://luna/objeto.gdshaderinc"
uniform float gastada = 0.0; // 1 = la tapa de un disco, con las orillas peladas
uniform sampler2D impreso : filter_linear_mipmap_anisotropic;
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
	vec2 o = min(UV, 1.0 - UV);
	float borde = exp(-min(o.x, o.y) * 38.0) + 0.5 * exp(-length(o) * 16.0);
	c = mix(c, BLANCO, 0.70 * gastada * smoothstep(0.50, 0.68, borde * 0.55 + (texture(papel, p * 2.3).g - 0.30) * 0.75));
	ALBEDO = alejar(hora(c * mix(vec3(1.0), vec3(0.88, 0.86, 0.95), s)), lejos);
}
