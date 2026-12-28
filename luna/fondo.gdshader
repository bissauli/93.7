shader_type canvas_item;
render_mode unshaded;
// El agua, la orilla y el cielo de donde sale quien llega, en acuarela sobre papel. arena() es la misma cuenta que en origen.gd.
uniform sampler2D papel : repeat_enable, filter_linear_mipmap;
uniform vec2 cam; // que lugar esta en el medio
uniform vec2 tam = vec2(1280.0, 720.0);
uniform float zoom = 1.0;
uniform float orilla = 1.0; // 0 = solo agua
uniform float hondo = 0.5; // sin orilla, cuanta agua hay arriba
uniform float techo = -10000.0; // sin orilla: a que altura de la pantalla esta la superficie
uniform vec4 mancha; // x, y, radio, cuanto: el color que se abre donde alguien cambia
uniform vec3 tono : source_color = vec3(0.98, 0.70, 0.52);
uniform float tarde = 0.0;
uniform float caleido = 0.0; // el agua se dobla en gajos, como mirar por un caleidoscopio de papel mojado
uniform vec2 centro = vec2(640.0, 360.0);
uniform float giro = 0.0;
uniform float gajos = 6.0;
uniform float junta = 0.0; // de una cantidad de gajos a la otra
const vec3 TINTA = vec3(0.125, 0.105, 0.20);
const vec3 HOJA = vec3(0.962, 0.955, 0.94);

float arena(float x) {
	float y = 420.0 * (1.0 - smoothstep(-1500.0, -20.0, x)) - 46.0 * smoothstep(-160.0, 190.0, x) + 260.0 * smoothstep(420.0, 900.0, x);
	return y + (13.0 * sin(x * 0.011) + 5.0 * sin(x * 0.027)) * smoothstep(-120.0, -420.0, x);
}
float hoja(vec2 p, float lod) { return textureLod(papel, p, lod).g; }

// Caramelo, mermelada, celofan: los colores de los gajos.
vec3 dulce(float k) {
	k = fract(k) * 6.0;
	vec3 a[7] = { vec3(0.99, 0.62, 0.36), vec3(0.99, 0.82, 0.47), vec3(0.60, 0.84, 0.74), vec3(0.45, 0.70, 0.90), vec3(0.70, 0.56, 0.90), vec3(0.97, 0.58, 0.70), vec3(0.99, 0.62, 0.36) };
	int i = int(floor(k));
	return mix(a[i], a[i + 1], smoothstep(0.35, 0.65, fract(k)));
}

vec3 mandala(vec2 q, float n, float t) {
	float r = length(q);
	float paso = 3.141593 / n;
	float a = abs(mod(atan(q.y, q.x) + giro, paso * 2.0) - paso);
	vec2 f = r * vec2(cos(a), sin(a));
	vec2 w = f + 0.055 * vec2(hoja(f * 0.7 + t * 0.010, 2.0) - 0.45, hoja(f.yx * 0.7 - t * 0.008, 2.0) - 0.45) * 4.0;
	// Petalos: anillos que se abren hacia afuera, festoneados por los gajos.
	float petalo = 0.5 + 0.5 * cos(a * n);
	float u = log(length(w) + 0.06) * 2.9 - t * 0.085 + 0.30 * petalo;
	float anillo = floor(u);
	float d = fract(u);
	float agua = hoja(w * 0.9 + anillo * 0.37, 1.0);
	vec3 c = dulce(anillo * 0.29 + 0.16 * petalo + 0.45 * (agua - 0.45) + t * 0.006);
	c = mix(c, HOJA, 0.42 * smoothstep(0.50, 0.30, agua) + 0.04);
	c *= 0.90 + 0.20 * hoja(w * 2.6, 0.0);
	// Ojos y gotas adentro de cada petalo.
	vec2 p = vec2((a - paso * (mod(anillo, 2.0) < 0.5 ? 0.0 : 1.0)) * n * 0.55, d - 0.52);
	float gota = length(p * vec2(1.0, 1.5)) + 0.10 * (agua - 0.45);
	c = mix(c, dulce(anillo * 0.29 + 0.52), 0.85 * smoothstep(0.34, 0.31, gota));
	c = mix(c, HOJA, 0.90 * smoothstep(0.22, 0.19, gota));
	c = mix(c, dulce(anillo * 0.29 + 0.27) * 0.72, smoothstep(0.11, 0.09, gota));
	// Pigmento juntado en los bordes y una linea de pluma que falta de a ratos.
	float ancho = fwidth(u) * 1.0 + 0.001;
	float borde = min(d, 1.0 - d);
	c *= 1.0 - 0.26 * smoothstep(0.13, 0.0, borde);
	float pluma = smoothstep(0.30, 0.46, hoja(w * 1.7 + 0.2, 1.0)) * smoothstep(0.03, 0.10, r);
	if (ancho < 0.4) { c = mix(c, TINTA, 0.72 * pluma * smoothstep(ancho * 1.8, ancho * 0.5, borde)); }
	c = mix(c, TINTA, 0.50 * pluma * smoothstep(0.022, 0.010, abs(gota - 0.325)));
	return c;
}

