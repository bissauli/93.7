// Las hojas del album, iguales en el cuaderno abierto y en el libro que se abre. Hace falta "papel".
float mancha(vec2 p, vec2 c, float r, float m, float n) {
	return smoothstep(r, r * 0.35, length(p - c) + m * 0.55 + n * 0.25);
}
// p: 1 = el alto de la pantalla; x: 0 en el lomo.
vec3 pintar_hojas(vec2 p, float an, float pr, float x) {
	float m = texture(papel, p * 0.33 + pr * 0.37).g - 0.42;
	float n = texture(papel, p * 1.2 + 0.2 + pr * 0.21).g - 0.42;
	vec3 c = mix(vec3(0.930, 0.905, 0.835), vec3(0.978, 0.965, 0.925), smoothstep(-0.18, 0.18, m));
	vec3 lila = vec3(0.77, 0.69, 0.89);
	vec3 rosa = vec3(0.96, 0.68, 0.74);
	vec3 agua = vec3(0.55, 0.82, 0.86);
	vec3 naranja = vec3(0.98, 0.74, 0.52);
	c = mix(c, pr < 0.5 ? rosa : lila, 0.62 * mancha(p, vec2(0.02, 0.36), 0.42, m, n));
	c = mix(c, pr < 0.5 ? agua : naranja, 0.62 * mancha(p, vec2(an - 0.02, 0.30), 0.46, m, n));
	c = mix(c, pr < 0.5 ? naranja : agua, 0.45 * mancha(p, vec2(an * 0.60, 0.72), 0.32, m, n));
	c = mix(c, lila, 0.50 * mancha(p, vec2(an * 0.30, 0.98), 0.30, n, m));
	// el lomo
	c *= 1.0 - 0.42 * exp(-abs(x) * 26.0) - 0.35 * exp(-abs(x) * 170.0);
	c += 0.035 * smoothstep(0.16, 0.05, abs(x)) * smoothstep(0.02, 0.05, abs(x));
	// el hilo de la costura
	float t = fract(p.y * 7.0 + 0.2);
	float hilo = smoothstep(0.0032, 0.0018, abs(x + 0.0012 * sin(p.y * 90.0))) * smoothstep(0.06, 0.09, t) * smoothstep(0.80, 0.77, t);
	c = mix(c, vec3(0.80, 0.70, 0.52) * (0.80 + 0.25 * sin((p.y + x * 1.5) * 700.0)), 0.9 * hilo);
	return c;
}
