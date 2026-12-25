shader_type canvas_item;
render_mode blend_mul;
// El grano del papel, encima de todo lo pintado.
uniform sampler2D papel : repeat_enable, filter_linear_mipmap;
void fragment() {
	float g = texture(papel, FRAGCOORD.xy / 512.0).b;
	COLOR = vec4(vec3(min(0.962 + 0.07 * g, 1.0)), 1.0);
}