void fragment() {
	vec2 p = cam + (UV - 0.5) * tam / zoom;
	float t = TIME;
	float agua1 = hoja(p / 1500.0 + vec2(t * 0.003, 0.0), 1.0) * 0.6 + hoja(p / 700.0 - vec2(t * 0.005, 0.0), 2.0) * 0.4;
	float agua2 = hoja(p / 1100.0 + 0.37 + vec2(0.0, t * 0.004), 2.5);
	float baja = orilla > 0.5 ? clamp(p.y / 520.0, 0.0, 1.0) : clamp(hondo + (UV.y - 0.5) * 0.45, 0.0, 1.0);
	vec3 c = mix(vec3(0.80, 0.79, 0.94), vec3(0.50, 0.52, 0.80), smoothstep(0.0, 0.45, baja));
	c = mix(c, vec3(0.27, 0.23, 0.47), smoothstep(0.35, 1.0, baja));
	c = mix(c, vec3(0.62, 0.80, 0.88), 0.42 * smoothstep(0.52, 0.66, agua2) * (1.0 - baja * 0.7)); // un celeste que se metio
	c = mix(c, vec3(0.93, 0.72, 0.80), 0.24 * smoothstep(0.56, 0.68, agua1) * (1.0 - baja * 0.6));
	c *= 0.90 + 0.22 * agua1;
	c *= 1.0 - 0.10 * smoothstep(0.505, 0.520, agua1) * smoothstep(0.540, 0.525, agua1); // la orilla seca de una aguada
	// La luz baja en franjas.
	float x = p.x + p.y * 0.42;
	float luz = smoothstep(0.50, 0.72, hoja(vec2(x / 900.0 + t * 0.006, 0.31), 1.0)) * (1.0 - smoothstep(0.0, 0.95, baja));
	c = mix(c, HOJA, 0.30 * luz);
	// Aguadas grandes que se secaron con borde, una atras de otra.
	vec2 e = p / 1150.0 + 0.10 * vec2(hoja(p / 2100.0 + t * 0.002, 2.0), hoja(p.yx / 1900.0 - t * 0.002, 2.0));
	for (float i = 0.0; i < 3.0; i += 1.0) {
		float m = hoja(e * (1.0 + 0.55 * i) + vec2(0.31 * i, 0.17 * i - t * 0.0035), 2.5 - 0.5 * i);
		float hay = smoothstep(0.500, 0.515, m);
		vec3 tono_ = i < 0.5 ? vec3(0.38, 0.66, 0.80) : (i < 1.5 ? vec3(0.62, 0.46, 0.80) : vec3(0.93, 0.62, 0.70));
		c = mix(c, mix(c, tono_, 0.60) * (0.94 + 0.10 * m), hay * (0.50 - 0.22 * baja) * (0.45 + 0.55 * smoothstep(0.60, 0.50, m)));
		c *= 1.0 - 0.17 * smoothstep(0.494, 0.504, m) * smoothstep(0.522, 0.506, m);
	}
	// La luz de arriba, en red: donde dos aguas se cruzan.
	float r1 = abs(hoja(p / 520.0 + vec2(t * 0.011, t * 0.006), 1.0) - 0.46);
	float r2 = abs(hoja(p / 610.0 + 0.43 - vec2(t * 0.009, -t * 0.007), 1.0) - 0.46);
	float red = smoothstep(0.050, 0.006, r1 + r2 * 0.55);
	c = mix(c, vec3(0.93, 0.97, 0.93), 0.42 * red * (1.0 - smoothstep(0.15, 0.95, baja)));
	// Rayitas de pluma que se lleva la corriente, como las del rio.
	float fila = floor((p.y + 14.0 * sin(p.x * 0.006)) / 46.0);
	float corre_ = p.x + t * (14.0 + 9.0 * fract(fila * 0.37)) + fila * 311.0;
	float tramo = hoja(vec2(corre_ / 1500.0, fila * 0.173), 0.0);
	float ry = abs(fract((p.y + 14.0 * sin(p.x * 0.006)) / 46.0) - 0.5 + 0.10 * sin(corre_ * 0.013));
	c = mix(c, TINTA, 0.26 * smoothstep(0.52, 0.60, tramo) * smoothstep(0.042, 0.016, ry));
	if (techo > -900.0) { // cerca de la superficie: la luz que entra y la linea del agua, vista desde abajo
		float y = UV.y * tam.y - techo - 5.0 * sin(p.x * 0.013 + t * 1.1) - 2.5 * sin(p.x * 0.031 - t * 1.6);
		float haz = smoothstep(0.44, 0.60, hoja(vec2((p.x + y * 0.35) / 1100.0 + t * 0.004, 0.31), 1.5));
		c = mix(c, vec3(0.93, 0.96, 0.90), (0.30 + 0.35 * haz) * exp(-max(y, 0.0) / 330.0));
		vec3 cielo = mix(vec3(0.985, 0.90, 0.82), vec3(0.86, 0.86, 0.95), smoothstep(0.42, 0.60, agua2));
		c = mix(cielo, c, smoothstep(-1.0, 1.0, y));
		c = mix(c, HOJA, 0.75 * smoothstep(8.0, 2.0, abs(y - 5.0)));
		c = mix(c, TINTA, 0.75 * smoothstep(1.8, 0.6, abs(y)) * smoothstep(0.28, 0.45, hoja(vec2(p.x / 400.0, 0.7), 0.0)));
	}
	if (caleido > 0.001) {
		vec2 q = (UV * tam - centro) / tam.y;
		vec3 k = mandala(q, gajos, t);
		if (junta > 0.001) { k = mix(k, mandala(q, gajos + 2.0, t), junta); }
		float afuera = mix(0.30, 1.0, smoothstep(0.08, 0.62, length(q) + 0.25 * (agua1 - 0.45)));
		c = mix(c, k * mix(vec3(1.0), c * 1.5, 0.22), caleido * afuera);
	}

	if (orilla > 0.5) {
		float ola = 4.0 * sin(p.x * 0.021 + t * 1.3) + 2.4 * sin(p.x * 0.047 - t * 1.9);
		float f = p.y - ola; // > 0 = bajo el agua
		vec3 cielo = mix(vec3(0.965, 0.93, 0.94), vec3(0.985, 0.82, 0.70), smoothstep(-460.0, -10.0, p.y));
		cielo = mix(cielo, vec3(0.74, 0.88, 0.90), 0.55 * smoothstep(0.46, 0.68, hoja(p / 1900.0 + 0.2, 3.0)) * smoothstep(0.0, -200.0, p.y));
		cielo = mix(cielo, vec3(0.86, 0.80, 0.94), 0.42 * smoothstep(0.48, 0.70, hoja(p / 1500.0 + 0.6, 3.0)));
		c = mix(cielo, c, smoothstep(-1.0, 1.0, f * zoom));
		c = mix(c, HOJA, 0.75 * smoothstep(9.0, 2.0, abs(f - 5.0))); // la hoja sin pintar, justo abajo de la linea
		c = mix(c, TINTA, 0.80 * smoothstep(1.7, 0.5, abs(f) * zoom) * smoothstep(0.28, 0.45, hoja(vec2(p.x / 400.0, 0.7), 0.0)));
		// La arena, mas oscura cuanto mas honda.
		float s = p.y - arena(p.x) - 2.2 * (hoja(vec2(p.x / 180.0, 0.4), 0.0) - 0.5);
		vec3 a = mix(vec3(0.97, 0.90, 0.80), vec3(0.62, 0.56, 0.76), smoothstep(-10.0, 210.0, p.y));
		a = mix(a, vec3(0.32, 0.26, 0.50), smoothstep(150.0, 520.0, p.y));
		a *= 0.86 + 0.26 * hoja(p / 640.0, 2.5);
		a = mix(a, a * 0.80, smoothstep(0.0, 130.0, s));
		c = mix(c, a, smoothstep(-0.8, 0.8, s * zoom));
		c = mix(c, TINTA, 0.86 * smoothstep(2.1, 0.7, abs(s) * zoom));
	}
	// Una gota de color que se abre en lo mojado, con el pigmento en el borde.
	float r = length(p - mancha.xy) + 170.0 * (hoja(p / 430.0 + 0.13, 0.0) - 0.45) + 60.0 * (hoja(p / 130.0, 0.0) - 0.45);
	float d = mancha.z - r;
	vec3 color = mix(HOJA, tono, 0.62 + 0.25 * agua2);
	c = mix(c, color, mancha.w * smoothstep(0.0, 26.0, d) * (0.62 - 0.30 * smoothstep(0.0, mancha.z * 0.8 + 1.0, d)));
	c = mix(c, tono * 0.72, mancha.w * 0.50 * smoothstep(0.0, 6.0, d) * smoothstep(26.0, 8.0, d));
	COLOR = vec4(mix(c, c * vec3(1.02, 0.86, 0.82), tarde * 0.5), 1.0);
}
