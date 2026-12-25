shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// La frazada y la sabana doblada. x a lo largo de la cama, z a lo ancho.
#include "res://luna/dibujo.gdshaderinc"
uniform vec3 tono : source_color = vec3(0.62, 0.56, 0.78);
uniform float tejido = 0.0; // 1 = frazada con rayas
uniform vec2 puntas = vec2(-0.47, 1.02);
uniform float pecho = 0.0; // cuanto levanta el aire
varying vec3 punto;
varying vec3 normal;
varying float lejos;
void vertex() {
	VERTEX.y += pecho * UV.x;
	NORMAL = normalize(vec3(NORMAL.x / NORMAL.y - pecho * UV2.x, 1.0, NORMAL.z / NORMAL.y - pecho * UV2.y));
	punto = VERTEX;
	normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	lejos = distance((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
}
void fragment() {
	vec3 n = normalize(normal);
	float mancha = texture(papel, punto.xz * 0.45).g;
	// Una sola aguada blanda: el cuerpo se adivina y los costados caen en sombra.
	float s = smoothstep(0.98, 0.35, dot(n, normalize(vec3(0.20, 0.92, 0.25))) + (mancha - 0.42) * 0.06);
	vec3 c = tono * (0.97 + 0.08 * mancha) * mix(vec3(1.0), vec3(0.84, 0.82, 0.95), s);
	float raya = 0.0;
	float caida = abs(punto.z) - 0.445;
	if (tejido > 0.0) { // unos pocos pliegues a pluma donde la frazada cuelga
		float x = (punto.x + 0.02 * sin(punto.y * 17.0)) * 5.2;
		float k = floor(x);
		float suerte = fract(sin(k * 12.98) * 437.58);
		float alto = smoothstep(0.012, 0.035, caida - 0.045 * suerte);
		raya = 0.75 * alto * smoothstep(0.030, 0.010, abs(fract(x) - 0.3 - 0.4 * suerte));
		// el dobladillo, una costura doble
		raya = max(raya, 0.6 * smoothstep(0.0022, 0.0010, abs(abs(punto.z) - 0.514)));
	}
	// Los bordes, a pluma.
	float orilla = min(min(punto.x - puntas.x, puntas.y - punto.x), 0.53 - abs(punto.z));
	orilla = min(orilla, clamp(0.11 + (punto.x + 0.47) * 1.15, 0.11, 0.535) - punto.z);
	raya = max(raya, smoothstep(0.0050, 0.0025, orilla));
	ALBEDO = alejar(hora(mix(c, TINTA, 0.75 * raya)), lejos);
}
