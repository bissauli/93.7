// El mismo cielo para la cupula y para el reflejo del rio.
#include "res://luna/dibujo.gdshaderinc"
uniform vec3 luna_dir = vec3(0.0, 0.27, -0.96);
uniform vec3 nubes[8]; // azimut, altura, radio (radianes)

vec2 angulos(vec3 d) {
	return vec2(atan(d.x, -d.z), asin(clamp(d.y, -1.0, 1.0)));
}

float acuarela(vec2 q) {
	return textureLod(papel, q, 0.0).g;
}

vec3 cielo(vec3 d, float detalle, float reloj) {
	vec2 a = angulos(d);
	vec2 q = a / TAU; // las repeticiones por vuelta son enteras: no hay costura
	float alto = clamp(d.y, 0.0, 1.0);
	float g1 = acuarela(q * 3.0 + vec2(reloj * 0.0005, 0.0));
	float g2 = acuarela(q * vec2(7.0, 9.0) + 0.31);
	float mancha = g1 * 0.62 + g2 * 0.38;

	// La manana: papel, y unas pocas manchas de agua.
	vec3 alba = mix(vec3(0.925, 0.895, 0.940), BLANCO, smoothstep(0.0, 0.22, alto));
	float x1 = (a.x + 0.42) * 1.5;
	float x2 = (a.x - 1.00) * 1.2;
	float moja = smoothstep(0.30, 0.62, mancha);
	alba = mix(alba, vec3(0.62, 0.83, 0.87), 0.80 * moja * exp(-x1 * x1) * smoothstep(0.03, 0.30, alto));
	alba = mix(alba, vec3(0.99, 0.84, 0.72), 0.60 * moja * exp(-x2 * x2) * smoothstep(0.0, 0.18, alto) * smoothstep(0.75, 0.35, alto));
	alba = mix(alba, vec3(0.80, 0.76, 0.91), 0.55 * smoothstep(0.42, 0.72, acuarela(q * 4.0 + vec2(0.55, 0.12))) * smoothstep(0.10, 0.45, alto));
	// Al explorar: el color de la zona, y la tarde que sube desde el horizonte.
	alba = mix(alba, clima.rgb * (0.90 + 0.22 * mancha), clima.a * (0.45 + 0.50 * smoothstep(0.55, 0.0, alto)));
	alba = mix(alba, mix(vec3(0.99, 0.66, 0.46), vec3(0.80, 0.66, 0.84), smoothstep(0.02, 0.50, alto + (mancha - 0.45) * 0.25)), tarde * 0.88);

	// La noche: aguada de anil.
	vec3 noche = mix(vec3(0.255, 0.265, 0.440), vec3(0.090, 0.095, 0.225), smoothstep(0.0, 0.75, alto));
	noche *= 0.80 + 0.45 * mancha;
	noche = mix(noche, noche * vec3(1.22, 1.08, 1.04) + vec3(0.02, 0.008, 0.012), claro);
	if (detalle > 0.0) {
		vec2 g = a * 34.0;
		vec2 c = floor(g);
		float h = fract(sin(dot(c, vec2(12.98, 78.23))) * 43758.54);
		vec2 s = fract(g) - 0.5 - 0.5 * vec2(fract(h * 91.0) - 0.5, fract(h * 47.0) - 0.5);
		s.x *= cos(a.y);
		float gorda = 0.045 + 0.075 * fract(h * 313.0); // puntos de papel sin pintar, no todos redondos
		float punto = smoothstep(gorda, gorda * 0.6, length(s) * (1.0 + 0.25 * sin(atan(s.y, s.x) * 3.0 + h * 90.0)));
		noche = mix(noche, vec3(0.93, 0.92, 0.88), detalle * step(0.90, h) * punto * (0.70 + 0.20 * sin(reloj * 1.2 + h * 900.0)) * smoothstep(0.03, 0.25, d.y));
	}

	// Luna de mandarina, dibujada: gajos, cascara y una linea que tiembla.
	vec2 m = (a - angulos(luna_dir)) * vec2(cos(a.y), 1.0);
	float giro = atan(m.y, m.x);
	float r = length(m) / 0.088 * (1.0 + 0.012 * sin(giro * 3.0 + 1.0) + 0.008 * sin(giro * 7.0));
	float gajo = abs(fract(giro / TAU * 10.0 + 0.5) - 0.5) * r; // distancia al borde del gajo
	float grano = textureLod(papel, m * 9.0, 0.0).b;
	vec3 pulpa = mix(vec3(1.0, 0.74, 0.34), vec3(0.98, 0.55, 0.17), smoothstep(0.1, 0.9, r + (grano - 0.5) * 0.5));
	pulpa = mix(pulpa, vec3(1.0, 0.90, 0.70), 0.9 * smoothstep(0.050, 0.025, gajo) * smoothstep(0.90, 0.84, r));
	pulpa = mix(pulpa, vec3(1.0, 0.90, 0.70), smoothstep(0.80, 0.83, r) * smoothstep(0.91, 0.88, r));
	pulpa = mix(pulpa, TINTA, 0.55 * smoothstep(0.022, 0.008, abs(gajo - 0.050)) * smoothstep(0.80, 0.74, r) * smoothstep(0.16, 0.26, r) * smoothstep(0.30, 0.50, grano));
	float halo = 0.55 * exp(-max(r - 1.0, 0.0) * 0.80) + 0.22 * exp(-r * 0.22);
	noche = mix(noche, vec3(0.93, 0.52, 0.30), halo * (0.75 + 0.5 * (mancha - 0.4)) * (0.30 + 0.55 * claro));
	noche = mix(noche, pulpa, smoothstep(1.02, 0.99, r));
	noche = mix(noche, TINTA * 0.8, smoothstep(0.050, 0.020, abs(r - 1.0)) * smoothstep(0.18, 0.40, grano));

	// Nubes que se corren soplando: aguada plana, borde de tinta y un rulo en cada una.
	float masa = 0.0;
	float rulo = 0.0;
	vec2 orilla = a + (vec2(g2, acuarela(q * vec2(11.0, 13.0) + 0.6)) - 0.42) * 0.09; // bordes de nube y no de huevo
	for (int i = 0; i < 8; i++) {
		vec2 u = (orilla - nubes[i].xy) / max(nubes[i].z, 0.01);
		vec2 e = u / vec2(1.5, 0.85);
		masa += exp(-dot(e, e));
		u = (a - nubes[i].xy) / max(nubes[i].z, 0.01);
		float l = length(u) * 1.5 + 0.02;
		float vuelta = abs(fract(log(l) * 1.05 + atan(u.y, u.x) / TAU * (mod(float(i), 2.0) * 2.0 - 1.0)) - 0.5);
		rulo = max(rulo, smoothstep(0.050, 0.020, vuelta) * smoothstep(0.86, 0.70, l) * smoothstep(0.05, 0.12, l));
	}
	float n = acuarela(q * vec2(5.0, 7.0) + vec2(reloj * 0.002, 0.0)) * 0.6 + acuarela(q * vec2(14.0, 18.0) - vec2(reloj * 0.004, 0.0)) * 0.4;
	float densa = masa * (0.55 + 0.9 * n) - 0.55 * (1.0 - n) * exp(-masa * 0.55);
	vec3 nube = mix(vec3(0.30, 0.31, 0.50), vec3(0.47, 0.45, 0.65), smoothstep(0.3, 1.3, densa + (mancha - 0.5)));
	nube = mix(nube, vec3(0.86, 0.50, 0.36), 0.62 * exp(-r * 0.62) * (0.45 + 0.55 * claro));
	nube *= 1.0 - 0.22 * smoothstep(0.95, 0.50, densa);
	nube = mix(nube, TINTA, 0.75 * rulo * smoothstep(0.55, 0.75, densa));
	nube = mix(nube, TINTA, 0.85 * smoothstep(0.425, 0.385, densa));
	noche = mix(noche, nube, 0.985 * smoothstep(0.32, 0.40, densa));
	return mix(mix(noche, alba, dia), BLANCO, bruma);
}
