shader_type canvas_item;
// La hoja de la pausa: papel viejo, doblado, con te derramado y una tira pintada.
uniform sampler2D papel : repeat_enable, filter_linear_mipmap;
uniform float relacion = 1.7778;
void fragment() {
	vec2 p = UV * vec2(relacion, 1.0);
	float m = texture(papel, p * 0.35).g - 0.42;
	float n = texture(papel, p * 1.3 + 0.2).g - 0.42;
	float g = texture(papel, FRAGCOORD.xy / 512.0).b;
	vec3 c = mix(vec3(0.925, 0.900, 0.825), vec3(0.975, 0.962, 0.920), smoothstep(-0.20, 0.18, m));
	// dobleces
	float dx = p.x - relacion * 0.485 - n * 0.006;
	float dy = p.y - 0.47 - m * 0.012;
	c *= 1.0 - 0.055 * exp(-abs(dx) * 130.0) - 0.030 * exp(-abs(dy) * 150.0);
	c += 0.030 * smoothstep(0.05, 0.0, dx) * step(0.0, dx);
	// aguada lila detras de la pluma
	float l = length((p - vec2(relacion - 0.30, 0.52)) * vec2(1.25, 0.85)) + m * 0.75 + n * 0.30;
	float la = smoothstep(0.42, 0.12, l);
	c = mix(c, vec3(0.78, 0.71, 0.88), la * 0.42 + 0.20 * la * smoothstep(0.35, 0.05, la));
	// te
	float d = length((p - vec2(0.50, 1.04)) * vec2(0.80, 1.55)) + m * 0.45 + n * 0.22;
	float a = smoothstep(0.345, 0.325, d);
	c = mix(c, vec3(0.74, 0.60, 0.46), a * (0.30 + 0.45 * smoothstep(0.23, 0.335, d)));
	// tira pintada a la izquierda, con el borde rasgado
	float o = 0.070 + m * 0.10 + n * 0.05 - p.x;
	float trazo = smoothstep(-0.03, 0.05, texture(papel, vec2(p.x * 1.6 + p.y * 0.5, p.y * 0.35)).g - 0.42);
	c *= 1.0 - 0.16 * smoothstep(-0.022, -0.004, o);
	c = mix(c, vec3(0.985, 0.980, 0.965), smoothstep(-0.006, -0.003, o));
	c = mix(c, mix(vec3(0.50, 0.38, 0.62), vec3(0.95, 0.60, 0.30), trazo), smoothstep(0.007, 0.011, o + n * 0.02));
	c *= 0.900 + 0.17 * g;
	vec2 q = min(p, vec2(relacion, 1.0) - p);
	c *= 1.0 - 0.13 * smoothstep(0.10, 0.0, min(q.x, q.y) + n * 0.08);
	COLOR = vec4(c, COLOR.a);
}
