shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// El papel del valle: la aguada de cada zona, su dibujo a tinta y las sendas sin pintar.
#include "res://luna/dibujo.gdshaderinc"
#include "res://luna/zonas.gdshaderinc"
uniform vec4 sendas[16]; // de xy a zw
uniform int cuantas = 0;
varying vec3 mundo;
varying vec2 plano; // el lugar en el mapa. Las escalas de abajo dan vueltas enteras en 160 m: no hay costura
void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	plano = VERTEX.xz;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(curvar(mundo, CAMERA_POSITION_WORLD), 1.0));
}
float trazo(float v, float w) { // lineas parejas de cerca y de lejos
	float g = max(fwidth(v), 0.0001);
	w = min(w, g * 1.3); // donde el suelo es chato no se hacen charcos de tinta
	return smoothstep(w + g, w, abs(fract(v) - 0.5)) * smoothstep(0.45, 0.15, g);
}
void fragment() {
	vec2 p = plano;
	float lejos = distance(mundo, CAMERA_POSITION_WORLD);
	float a1 = texture(papel, p * 0.05).g;
	float mancha = a1 * 0.65 + texture(papel, p * 0.225 + 0.4).g * 0.35;
	float w[6];
	pesos(p + (a1 - 0.45) * 22.0, w); // las zonas se corren una sobre otra como tinta mojada
	vec3 claro_ = vec3(0.0);
	vec3 medio = vec3(0.0);
	vec3 hondo = vec3(0.0);
	for (int i = 0; i < 6; i++) {
		claro_ += Z_CLARO[i] * w[i];
		medio += Z_MEDIO[i] * w[i];
		hondo += Z_HONDO[i] * w[i];
	}
	vec3 c = mix(claro_, medio, smoothstep(0.22, 0.58, mancha));
	c = mix(c, hondo, 0.70 * smoothstep(0.52, 0.80, mancha));
	float fino = texture(papel, p * 0.25).g;
	// Pergamino: curvas de nivel, como la guarda de un mapa viejo.
	float nivel = mundo.y * 1.5 + a1 * 0.8;
	float linea = w[2] * trazo(nivel, 0.045) * smoothstep(0.24, 0.40, fino);
	c = mix(c, hondo, w[2] * 0.45 * step(0.5, fract(nivel * 0.5 + 0.25)) * smoothstep(0.35, 0.55, mancha));
	// Crema y oxido: olas que se encastran, sombreadas de un lado.
	vec2 q = p * 0.425 + (texture(papel, p * 0.01875).g - 0.45) * 1.2;
	q.x += 0.5 * mod(floor(q.y), 2.0);
	vec2 f = vec2(fract(q.x) - 0.5, fract(q.y));
	float arco = length(vec2(f.x, f.y * 0.62)) - 0.50;
	linea = max(linea, w[3] * smoothstep(1.0, 0.4, abs(arco) / min(max(fwidth(arco) * 2.2, 0.004), 0.030)) * smoothstep(0.26, 0.40, fino));
	c = mix(c, vec3(0.62, 0.26, 0.15), w[3] * 0.60 * smoothstep(-0.26, 0.0, arco) * step(arco, 0.0) * smoothstep(0.35, 0.62, texture(papel, q.yx * vec2(1.25, 0.3529412)).b));
	// Gris: lapiz cruzado. Verde: franjas de luz.
	float raya = trazo((p.x + p.y * 0.78125) * 1.6 + a1 * 2.0, 0.05) * smoothstep(0.50, 0.66, mancha);
	linea = max(linea, w[4] * 0.55 * raya * smoothstep(0.30, 0.45, fino));
	c = mix(c, vec3(0.90, 0.99, 0.58), w[5] * 0.55 * smoothstep(0.48, 0.60, texture(papel, vec2(p.x * 0.03125 + p.y * 0.01875, p.y * 0.075)).g));
	// Las sendas: papel sin pintar entre dos lineas flojas.
	float senda = 99.0;
	for (int i = 0; i < cuantas; i++) {
		vec2 ab = sendas[i].zw - sendas[i].xy;
		vec2 medio_ = sendas[i].xy + ab * 0.5;
		vec2 pp = medio_ + corta(p - medio_);
		float u = clamp(dot(pp - sendas[i].xy, ab) / dot(ab, ab), 0.0, 1.0);
		vec2 lado = normalize(vec2(-ab.y, ab.x));
		senda = min(senda, length(pp - sendas[i].xy - ab * u - lado * sin(u * 9.42) * 1.1));
	}
	senda = min(senda, abs(p.x + sin(p.y * 0.5) * 0.25) + 99.0 * (step(20.5, p.y) + step(p.y, 0.0)));
	senda += (texture(papel, p * 0.125).g - 0.42) * 0.55;
	float hay = max(smoothstep(0.0, 0.6, p.y), step(p.y, -20.0));
	c = mix(c, mix(vec3(0.965, 0.950, 0.920), claro_, 0.35), smoothstep(0.84, 0.62, senda) * hay);
	linea *= smoothstep(0.7, 1.1, senda);
	linea = max(linea, 0.8 * smoothstep(1.0, 0.45, abs(senda - 0.74) / min(max(fwidth(senda) * 2.4, 0.006), 0.034)) * hay * smoothstep(0.30, 0.42, fino));
	c = mix(c, vec3(0.62, 0.62, 0.80), smoothstep(0.22, 0.02, mundo.y + (mancha - 0.4) * 0.12));
	linea = max(linea, smoothstep(0.022, 0.008, abs(mundo.y - 0.045 - 0.05 * (mancha - 0.4))));
	c = mix(c, TINTA, 0.72 * linea * smoothstep(34.0, 9.0, lejos));
	ALBEDO = alejar(hora(c), lejos);
}
