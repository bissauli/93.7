shader_type canvas_item;
render_mode unshaded;
// Las laminas de tinta (plantas y peces) pintadas en plano. El color de cada una viene en el dibujo: rgb y cuanto se ve.
uniform sampler2D papel : repeat_enable, filter_linear_mipmap;
uniform float colea = 0.0; // 1 = pez: ondula hacia la cola; 0 = planta: se mece arriba
uniform vec2 celdas = vec2(4.0, 4.0);
uniform vec4 bruma = vec4(0.0); // el agua que hay en el medio
uniform float ve = 1.0;
varying vec4 color;
void vertex() { color = COLOR; }
void fragment() {
	vec2 celda = floor(UV * celdas);
	vec2 q = UV * celdas - celda;
	float t = floor(TIME * 10.0) / 10.0; // pocos dibujos por segundo
	vec2 pulso = vec2(sin(t * 24.0 + q.y * 9.0), cos(t * 31.0 + q.x * 8.0)) * 0.0045;
	q += pulso;
	if (colea > 0.5) {
		float atras = 1.0 - q.x;
		q.y += sin(t * 7.0 - atras * 4.0 + color.r * 40.0) * 0.075 * atras * atras;
	} else {
		float sube = 1.0 - q.y;
		q.x += sin(t * 0.9 + color.g * 30.0 + sube * 2.0) * 0.045 * sube * sube;
	}
	float adentro = step(0.0, min(min(q.x, q.y), min(1.0 - q.x, 1.0 - q.y)));
	vec4 l = texture(TEXTURE, (celda + clamp(q, 0.004, 0.996)) / celdas);
	float agua = texture(papel, q * 0.6 + color.b * 3.0).g;
	vec3 a = color.rgb;
	vec3 b = mix(a.brg, vec3(0.97, 0.94, 0.90), 0.35);
	vec3 c = mix(a, b, l.b);
	c = mix(c, vec3(0.97, 0.96, 0.94), 0.40 * smoothstep(0.50, 0.28, agua));
	c *= 0.72 + 0.34 * l.g;
	c = mix(c, vec3(0.125, 0.105, 0.20), l.r * 0.86);
	c = mix(c, bruma.rgb, bruma.a);
	COLOR = vec4(c, smoothstep(0.30, 0.55, l.a) * adentro * color.a * ve);
}
