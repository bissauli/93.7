shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
// La lluvia de meteoritos, toda la noche. Cada lamina repite su vuelta en otro lugar del cielo; todo sale del reloj, asi que
// al volver atras los trazos regresan por donde vinieron.
#include "res://luna/dibujo.gdshaderinc"
const float LEJOS = 140.0;
varying float fuerza;
varying float largo;
varying float suerte;
varying vec2 q;

float azar(float n) { return fract(sin(n * 91.345) * 4753.127); }

void vertex() {
	// INSTANCE_CUSTOM: numero, cuanto tarda en volver a salir, corrimiento, tamano
	float vuelta = AHORA / INSTANCE_CUSTOM.y + INSTANCE_CUSTOM.z;
	float cual = mod(floor(vuelta), 509.0) + INSTANCE_CUSTOM.x * 37.0;
	float grande = INSTANCE_CUSTOM.w;
	float dura = mix(0.9, 1.9, grande) * (0.8 + 0.5 * azar(cual + 0.7));
	float t = fract(vuelta) * INSTANCE_CUSTOM.y / dura;
	suerte = azar(cual + 0.3);
	float lado = TAU * azar(cual + 0.1);
	float alto = mix(0.20, 1.02, pow(azar(cual + 0.5), 1.25));
	vec3 p = vec3(sin(lado) * cos(alto), sin(alto), cos(lado) * cos(alto));
	vec3 de = normalize(vec3(0.42, 2.1, -0.55)); // de donde vienen todos
	vec3 va = normalize(p * dot(p, de) - de + vec3(0.0, 0.0001, 0.0));
	float recorre = mix(0.20, 0.50, grande) * (0.7 + 0.6 * azar(cual + 0.9));
	float cabeza = recorre * (1.0 - pow(1.0 - clamp(t / 0.72, 0.0, 1.0), 1.7));
	float cola = recorre * smoothstep(0.34, 1.0, t) * 0.92;
	float g = mix(cola, cabeza, VERTEX.x);
	vec3 aca = p * cos(g) + va * sin(g);
	vec3 costado = normalize(cross(aca, va));
	largo = max(cabeza - cola, 0.0) * 22.0;
	fuerza = smoothstep(0.0, 0.10, t) * smoothstep(1.0, 0.70, t) * smoothstep(0.55, 0.05, dia) * smoothstep(0.02, 0.16, aca.y);
	float ancho = mix(0.0085, 0.0170, grande) * step(0.001, fuerza);
	q = vec2(VERTEX.x, VERTEX.y);
	// Un poco de lugar adelante para la cabeza.
	vec3 w = aca * LEJOS + costado * VERTEX.y * ancho * LEJOS + va * (VERTEX.x - 0.92) * step(0.5, VERTEX.x) * ancho * LEJOS * 2.0;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(CAMERA_POSITION_WORLD + w, 1.0));
}

void fragment() {
	float agua = texture(papel, vec2(q.x * largo * 0.10, q.y * 0.09) + suerte * 7.0).g;
	float grano = texture(papel, vec2(q.x * largo * 0.55, q.y * 0.35) + suerte * 3.0).b;
	float x = q.x;
	float y = abs(q.y + (agua - 0.45) * 0.35 * (1.0 - x));
	float h = clamp((x - 0.93) / 0.07, 0.0, 1.0); // la cabeza, redonda
	float ancho = (0.10 + 0.42 * pow(x, 1.6)) * sqrt(max(1.0 - h * h, 0.0004));
	float trazo = smoothstep(ancho, ancho * 0.25, y) * pow(x, 1.35) * mix(1.0, smoothstep(0.22, 0.62, agua + 0.35 * x), 0.75);
	float halo = exp(-y * y * 5.5 - h * h * 3.0) * pow(x, 2.6) * 0.34 * smoothstep(1.0, 0.97, x) * smoothstep(1.0, 0.7, abs(q.y));
	// Gotitas de pigmento que quedan en la cola.
	float gotas = smoothstep(0.64, 0.72, texture(papel, vec2(x * largo * 0.30, q.y * 0.30) + suerte * 11.0).g) * smoothstep(0.75, 0.2, abs(q.y)) * smoothstep(0.0, 0.3, x) * smoothstep(0.85, 0.5, x) * 0.45;
	vec3 tono = suerte < 0.34 ? vec3(0.99, 0.80, 0.66) : (suerte < 0.67 ? vec3(0.79, 0.76, 0.98) : vec3(0.70, 0.92, 0.88));
	vec3 c = mix(tono, vec3(1.0, 0.985, 0.94), smoothstep(0.55, 0.98, x) * smoothstep(0.55, 0.1, y));
	ALBEDO = c;
	ALPHA = clamp((trazo * (0.80 + 0.30 * grano) + halo + gotas) * fuerza, 0.0, 1.0);
}
