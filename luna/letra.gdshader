shader_type canvas_item;
// Cera sobre papel: a la tinta le faltan granitos; al borde claro que la rodea, no.
uniform sampler2D papel : repeat_enable, filter_linear_mipmap;
uniform float seca = 0.6;
void fragment() {
	float g = texture(papel, FRAGCOORD.xy / 260.0).b;
	float tinta = 1.0 - smoothstep(0.55, 0.85, dot(COLOR.rgb, vec3(0.333)));
	COLOR.a *= 1.0 - seca * tinta * smoothstep(0.42, 0.22, g);
}
