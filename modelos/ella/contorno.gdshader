shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;
// Casco invertido: una malla aparte que arma ella_import.gd. COLOR.rgb es la tinta y COLOR.a el grosor de la linea.
uniform float grosor = 0.0011;
uniform float brillo = 1.0;
varying float ancho;

void vertex() {
	ancho = COLOR.a;
	float lejos = clamp(-(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z, 0.7, 4.0);
	float mano = 1.25 + 0.55 * sin(VERTEX.x * 61.0 + VERTEX.y * 43.0) * sin(VERTEX.z * 53.0 + VERTEX.y * 29.0); // trazo a mano
	VERTEX += NORMAL * grosor * ancho * mano * (0.6 + 0.4 * lejos); // De lejos engorda, para no perderse.
}

void fragment() {
	if (ancho < 0.02) {
		discard;
	}
	ALBEDO = mix(COLOR.rgb, vec3(0.125, 0.105, 0.20), 0.65) * brillo; // gl_compatibility: en sRGB.
}
