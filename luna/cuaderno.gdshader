shader_type canvas_item;
// El cuaderno abierto: dos hojas, el lomo, y aguadas distintas en cada par de paginas.
uniform sampler2D papel : repeat_enable, filter_linear_mipmap;
uniform vec2 tam = vec2(1280.0, 720.0);
uniform float par = 0.0;
float mancha(vec2 p, vec2 c, float r, float m, float n) {
	return smoothstep(r, r * 0.35, length(p - c) + m * 0.55 + n * 0.25);
}
void fragment() {
	vec2 p = UV * tam / 720.0;
	float ancho = tam.x / 720.0;
	float x = p.x - ancho * 0.5; // 0 en el lomo
	float m = texture(papel, p * 0.33 + par * 0.37).g - 0.42;
	float n = texture(papel, p * 1.2 + 0.2 + par * 0.21).g - 0.42;
	float g = texture(papel, FRAGCOORD.xy / 512.0).b;
	vec3 mesa = mix(vec3(0.16, 0.13, 0.24), vec3(0.30, 0.25, 0.42), smoothstep(-0.2, 0.25, texture(papel, vec2(p.x * 0.3, p.y * 2.5)).g - 0.42));
	vec3 c = mix(vec3(0.930, 0.905, 0.835), vec3(0.978, 0.965, 0.925), smoothstep(-0.18, 0.18, m));
	vec3 lila = vec3(0.77, 0.69, 0.89);
	vec3 rosa = vec3(0.96, 0.68, 0.74);
	vec3 agua = vec3(0.55, 0.82, 0.86);
	vec3 naranja = vec3(0.98, 0.74, 0.52);
	c = mix(c, par < 0.5 ? rosa : lila, 0.62 * mancha(p, vec2(0.02, 0.36), 0.42, m, n));
	c = mix(c, par < 0.5 ? agua : naranja, 0.62 * mancha(p, vec2(ancho - 0.02, 0.30), 0.46, m, n));
	c = mix(c, par < 0.5 ? naranja : agua, 0.45 * mancha(p, vec2(ancho * 0.60, 0.72), 0.32, m, n));
	c = mix(c, lila, 0.50 * mancha(p, vec2(ancho * 0.30, 0.98), 0.30, n, m));
	// el lomo
	c *= 1.0 - 0.42 * exp(-abs(x) * 26.0) - 0.35 * exp(-abs(x) * 170.0);
	c += 0.035 * smoothstep(0.16, 0.05, abs(x)) * smoothstep(0.02, 0.05, abs(x));
	c *= 0.90 + 0.17 * g;
	// el borde de arriba, combado, y otra hoja que asoma detras
	float arriba = 0.066 - 0.016 * sin(clamp(abs(x) / (ancho * 0.5), 0.0, 1.0) * 3.14159) + n * 0.004;
	float detras = smoothstep(0.0, 0.002, p.y - arriba + 0.012 + 0.004 * sin(x * 9.0));
	mesa = mix(mesa, vec3(0.80, 0.77, 0.74), detras);
	mesa *= mix(1.0, 0.65, smoothstep(0.020, 0.0, arriba - p.y));
	COLOR = vec4(mix(mesa, c, smoothstep(0.0, 0.002, p.y - arriba)), COLOR.a);
}
