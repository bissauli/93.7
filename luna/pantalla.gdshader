shader_type canvas_item;
// El fundido se corre como agua sobre papel, y la hoja asoma sin pintar en los bordes.
uniform sampler2D papel : repeat_enable, filter_linear_mipmap;
uniform float fundido = 1.0;
uniform vec3 fondo : source_color;
uniform float relacion = 1.7778;
void fragment() {
	vec2 p = UV * vec2(relacion, 1.0);
	float m = textureLod(papel, p * 0.45, 0.0).g * 0.65 + textureLod(papel, p * 1.6 + 0.3, 0.0).g * 0.35;
	float llega = clamp(m * 0.75 + 0.45 - 0.60 * length(UV - 0.5), 0.0, 1.0); // primero las orillas
	float a = clamp((fundido * 1.5 - llega) / 0.5, 0.0, 1.0);
	a = a * a * (3.0 - 2.0 * a);
	vec3 agua = fondo * (1.0 - 0.45 * a * (1.0 - a) * smoothstep(0.35, 0.65, m)); // pigmento en el borde mojado
	vec2 q = min(p, vec2(relacion, 1.0) - p);
	float hoja = 1.0 - smoothstep(0.004, 0.013, min(q.x, q.y) - 0.020 * m + 0.006 * textureLod(papel, p * 4.0, 0.0).b);
	COLOR = vec4(mix(vec3(0.955, 0.955, 0.94), agua, a), max(a, hoja));
}
