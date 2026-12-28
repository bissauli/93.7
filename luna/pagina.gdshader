shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Una hoja del album: gira en el lomo, se comba, y lleva una foto pegada de cada lado.
#include "res://luna/planeta.gdshaderinc"
uniform sampler2D papel : repeat_enable, filter_linear_mipmap;
#include "res://luna/hojas.gdshaderinc"
uniform sampler2D foto_a : repeat_disable, filter_linear_mipmap;
uniform sampler2D foto_b : repeat_disable, filter_linear_mipmap;
uniform vec2 hay = vec2(0.0); // de cada lado: 0 = nada, 1 = la foto, 2 = todavia el lapiz
uniform float giro = 0.0; // 0 = a la derecha, PI = a la izquierda
uniform float comba = 0.0;
uniform float semilla = 0.0;
uniform float ancho = 1.7778;
uniform float par = 0.0;
const vec2 HOJA = vec2(0.92, 1.12); // Libro.HOJA
const vec3 TINTA = vec3(0.125, 0.105, 0.20);
varying float parada;
void vertex() {
	float s = UV.x;
	float a = giro + comba * 0.5;
	float b = -comba;
	vec2 q = abs(b) < 0.001 ? s * vec2(cos(giro), sin(giro)) : vec2(sin(a + b * s) - sin(a), cos(a) - cos(a + b * s)) / b;
	parada = abs(sin(a + b * s));
	vec3 v = vec3(q * HOJA.x, (UV.y - 0.5) * HOJA.y);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(curvar((MODEL_MATRIX * vec4(v, 1.0)).xyz, CAMERA_POSITION_WORLD), 1.0));
}
vec3 pegada(vec3 c, sampler2D foto, vec2 q, float que) { // q: desde el centro de la foto
	vec2 m = vec2(0.285, 0.325);
	vec2 e = abs(q);
	float sombra = max(e.x - m.x, e.y - m.y);
	c *= 1.0 - 0.30 * smoothstep(0.022, 0.0, sombra);
	if (e.x < m.x && e.y < m.y) {
		c = vec3(0.955, 0.950, 0.930);
		vec2 u = (q + vec2(0.25, 0.29)) / 0.5;
		if (min(u.x, u.y) > 0.0 && max(u.x, u.y) < 1.0) {
			vec3 f = texture(foto, u).rgb;
			if (que > 1.5) { // como boceto.gdshader
				vec2 d = max(vec2(0.0025), fwidth(u) * 1.3);
				float al = dot(texture(foto, u + vec2(d.x, 0.0)).rgb + texture(foto, u - vec2(d.x, 0.0)).rgb + texture(foto, u + vec2(0.0, d.y)).rgb + texture(foto, u - vec2(0.0, d.y)).rgb, vec3(0.0833));
				f = mix(vec3(0.945, 0.940, 0.915), vec3(0.50, 0.47, 0.60), 0.75 * smoothstep(0.02, 0.12, al - dot(f, vec3(0.333))));
			}
			c = f;
		}
	}
	vec2 k = e - m + 0.012; // la cinta, en las cuatro puntas
	vec2 r = vec2(k.x + k.y, k.x - k.y) * 0.7071;
	if (abs(r.x) < 0.024 && abs(r.y) < 0.065) { c = mix(c, vec3(0.90, 0.84, 0.66), 0.72); }
	return c;
}
void fragment() {
	vec2 h = UV * HOJA;
	bool frente = FRONT_FACING;
	float x = frente ? h.x : -h.x;
	vec3 c = pintar_hojas(vec2(ancho * 0.5 + x, 0.066 + h.y), ancho, par, x);
	float cual = frente ? hay.x : hay.y;
	if (cual > 0.5) {
		float g = 0.07 * sin(semilla * 5.1 + (frente ? 0.0 : 2.0));
		vec2 q = vec2(frente ? h.x - 0.47 : 0.45 - h.x, h.y - 0.50);
		q = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * q;
		if (frente) { c = pegada(c, foto_a, q, cual); } else { c = pegada(c, foto_b, q, cual); }
	}
	c *= 0.90 + 0.17 * texture(papel, h * 1.4).b;
	c *= mix(vec3(1.0), vec3(0.74, 0.70, 0.84), parada * (frente ? 0.85 : 0.45));
	float orilla = min(h.x + 0.02, min(HOJA.x - h.x, min(h.y, HOJA.y - h.y))) + (texture(papel, h * 3.0).g - 0.42) * 0.004;
	ALBEDO = mix(c, TINTA, 0.85 * smoothstep(0.0055, 0.0025, orilla));
}
