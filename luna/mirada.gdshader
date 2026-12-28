shader_type canvas_item;
render_mode unshaded;
// Otras maneras de mirar el mismo mundo: una pasada sobre la pantalla entera. mirada.gd elige cual.
uniform sampler2D pantalla : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D papel : repeat_enable, filter_linear_mipmap;
uniform int modo = 1; // 1 acuarela mojada, 2 lapiz y aguada, 3 tapa de disco, 4 sueno

const vec3 HOJA = vec3(0.975, 0.955, 0.915);
const vec3 TINTA = vec3(0.125, 0.105, 0.20);

float luz(vec3 c) { return dot(c, vec3(0.30, 0.59, 0.11)); }
vec3 ve(vec2 uv) { return textureLod(pantalla, clamp(uv, 0.001, 0.999), 0.0).rgb; }

// Kuwahara: de cuatro cuadrantes, el mas parejo. Aplana cada mancha sin perder el borde.
vec3 pincel(vec2 uv, vec2 px, float paso) {
	vec3 mejor = vec3(0.0);
	float menos = 1e9;
	for (int k = 0; k < 4; k++) {
		vec2 s = vec2(k % 2 == 0 ? -1.0 : 1.0, k < 2 ? -1.0 : 1.0);
		vec3 m = vec3(0.0);
		vec3 q = vec3(0.0);
		for (int i = 0; i < 4; i++) {
			for (int j = 0; j < 4; j++) {
				vec3 c = ve(uv + s * vec2(float(i), float(j)) * px * paso);
				m += c;
				q += c * c;
			}
		}
		m /= 16.0;
		vec3 v = abs(q / 16.0 - m * m);
		float t = v.r + v.g + v.b;
		if (t < menos) { menos = t; mejor = m; }
	}
	return mejor;
}

float borde(vec2 uv, vec2 px) {
	float a = luz(ve(uv + px * vec2(-1.0, -1.0)));
	float b = luz(ve(uv + px * vec2(1.0, -1.0)));
	float c = luz(ve(uv + px * vec2(-1.0, 1.0)));
	float d = luz(ve(uv + px * vec2(1.0, 1.0)));
	return length(vec2(a - d, b - c));
}

