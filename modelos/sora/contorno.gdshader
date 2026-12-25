shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled;
uniform vec3 linea : source_color = vec3(0.17, 0.145, 0.25);
uniform float fuerza = 1.0;
void vertex() {
	float lejos = clamp(-(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z, 0.7, 4.0);
	float mano = 1.25 + 0.55 * sin(VERTEX.x * 61.0 + VERTEX.y * 43.0) * sin(VERTEX.z * 53.0 + VERTEX.y * 29.0); // trazo a mano
	VERTEX += NORMAL * 0.0011 * mano * (0.6 + 0.4 * lejos);
}
void fragment() {
	if (fuerza < 0.99) { discard; }
	ALBEDO = linea;
}
