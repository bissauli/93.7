shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Los peces del aire: laminas pintadas en acuarela pastel que ondulan de la cabeza a la cola.
#include "res://luna/dibujo.gdshaderinc"
uniform sampler2D peces : repeat_disable, filter_linear_mipmap;
varying vec2 lugar;
varying vec2 adentro;
varying float lejos;
varying float fase;
varying float paleta;
vec3 pastel(float k) { // una vuelta entera de rosa, durazno, manteca, menta, celeste y lila
	k = fract(k) * 6.0;
	vec3 t[7] = {vec3(0.98, 0.72, 0.78), vec3(0.99, 0.80, 0.66), vec3(0.98, 0.92, 0.68), vec3(0.70, 0.90, 0.78), vec3(0.66, 0.84, 0.95), vec3(0.79, 0.73, 0.95), vec3(0.98, 0.72, 0.78)};
	int i = int(k);
	return mix(t[i], t[i + 1], smoothstep(0.0, 1.0, fract(k)));
}
void vertex() {
	// INSTANCE_CUSTOM: celda, paleta, fase, ritmo. La malla mira a +X.
	fase = INSTANCE_CUSTOM.z;
	paleta = INSTANCE_CUSTOM.y;
	float atras = 0.5 - VERTEX.x; // 0 en la boca, 1 en la cola
	float t = AHORA * INSTANCE_CUSTOM.w + fase * TAU;
	vec3 v = VERTEX;
	v.z += sin(t - atras * 4.2) * 0.17 * atras * atras + 0.02 * sin(t);
	v.z += abs(v.y) * 0.10 * sin(t * 0.7 + v.y * 6.0); // las aletas largas flotan aparte
	v.y += 0.018 * sin(t * 0.5 + atras * 3.0);
	adentro = UV;
	lugar = vec2((INSTANCE_CUSTOM.x + UV.x) * 0.25, 1.0 - UV.y);
	vec3 w = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
	lejos = distance(w, CAMERA_POSITION_WORLD);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(curvar(w, CAMERA_POSITION_WORLD), 1.0));
}
void fragment() {
	vec4 t = texture(peces, lugar);
	vec2 dx = dFdx(lugar) * vec2(2048.0, 512.0);
	vec2 dy = dFdy(lugar) * vec2(2048.0, 512.0);
	float chico = max(0.5 * log2(max(max(dot(dx, dx), dot(dy, dy)), 1.0)), 0.0);
	if (t.a * (1.0 + chico * 0.25) < 0.42) { discard; }
	float agua = texture(papel, adentro * vec2(0.55, 0.40) + fase).g;
	float flor = texture(papel, adentro * 1.7 + fase * 3.0).g;
	// El color corre por el cuerpo y se mancha donde el agua se junto.
	float k = paleta + adentro.x * 0.34 + agua * 0.42;
	vec3 a = pastel(k);
	vec3 b = pastel(k + 0.36 + 0.10 * adentro.y);
	vec3 c = mix(a, b, t.b);
	c = mix(c, BLANCO, 0.45 * smoothstep(0.50, 0.24, flor));
	c *= 1.0 - 0.13 * smoothstep(0.56, 0.60, flor) * smoothstep(0.70, 0.60, flor); // la orilla seca
	c *= 0.70 + 0.36 * t.g;
	c = mix(c, mix(TINTA, a * 0.42, 0.45), t.r * 0.86 * (1.0 - 0.16 * min(chico, 4.0)));
	ALBEDO = alejar(mix(hora(c) * 1.75, c, dia), lejos * 0.55); // de noche guardan un poco de luz
}
