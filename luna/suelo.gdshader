shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "res://luna/dibujo.gdshaderinc"
varying vec3 mundo;
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = mundo.xz;
	float lejos = distance(mundo, CAMERA_POSITION_WORLD);
	float mancha = texture(papel, p * 0.055).g * 0.65 + texture(papel, p * 0.23 + 0.4).g * 0.35;
	// Papel, con lila donde hay pasto y un malva mas hondo en los charcos de pigmento.
	vec3 c = mix(vec3(0.945, 0.935, 0.930), vec3(0.800, 0.740, 0.875), smoothstep(0.22, 0.58, mancha));
	c = mix(c, vec3(0.655, 0.530, 0.735), 0.75 * smoothstep(0.52, 0.80, mancha));
	// La senda por donde siempre bajaban: papel sin pintar entre dos lineas flojas.
	float senda = abs(p.x + sin(p.y * 0.5) * 0.25) + (texture(papel, p * 0.12).g - 0.42) * 0.45;
	float hay = smoothstep(0.0, 0.6, p.y) * smoothstep(20.0, 17.0, p.y);
	c = mix(c, vec3(0.955, 0.945, 0.925), smoothstep(0.66, 0.52, senda) * hay);
	float linea = 0.8 * smoothstep(0.026, 0.012, abs(senda - 0.60)) * hay * smoothstep(0.30, 0.42, texture(papel, p * 0.25).g);
	// Orilla mojada, y la linea donde llega el agua.
	c = mix(c, vec3(0.62, 0.62, 0.80), smoothstep(0.22, 0.02, mundo.y + (mancha - 0.4) * 0.12));
	linea = max(linea, smoothstep(0.022, 0.008, abs(mundo.y - 0.045 - 0.05 * (mancha - 0.4))) * step(-12.0, p.y));
	c = mix(c, TINTA, 0.75 * linea * smoothstep(26.0, 8.0, lejos));
	ALBEDO = alejar(hora(c), lejos);
}
