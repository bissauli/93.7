shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Los bichos-semilla que van a la deriva. Aletean a pocos cuadros por segundo, como dibujados.
#include "res://luna/dibujo.gdshaderinc"
uniform sampler2D plantas : repeat_disable, filter_linear_mipmap;
varying vec2 lugar;
varying flat vec2 celda_;
varying float lejos;
varying float tono;
void vertex() {
	vec3 raiz = envolver(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD);
	float mide = length(MODEL_MATRIX[0].xyz);
	float fase = INSTANCE_CUSTOM.z;
	float t = AHORA * (0.16 + 0.10 * fase) + fase * 40.0;
	raiz += vec3(sin(t) * 1.6 + sin(t * 2.3) * 0.5, sin(t * 1.7) * 0.35, cos(t * 0.8) * 1.4);
	float cuadro = floor(AHORA * 5.0 + fase * 11.0);
	float inclina = -0.55 * cos(t) + 0.15 * sin(cuadro * 2.4) + 0.5;
	vec3 lado = vec3(VIEW_MATRIX[0].x, VIEW_MATRIX[1].x, VIEW_MATRIX[2].x);
	vec3 sube = vec3(VIEW_MATRIX[0].y, VIEW_MATRIX[1].y, VIEW_MATRIX[2].y);
	mide *= smoothstep(1.0, 4.5, distance(raiz, CAMERA_POSITION_WORLD)); // nunca tapa la vista
	vec2 q = vec2(VERTEX.x, VERTEX.y - 0.5) * mide;
	q = vec2(q.x * cos(inclina) - q.y * sin(inclina), q.x * sin(inclina) + q.y * cos(inclina));
	vec3 w = curvar(raiz, CAMERA_POSITION_WORLD) + lado * q.x + sube * q.y;
	lejos = distance(raiz, CAMERA_POSITION_WORLD);
	tono = INSTANCE_CUSTOM.y;
	celda_ = vec2(step(0.5, fract(cuadro * 0.5 + 0.1)), 2.0);
	lugar = (celda_ + vec2(UV.x, 1.0 - UV.y)) * 0.25;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(w, 1.0));
}
void fragment() {
	float chico = achicada(lugar, 2048.0);
	vec4 t = textureGrad(plantas, en_su_celda(lugar, celda_, vec2(0.25), 2048.0, chico), dFdx(lugar), dFdy(lugar));
	if (t.a * (1.0 + chico * 0.30) < 0.40) { // de lejos no se deshace
		discard;
	}
	vec3 alas = mix(vec3(0.86, 0.80, 0.93), vec3(0.97, 0.80, 0.70), step(0.8, tono));
	vec3 c = mix(vec3(0.42, 0.40, 0.62), alas, t.b) * (0.55 + 0.55 * t.g);
	c = mix(c, TINTA, t.r * (1.0 - 0.17 * min(chico, 4.0))); // ni se vuelve una mancha negra
	ALBEDO = alejar(mix(hora(c) * 1.35, c, dia), lejos);
}
