// Las cosas: un color plano de aguada y rayitas de lapiz del lado de la sombra. El borde lo pone tinta.gdshader.
#include "res://luna/dibujo.gdshaderinc"
uniform vec3 tono : source_color = vec3(0.8);
uniform float veta = 0.0; // 1 = madera, a lo largo de X
uniform float gajos = 0.0; // 1 = rulos gigantes: anillos segun UV.y
varying vec3 punto;
varying vec3 normal;
varying float lejos;

vec3 pintar(vec3 n, vec2 uv) {
	vec3 sol = normalize(mix(vec3(0.10, 0.70, -0.70), vec3(0.55, 0.80, 0.25), dia));
	vec2 p = abs(n.y) > 0.75 ? punto.xz : vec2(punto.x + punto.z, punto.y);
	float mancha = texture(papel, p * 0.45).g;
	float carga = texture(papel, p * 1.7 + 0.37).g; // el agua corre el pigmento: ninguna cosa es de un color parejo
	float grano = texture(papel, p * 3.1).b;
	float de_cerca = smoothstep(15.0, 4.0, lejos);
	vec2 s = aguada_en(dot(n, sol), mancha);
	vec3 c = tono * (0.90 + 0.22 * mancha);
	c = mix(c, tono * (0.55 + 0.45 * tono), 0.10 + 0.42 * smoothstep(0.46, 0.66, carga));
	c = mix(c, c * mix(vec3(1.05, 0.95, 1.02), vec3(0.95, 1.01, 1.06), mancha), 0.8); // un segundo color metido en el mojado
	c = mix(c, mix(tono, BLANCO, 0.55), 0.45 * de_cerca * smoothstep(0.40, 0.27, carga + (grano - 0.5) * 0.30)); // el papel que asoma
	c *= 1.0 - 0.16 * de_cerca * smoothstep(0.018, 0.0, abs(carga - 0.47)); // la orilla seca de la aguada
	c *= mix(vec3(1.0), vec3(0.82, 0.79, 0.92), s.x) * (1.0 - 0.07 * s.y);
	float raya = texture(papel, vec2(p.x + p.y, p.y - p.x) * vec2(0.6, 1.7)).r;
	c = mix(c, c * vec3(0.66, 0.62, 0.78), s.x * smoothstep(0.48, 0.72, raya) * 0.34 * de_cerca); // rayitas de lapiz en la sombra
	if (veta > 0.0) { // pocas vetas, largas y finas
		float v = punto.z * 21.0 + 0.55 * sin(punto.x * 1.9 + floor(punto.z * 3.4) * 2.0) + 0.2 * sin(punto.x * 5.0);
		float hay = smoothstep(0.40, 0.55, texture(papel, vec2(punto.x * 0.22, floor(v) * 0.171)).g);
		c = mix(c, TINTA, 0.42 * veta * hay * smoothstep(0.085, 0.035, abs(fract(v) - 0.5)) * smoothstep(16.0, 5.0, lejos));
	}
	if (gajos > 0.0) {
		c = mix(c, mix(BLANCO, tono, 0.45), 0.7 * smoothstep(0.30, 0.55, sin(uv.x * TAU) * 0.5 + 0.5) * (1.0 - s.x));
		float q = abs(fract(uv.y * 26.0 + 0.10 * sin(uv.x * TAU * 2.0)) - 0.5);
		c = mix(c, TINTA, 0.55 * smoothstep(0.085, 0.045, q));
	}
	return alejar(hora(c), lejos);
}
