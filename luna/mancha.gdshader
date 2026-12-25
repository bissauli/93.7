shader_type canvas_item;
// La aguada de atras del titulo.
uniform sampler2D papel : repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 p = UV - 0.5;
	float m = texture(papel, UV * vec2(0.9, 0.34) + 0.17).g;
	float n = texture(papel, UV * vec2(2.3, 0.9)).g;
	float r = length(p * vec2(2.05, 2.3)) + (0.42 - m) * 0.85 + (0.42 - n) * 0.30;
	float a = smoothstep(0.95, 0.35, r);
	float borde = smoothstep(0.10, 0.45, a) * smoothstep(0.85, 0.45, a);
	vec3 c = mix(vec3(0.66, 0.84, 0.88), vec3(0.78, 0.71, 0.90), smoothstep(-0.20, 0.15, p.x + (m - 0.42) * 0.5));
	c = mix(c, vec3(0.99, 0.80, 0.64), smoothstep(0.18, 0.42, p.x + (n - 0.42) * 0.4));
	COLOR = vec4(c * (1.0 - 0.10 * borde), a * (0.60 + 0.25 * borde) * COLOR.a);
}
