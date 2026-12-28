shader_type canvas_item;
render_mode unshaded;
// Lo que todavia no se ve: aguada oscura con un claro alrededor de quien mira. claro = 1 no deja nada.
uniform sampler2D papel : repeat_enable, filter_linear_mipmap;
uniform vec2 tam = vec2(1280.0, 720.0);
uniform vec2 yo = vec2(640.0, 360.0);
uniform float radio = 120.0;
uniform float claro = 0.0;
uniform float version = 0.0; // el borde se redibuja con todo lo demas
void fragment() {
	vec2 p = UV * tam;
	float m = textureLod(papel, p / 900.0 + version * 0.13, 2.0).g * 0.7 + textureLod(papel, p / 380.0 - version * 0.21, 2.0).g * 0.3;
	float d = length(p - yo) / radio + (m - 0.47) * 1.1;
	float a = smoothstep(0.55, 1.75, d);
	vec3 c = mix(vec3(0.045, 0.035, 0.105), vec3(0.16, 0.13, 0.33), claro);
	c *= 1.0 + 0.5 * (m - 0.47) * claro;
	COLOR = vec4(c, mix(0.30, 0.955, a) * (1.0 - smoothstep(0.0, 1.0, claro)) );
	COLOR.a = max(COLOR.a, a * 0.955 * (1.0 - smoothstep(0.55, 1.0, claro)));
}
