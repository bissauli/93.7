shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// La foto en la mano: se comba al agitarla y se revela de a manchas, primero el lapiz y despues la acuarela.
#include "res://luna/planeta.gdshaderinc"
uniform sampler2D foto : repeat_disable, filter_linear; // la polaroid entera, con su marco y su nombre
uniform sampler2D papel : repeat_enable, filter_linear_mipmap;
uniform vec4 cuadro; // donde esta la imagen: esquina y tamano, en UV
uniform float revela = 0.0;
uniform float escribe = 0.0; // cuanto del nombre ya esta escrito
uniform float comba = 0.0;
uniform float semilla = 0.0;
const vec3 TINTA = vec3(0.125, 0.105, 0.20);
void vertex() {
	float y = UV.y;
	VERTEX.z += comba * (y * y - 0.25) + comba * 0.25 * (UV.x - 0.5) * y;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(curvar((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD), 1.0)); // como la camara: que salga justo por la ranura
}
float gris(vec2 p) { return dot(texture(foto, p).rgb, vec3(0.333)); }
void fragment() {
	vec2 u = UV;
	vec3 c = texture(foto, u).rgb;
	vec2 q = (u - cuadro.xy) / cuadro.zw;
	float n = texture(papel, q * 0.55 + semilla).g;
	float fino = texture(papel, q * 1.9 + semilla).g;
	if (q.x > 0.0 && q.x < 1.0 && q.y > 0.0 && q.y < 1.0) {
		vec3 pelicula = mix(vec3(0.42, 0.40, 0.50), vec3(0.60, 0.57, 0.66), n) * (0.94 + 0.12 * q.y);
		vec2 e = vec2(0.0035, 0.003);
		float al = 0.25 * (gris(u + vec2(e.x, 0.0)) + gris(u - vec2(e.x, 0.0)) + gris(u + vec2(0.0, e.y)) + gris(u - vec2(0.0, e.y)));
		float raya = smoothstep(0.015, 0.10, al - gris(u));
		vec3 lapiz = mix(vec3(0.925, 0.915, 0.890), vec3(0.36, 0.32, 0.46), raya * 0.8);
		float llega = n * 0.75 + fino * 0.25 + 0.22 * length(q - 0.5); // del medio hacia afuera, como agua en el papel
		float k1 = smoothstep(-0.10, 0.10, revela * 2.0 - llega * 1.25);
		float d2 = revela * 2.0 - 0.85 - llega * 1.25;
		float k2 = smoothstep(-0.10, 0.08, d2);
		vec3 color = c * (1.0 - 0.16 * exp(-d2 * d2 * 260.0)); // la orilla mojada
		c = mix(mix(pelicula, lapiz, k1), color, k2);
	} else if (q.y > 1.02) {
		c = mix(vec3(0.955, 0.950, 0.930), c, smoothstep(0.0, 0.03, escribe * 1.06 - u.x));
	}
	c *= 0.95 + 0.08 * texture(papel, u * 1.3).b;
	if (!FRONT_FACING) {
		vec2 b = abs(u - 0.5);
		c = mix(vec3(0.33, 0.28, 0.42), vec3(0.90, 0.88, 0.86), step(0.44, max(b.x, b.y))) * (0.92 + 0.2 * n);
	}
	vec2 o = min(u, 1.0 - u) * vec2(1.0, 1.14);
	float orilla = min(o.x, o.y) + (fino - 0.42) * 0.006;
	ALBEDO = mix(c, TINTA, 0.85 * smoothstep(0.012, 0.007, orilla));
}