vec3 difusa(vec2 uv, vec2 px, float r) {
	vec3 s = vec3(0.0);
	for (int i = 0; i < 20; i++) {
		float a = float(i) * 2.39996;
		s += ve(uv + vec2(cos(a), sin(a)) * sqrt((float(i) + 0.5) / 20.0) * r * px);
	}
	return s / 20.0;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = SCREEN_PIXEL_SIZE;
	vec2 p = uv / px / (1.0 / px.y) * vec2(1.0, 1.0); // en altos de pantalla
	float gordo = 1.0 / px.y / 720.0; // para que el trazo sea igual en cualquier pantalla
	float g1 = texture(papel, p * 0.9).g;
	float g2 = texture(papel, p * 2.3 + 0.31).g;
	float grano = texture(papel, p * 3.2).b;
	vec3 c = ve(uv);
	if (modo == 1) {
		vec2 corre = (vec2(g2, texture(papel, p * 2.3 + 0.77).g) - 0.45) * 9.0 * gordo * px;
		c = pincel(uv + corre, px, 1.35 * gordo);
		vec3 lejos = difusa(uv + corre, px, 9.0 * gordo);
		float seca = clamp((luz(lejos) - luz(c)) * 3.2, 0.0, 1.0); // el pigmento se junta en el borde de cada mancha
		c = mix(c, c * c * 0.9, seca * 0.65);
		c = mix(c, lejos, 0.30 * smoothstep(0.50, 0.66, g1)); // mojado sobre mojado
		float l = luz(c);
		c = mix(vec3(l), c, 1.28);
		c *= min(0.94 + 0.20 * g1, 1.02);
		c = mix(c, HOJA, 0.30 * smoothstep(0.34, 0.20, grano) * smoothstep(0.9, 0.5, l)); // el papel que no se mojo
		c = mix(c, mix(c, HOJA, 0.22), smoothstep(0.42, 0.24, g1));
	} else if (modo == 2) {
		vec2 tiembla = (vec2(g2, g1) - 0.45) * 3.0 * gordo * px;
		vec3 a = difusa(uv + (vec2(g1, g2) - 0.45) * 14.0 * gordo * px, px, 6.0 * gordo);
		float l = luz(c);
		c = mix(HOJA, mix(vec3(luz(a)), a, 1.25) * 1.06, 0.50 + 0.30 * smoothstep(0.35, 0.60, g1)); // aguada liviana, corrida de la linea
		float linea = smoothstep(0.035, 0.17, borde(uv + tiembla, px * 1.1 * gordo));
		vec2 r = vec2(p.x + p.y, p.y - p.x);
		float r1 = texture(papel, r * vec2(0.7, 7.0)).r;
		float r2 = texture(papel, r.yx * vec2(0.7, 7.0) + 0.4).r;
		float raya = smoothstep(0.62, 0.30, l) * smoothstep(0.47, 0.60, r1) * 0.55 + smoothstep(0.38, 0.12, l) * smoothstep(0.47, 0.60, r2) * 0.50;
		float lapiz = clamp(linea * 0.95 + raya, 0.0, 1.0) * smoothstep(0.16, 0.42, grano);
		c = mix(c, vec3(0.20, 0.18, 0.27), lapiz * 0.85);
	} else if (modo == 3) {
		vec3 a = pincel(uv, px, 1.1 * gordo);
		float l = clamp((luz(a) - 0.12) * 1.18 + (g1 - 0.45) * 0.10, 0.0, 1.0);
		vec3 tono = a / max(luz(a), 0.02);
		float calor = clamp((tono.r - tono.b) * 1.5 + 0.42, 0.0, 1.0);
		vec3 oscuro = vec3(0.13, 0.15, 0.30);
		vec3 medio = mix(vec3(0.20, 0.47, 0.53), vec3(0.86, 0.36, 0.27), smoothstep(0.35, 0.60, calor));
		vec3 claro_ = mix(vec3(0.58, 0.76, 0.70), vec3(0.96, 0.72, 0.36), smoothstep(0.30, 0.55, calor));
		vec3 hoja_ = vec3(0.965, 0.91, 0.79);
		mat2 gira = mat2(vec2(0.819, 0.574), vec2(-0.574, 0.819));
		vec2 tr = fract(gira * p * 118.0) - 0.5;
		float punto = 0.5 - length(tr); // trama de imprenta entre una tinta y la que sigue
		float e = punto * 0.17;
		c = oscuro;
		c = mix(c, medio, smoothstep(-0.02, 0.02, l - 0.27 + e));
		c = mix(c, claro_, smoothstep(-0.02, 0.02, l - 0.56 + e));
		c = mix(c, hoja_, smoothstep(-0.02, 0.02, l - 0.82 + e));
		float linea = smoothstep(0.10, 0.24, borde(uv + vec2(1.6, -1.1) * gordo * px, px * 1.2 * gordo)); // la tinta negra, un pelo corrida
		c = mix(c, oscuro, linea * 0.85);
		c = mix(c, hoja_, 0.30 * smoothstep(0.34, 0.20, grano));
	} else if (modo == 4) {
		vec3 a = difusa(uv, px, 7.0 * gordo);
		vec3 b = difusa(uv, px, 30.0 * gordo);
		vec3 brilla = max(b - 0.52, 0.0) * 1.25;
		c = mix(c, a, 0.38);
		c = 1.0 - (1.0 - c) * (1.0 - brilla * vec3(0.62, 0.46, 0.50)); // la luz se derrama
		float l = luz(c);
		c = mix(c, c * mix(vec3(0.80, 0.74, 1.12), vec3(1.05, 0.985, 0.93), smoothstep(0.15, 0.80, l)), 0.85); // sombra violeta, luz durazno
		c = mix(vec3(luz(c)), c, 1.12);
		vec2 v = uv - vec2(0.12, 0.10);
		float fuga = smoothstep(0.75, 0.0, length(v * vec2(1.1, 1.5)) + (g1 - 0.45) * 0.4);
		c = 1.0 - (1.0 - c) * (1.0 - fuga * vec3(0.42, 0.20, 0.13));
		c *= 0.97 + 0.07 * g1;
		c = mix(c, vec3(0.30, 0.22, 0.44), 0.30 * smoothstep(0.55, 1.05, length((uv - 0.5) * vec2(1.35, 1.25))));
	}
	COLOR = vec4(c, 1.0);
}
