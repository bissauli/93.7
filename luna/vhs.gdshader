shader_type canvas_item;
render_mode unshaded;
// La cinta que vuelve: renglones corridos, barras de ruido, el color que se despega y las orillas del papel que asoman.
// Con a = 0 deja la pantalla como estaba.
uniform sampler2D pantalla : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D papel : repeat_enable, filter_linear_mipmap;
uniform float a = 0.0;
uniform float ritmo = 0.0; // que tan rapido vuelve
uniform float golpe = 0.0; // el tiron al apretar y al soltar
uniform float reloj = 0.0;
uniform float relacion = 1.7778;
const float RENGLONES = 270.0;
const vec3 LUMA = vec3(0.299, 0.587, 0.114);

float azar(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}
vec3 ver(vec2 p) { return textureLod(pantalla, p, 0.0).rgb; }

void fragment() {
	vec2 uv = SCREEN_UV;
	float fila = floor(uv.y * RENGLONES);
	float cuadro = floor(reloj * 24.0);
	// Tres barras de ruido que suben, mas rapido cuanto mas rapido vuelve.
	float barra = 0.0;
	for (int i = 0; i < 3; i++) {
		float f = float(i);
		float y = fract(0.37 * f - reloj * (0.10 + 0.05 * f) * (0.6 + 0.35 * ritmo));
		barra += smoothstep(0.045 + 0.02 * f, 0.0, abs(fract(uv.y - y + 0.5) - 0.5));
	}
	barra = min(barra * smoothstep(0.0, 1.2, ritmo) + golpe * 0.55 * smoothstep(0.5, 0.9, azar(vec2(floor(fila / 9.0), cuadro))), 1.0);
	float pie = smoothstep(0.965, 1.0, uv.y); // el cabezal, abajo de todo
	float corre = (azar(vec2(fila, cuadro)) - 0.5) * 0.0016 + sin(uv.y * 7.0 + reloj * 4.0) * 0.0011;
	corre += barra * (0.006 + 0.020 * (azar(vec2(floor(fila / 2.0), cuadro + 3.0)) - 0.25));
	corre += pie * (0.030 + 0.020 * azar(vec2(fila, cuadro + 9.0))) + golpe * 0.018 * sin(uv.y * 21.0 + reloj * 31.0);
	uv.x += corre * a;

	// El color va atras del dibujo, y corrido.
	float d = (0.0013 + 0.0030 * barra + 0.0040 * golpe) * a;
	vec3 medio = ver(uv);
	vec3 c = vec3(ver(uv + vec2(d, 0.0)).r, medio.g, ver(uv - vec2(d, 0.0)).b);
	vec3 m = (ver(uv - vec2(0.0045 * a, 0.0)) + ver(uv - vec2(0.0090 * a, 0.0))) * 0.5;
	vec3 tinte = mix(c - dot(c, LUMA), m - dot(m, LUMA), 0.6 * a);

	// La imagen repetida, que se va hacia las orillas.
	vec2 q = uv - 0.5;
	float grano = textureLod(papel, uv * vec2(relacion, 1.0) * 0.55 + floor(reloj * 5.0) * 0.37, 1.0).g;
	float orilla = smoothstep(0.34, 0.78, length(q * vec2(1.06, 1.0)) + (grano - 0.45) * 0.26);
	float empuja = 0.020 + 0.006 * ritmo;
	vec3 eco = (ver(0.5 + q * (1.0 - empuja * a)) + ver(0.5 + q * (1.0 - empuja * 2.0 * a))) * 0.5;
	c = dot(c, LUMA) + tinte;
	c = mix(c, eco, (0.12 + 0.40 * orilla) * a);
	c = mix(c, vec3(dot(c, LUMA)) * vec3(1.03, 0.985, 1.05), 0.10 * a); // un poco lavado, hacia el lila

	// El papel sin pintar entra por los bordes; de noche apenas aclara.
	float claridad = clamp(dot(eco, LUMA) * 1.25, 0.0, 1.0);
	c = mix(c, mix(c * 1.25 + vec3(0.06, 0.05, 0.09), vec3(0.965, 0.950, 0.945), claridad), orilla * 0.66 * a);

	// Rayitas blancas en las barras, renglones y grano.
	float tramo = floor(uv.x * (26.0 + 40.0 * azar(vec2(fila, cuadro + 1.0))) + 90.0 * azar(vec2(cuadro, fila)));
	float raya = step(0.80, azar(vec2(tramo, fila + cuadro * 7.0))) * max(barra, pie * 0.9);
	raya += step(0.9992, azar(vec2(floor(uv.x * 60.0), fila + cuadro * 3.0))) * 0.8;
	vec3 tiza = mix(vec3(0.97, 0.96, 0.98), vec3(0.36, 0.30, 0.52), smoothstep(0.55, 0.80, dot(c, LUMA))); // sobre papel claro, lapiz lila
	c = mix(c, tiza, raya * 0.42 * a);
	c *= 1.0 - 0.045 * a * (0.5 + 0.5 * cos(uv.y * RENGLONES * TAU));
	c += (azar(floor(uv * vec2(relacion, 1.0) * 420.0) + cuadro * 1.7) - 0.5) * 0.045 * a;
	COLOR = vec4(mix(ver(SCREEN_UV), c, step(0.0001, a)), 1.0);
}
