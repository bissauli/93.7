shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Una hoja que se arruga de verdad: facetas rectas que se cruzan y la hoja envolviendose sobre si misma. arrugado.gd la mueve.
uniform sampler2D papel : repeat_enable, filter_linear_mipmap;
uniform sampler2D antes : filter_linear, repeat_disable; // la pantalla que se arruga
uniform sampler2D escrita : filter_linear_mipmap, repeat_disable; // lo que hay cuando se abre
uniform float bollo = 0.0; // 0 = abierta, 1 = hecha un bollo
uniform float marca = 0.0; // lo que queda marcado de cada doblez
uniform float cual = 0.0; // 0 = antes, 1 = escrita
varying vec3 v;
varying float doblada;

float azar(float n) { return fract(sin(n * 127.1 + 3.7) * 43758.5453); }

void vertex() {
	vec2 q = VERTEX.xy;
	// Las facetas: pliegues rectos que se cruzan, cada uno torcido por los de antes.
	float h = 0.0;
	float f = 0.55;
	float peso = 1.0;
	for (int i = 0; i < 9; i++) {
		float k = float(i);
		float a = 2.39996 * k + 6.283185 * azar(k + 2.0) * 0.35;
		float x = dot(q, vec2(cos(a), sin(a))) * f + azar(k) + h * 0.22;
		h += (abs(fract(x) - 0.5) * 4.0 - 1.0) * peso;
		f *= 1.27;
		peso *= 0.80;
	}
	float arruga = smoothstep(0.0, 0.30, bollo);
	float hecho = smoothstep(0.10, 1.0, bollo);
	// Abierta y arrugada; o envuelta en si misma, que es el bollo.
	float r = length(q);
	vec2 u = q / max(r, 0.0001);
	float junta = 1.0 - 0.10 * arruga;
	vec3 plana = vec3(q * junta, h * (0.075 * arruga * (1.0 - 0.3 * hecho) + marca));
	float radio = 1.0 / max(1.55 * hecho, 0.0001); // cada vez mas cerrada
	float ang = r * 1.55 * hecho;
	float hondo = 1.0 + 0.62 * hecho;
	vec3 curva = hecho < 0.004 ? plana : vec3(u * sin(ang) * radio, (cos(ang) - 1.0) * radio) / hondo;
	vec3 fuera = normalize(vec3(u * sin(ang), cos(ang)));
	curva += fuera * h * (0.075 * arruga + marca) * (1.0 + 0.15 * hecho) + vec3(0.0, 0.0, radio * hecho * hecho / hondo * step(0.004, hecho));
	vec3 p = mix(plana, curva, smoothstep(0.004, 0.10, hecho));
	doblada = clamp(bollo * 7.0 + marca * 60.0, 0.0, 1.0);
	vec4 w = MODELVIEW_MATRIX * vec4(p, 1.0);
	v = w.xyz;
	POSITION = PROJECTION_MATRIX * w;
}

void fragment() {
	vec3 n = normalize(cross(dFdx(v), dFdy(v)));
	if (n.z < 0.0) { n = -n; }
	vec3 c = mix(texture(antes, UV).rgb, texture(escrita, UV).rgb, cual);
	float g = texture(papel, UV * vec2(1.6, 0.9)).g;
	if (!FRONT_FACING) { c = vec3(0.955, 0.945, 0.925); }
	float luz = dot(n, normalize(vec3(-0.45, 0.62, 0.64)));
	float s = smoothstep(0.70, 0.18, luz + (g - 0.45) * 0.35);
	vec3 agua = c * mix(vec3(1.0), vec3(0.64, 0.60, 0.80), s) * (1.0 - 0.10 * 4.0 * s * (1.0 - s));
	agua = mix(agua, vec3(0.99, 0.985, 0.965) * max(c.r, 0.6), 0.35 * smoothstep(0.88, 0.99, luz));
	vec2 b = min(UV, 1.0 - UV) * vec2(1.7778, 1.0);
	float orilla = smoothstep(0.0045, 0.0015, min(b.x, b.y));
	agua = mix(agua, vec3(0.125, 0.105, 0.20), orilla * 0.8);
	ALBEDO = mix(c, agua, doblada);
}
