shader_type canvas_item;
// Los dibujitos de la brujula, recortados en papel. COLOR.r = 1 si ya se conoce esa zona; si no, queda el lapiz.
#include "res://luna/dibujo.gdshaderinc"
const vec3 UNO[8] = {vec3(0.80, 0.71, 0.92), vec3(0.98, 0.70, 0.54), vec3(0.74, 0.44, 0.24), vec3(0.90, 0.32, 0.24), vec3(0.71, 0.73, 0.78), vec3(0.54, 0.80, 0.44), vec3(1.0), vec3(1.0)};
const vec3 DOS[8] = {vec3(0.62, 0.80, 0.94), vec3(0.99, 0.93, 0.80), vec3(0.99, 0.81, 0.32), vec3(0.98, 0.91, 0.78), vec3(0.98, 0.86, 0.28), vec3(0.99, 0.64, 0.32), vec3(1.0), vec3(1.0)};
varying vec4 tono;
void vertex() { tono = COLOR; }
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	int k = clamp(int(UV.x * 4.0) + 4 * int(UV.y * 2.0), 0, 7);
	vec2 e = vec2(0.25, 0.5) * 0.045;
	float papelito = t.a;
	for (int i = 0; i < 12; i++) {
		float g = float(i) * TAU / 12.0;
		papelito = max(papelito, texture(TEXTURE, UV + vec2(cos(g), sin(g)) * e).a);
	}
	float agua = texture(papel, UV * vec2(2.0, 1.0) + 0.2).g;
	vec3 c = mix(UNO[k], DOS[k], t.b);
	c = mix(c, BLANCO, 0.35 * smoothstep(0.50, 0.26, agua));
	c *= 0.72 + 0.34 * t.g;
	c = mix(vec3(0.945, 0.940, 0.915), c, tono.r);
	c = mix(c, mix(vec3(0.44, 0.41, 0.55), TINTA, tono.r), t.r * mix(0.85, 0.95, tono.r));
	c = mix(vec3(0.975, 0.970, 0.950), c, t.a);
	COLOR = vec4(mix(mix(c, hora(c), 0.55), c, dia), smoothstep(0.25, 0.75, papelito) * tono.a);
}
