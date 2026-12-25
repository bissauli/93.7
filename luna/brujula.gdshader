shader_type canvas_item;
// El planetita de la brujula: el mapa de verdad, pintado en acuarela y enrollado sobre una bola de papel, contigo arriba.
#include "res://luna/dibujo.gdshaderinc"
#include "res://luna/zonas.gdshaderinc"
uniform vec2 ojo; // donde se esta, en el mapa
uniform float giro; // hacia donde se mira
uniform float a = 1.0;
uniform float medio = 1.3; // medio lado de este cuadro, en radios de la bola
uniform vec4 sendas[16];
uniform int cuantas = 0;
// Los mismos que en brujula.gd
const float ALZADA = 1.17; // desde que altura se mira la bola
const float BORDE = 1.12; // hasta donde llega el mapa, desde la punta
const float LEJOS = 113.2;
const float ESTIRA = 0.6; // lo cercano se ve mas grande

void fragment() {
	vec2 q = (UV * 2.0 - 1.0) * medio;
	q.y = -q.y;
	float cuadro = floor(TIME * 3.5); // se redibuja unas veces por segundo
	float g = atan(q.y, q.x);
	float r = length(q);
	float px = fwidth(r);
	float mano = 0.010 * sin(g * 3.0 + cuadro * 1.7) + 0.006 * sin(g * 7.0 - cuadro * 2.3);
	float orilla = 1.0 + mano * 0.8;
	float n1 = texture(papel, q * 0.28 + 0.31).g;
	// La bola, vista desde atras y arriba.
	vec2 b = q / max(r, 1.0);
	vec3 n = vec3(b, sqrt(max(1.0 - dot(b, b), 0.0)));
	float punta = acos(clamp(n.y * cos(ALZADA) + n.z * sin(ALZADA), -1.0, 1.0));
	vec2 va = vec2(n.x, n.y * sin(ALZADA) - n.z * cos(ALZADA)); // derecha, adelante
	va /= max(length(va), 0.0001);
	float d = LEJOS * pow(punta / BORDE, 1.0 / ESTIRA);
	float metro = LEJOS / ESTIRA / BORDE * pow(max(punta, 0.02) / BORDE, 1.0 / ESTIRA - 1.0) * px; // metros por pixel, mas o menos
	vec2 p = ojo + (va.x * vec2(cos(giro), -sin(giro)) + va.y * vec2(-sin(giro), -cos(giro))) * d;
	float w[6];
	pesos(p + (texture(papel, p * 0.0125).g - 0.45) * 16.0, w);
	vec3 claro_ = vec3(0.0);
	vec3 medio_ = vec3(0.0);
	vec3 hondo = vec3(0.0);
	for (int i = 0; i < 6; i++) {
		claro_ += Z_CLARO[i] * w[i];
		medio_ += Z_MEDIO[i] * w[i];
		hondo += Z_HONDO[i] * w[i];
	}
	vec3 c = mix(claro_, medio_, 0.45 + 0.75 * smoothstep(0.25, 0.62, n1));
	c = mix(c, hondo, 0.38 * smoothstep(0.50, 0.70, texture(papel, q * 0.45 + 0.7).g));
	// Las sendas, sin pintar.
	float senda = 999.0;
	for (int i = 0; i < cuantas; i++) {
		vec2 ab = sendas[i].zw - sendas[i].xy;
		vec2 m = sendas[i].xy + ab * 0.5;
		vec2 pp = corta(p - m) + ab * 0.5;
		float u = clamp(dot(pp, ab) / dot(ab, ab), 0.0, 1.0);
		senda = min(senda, length(pp - ab * u - normalize(vec2(-ab.y, ab.x)) * sin(u * 9.42) * 1.1));
	}
	float fino = max(metro, 0.0001);
	c = mix(c, vec3(0.985, 0.972, 0.940), 0.85 * smoothstep(1.1, 0.4, senda / max(0.85, fino)));
	// El rio y el lago.
	float agua = abs(corta(p + vec2(0.0, 13.7)).y + sin(p.x * 0.35343) * 0.7) - 12.0;
	agua = min(agua, length(corta(p - vec2(48.0, 96.0))) - 7.2);
	c = mix(c, mix(vec3(0.60, 0.77, 0.92), vec3(0.76, 0.88, 0.95), n1 * 1.4), smoothstep(fino, -fino, agua));
	float puente = max(abs(corta(p - vec2(22.0, 0.0)).x) - max(1.0, fino), abs(corta(p + vec2(0.0, 12.5)).y) - 17.0);
	c = mix(c, vec3(0.74, 0.60, 0.66), smoothstep(fino * 0.5, -fino * 0.5, puente));
	c = mix(c, TINTA, 0.50 * smoothstep(1.1, 0.3, abs(agua) / (fino * 0.8)) * step(0.0, puente));
	// Por debajo no hay mapa: papel lila y rayitas de lapiz.
	float abajo = smoothstep(BORDE + 0.02, BORDE + 0.22, punta + (n1 - 0.42) * 0.35);
	c = mix(c, mix(vec3(0.845, 0.800, 0.905), vec3(0.690, 0.610, 0.800), smoothstep(1.3, 2.0, punta)), abajo);
	float raya = abs(fract((q.x * 0.8 + q.y) * 9.0 + n1 * 1.5) - 0.5);
	c = mix(c, TINTA, 0.42 * abajo * smoothstep(0.16, 0.05, raya) * smoothstep(1.3, 1.85, punta + q.x * 0.35));
	// El volumen: una aguada del lado sin luz, y el pigmento que se junta en el borde.
	float luz = dot(n, normalize(vec3(-0.45, 0.65, 0.62)));
	c *= mix(vec3(0.74, 0.70, 0.86), vec3(1.0), smoothstep(-0.15, 0.55, luz + (n1 - 0.42) * 0.3));
	c = mix(c, c * vec3(0.80, 0.74, 0.88), smoothstep(0.86, 0.99, r));
	c = mix(c, vec3(1.0, 0.995, 0.97), 0.40 * smoothstep(0.93, 1.0, luz + (n1 - 0.42) * 0.08));
	c = mix(mix(c, hora(c), 0.72), hora(c), dia); // de noche guarda un poco de luz
	c *= 0.93 + 0.14 * texture(papel, FRAGCOORD.xy / 512.0).b;
	float ancho = 0.024 + 0.010 * sin(g - 0.9) + 0.006 * sin(g * 5.0 + cuadro); // la linea engorda abajo
	float linea = smoothstep(ancho + px, ancho - px, abs(r - orilla));
	c = mix(c, TINTA, 0.92 * linea * smoothstep(0.10, 0.28, texture(papel, vec2(g * 0.6, 0.3)).g));
	// Afuera, una mancha de papel para que se lea sobre cualquier paisaje.
	float bola = smoothstep(orilla + ancho + px, orilla + ancho - px, r);
	float mancha = 0.60 * smoothstep(medio - 0.02, 1.02, r + (n1 - 0.42) * 0.30);
	COLOR = vec4(mix(mix(vec3(0.965, 0.96, 0.945), vec3(0.62, 0.62, 0.78), (1.0 - dia) * 0.6), c, bola), mix(mancha, 1.0, bola) * a);
}
