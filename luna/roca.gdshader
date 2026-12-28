shader_type canvas_item;
render_mode unshaded;
// Las rocas y los tallos del rio de comer.gd: un color plano por vertice, y encima las aguadas que se secaron con borde.
uniform sampler2D papel : repeat_enable, filter_linear_mipmap;
uniform vec4 bruma = vec4(0.0); // el color del agua y cuanta hay en el medio
uniform float ve = 1.0;
uniform float vaiven = 0.0; // cuanto se mece lo de arriba
varying vec2 p;
varying vec4 color;
void vertex() {
	p = VERTEX;
	color = COLOR;
	float t = floor(TIME * 10.0) / 10.0;
	VERTEX.x += vaiven * sin(t * 0.7 + VERTEX.y * 0.006 + VERTEX.x * 0.002) * min(-min(VERTEX.y, 0.0) / 300.0, 1.0);
}
void fragment() {
	float a1 = texture(papel, p / 760.0).g;
	float a2 = texture(papel, p.yx / 410.0 + 0.37).g;
	vec3 c = color.rgb;
	float tinta = step(max(c.r, c.g), 0.17); // la linea no se mancha
	vec3 m = mix(c, c.brg, 0.34 * smoothstep(0.500, 0.515, a1));
	m = mix(m, vec3(0.96, 0.94, 0.92), 0.26 * smoothstep(0.47, 0.32, a2));
	m *= 0.84 + 0.34 * a2;
	m *= 1.0 - 0.20 * smoothstep(0.492, 0.504, a1) * smoothstep(0.524, 0.508, a1);
	c = mix(m, c, tinta);
	COLOR = vec4(mix(c, bruma.rgb, bruma.a), color.a * ve);
}
