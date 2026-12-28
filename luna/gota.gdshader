shader_type canvas_item;
render_mode unshaded;
// La gota de tinta del punto final: se abre por el papel mojado, y adentro ya es el agua de donde sale el que sigue.
uniform sampler2D papel : repeat_enable, filter_linear_mipmap;
uniform vec2 tam = vec2(1280.0, 720.0);
uniform vec2 donde;
uniform float radio = 0.0;
uniform float hondo = 0.0; // 0 = tinta, 1 = agua a oscuras
void fragment() {
	vec2 p = UV * tam - donde;
	float g = atan(p.y, p.x);
	float e = max(radio, 1.0);
	float m = textureLod(papel, p / (e * 2.6) + 0.21, 0.0).g * 0.7 + textureLod(papel, p / (e * 0.9), 0.0).g * 0.3;
	float d = length(p) / e + (m - 0.46) * 1.25 * smoothstep(4.0, 60.0, radio) + 0.035 * sin(g * 9.0 + 2.0 * sin(g * 3.0));
	float a = smoothstep(1.0, 0.94, d);
	float halo = smoothstep(1.30, 0.95, d) * 0.42; // el agua se adelanta a la tinta
	vec3 tinta = mix(vec3(0.17, 0.13, 0.34), vec3(0.055, 0.042, 0.125), smoothstep(1.0, 0.45, d));
	tinta = mix(tinta, vec3(0.05, 0.04, 0.115) * (0.9 + 0.3 * m), hondo);
	vec3 c = mix(vec3(0.56, 0.50, 0.80), tinta, a);
	COLOR = vec4(c, max(a, halo * step(0.5, radio)));
}
