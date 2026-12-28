shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Las cosas hechas en Blender (modelos.py): aguada despareja, tinta en los rincones y papel a la vista en los cantos gastados.
#include "res://luna/objeto.gdshaderinc"
uniform sampler2D mascara : filter_linear_mipmap_anisotropic, repeat_disable; // R rincones, G cantos, B tinta
void vertex() {
	vec3 mide = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	punto = VERTEX * mide;
	normal = (MODEL_MATRIX * vec4(NORMAL / max(mide * mide, vec3(0.0000001)), 0.0)).xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lejos = distance(w, CAMERA_POSITION_WORLD);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(curvar(w, CAMERA_POSITION_WORLD), 1.0));
}
void fragment() {
	vec3 n = normalize(FRONT_FACING ? normal : -normal);
	vec3 m = texture(mascara, UV).rgb;
	vec3 base = COLOR.a < 0.5 ? COLOR.rgb * tono : COLOR.rgb;
	vec3 sol = normalize(mix(vec3(0.10, 0.70, -0.70), vec3(0.55, 0.80, 0.25), dia));
	vec2 p = vec2(punto.x + 0.5 * punto.z, punto.y + 0.87 * punto.z); // una sola proyeccion, de costado: no se corta en las esquinas
	float g1 = texture(papel, p * 0.55).g;
	float g2 = texture(papel, p * 1.9 + 0.37).g;
	float grano = texture(papel, p * 3.1).b;
	float hondo = 1.0 - m.r;
	// El agua corre el pigmento: queda parejo en el medio, cargado en los rincones.
	vec3 cargado = base * (0.55 + 0.45 * base);
	vec3 c = base * (0.90 + 0.22 * g1);
	c = mix(c, cargado, clamp(hondo * 0.75 + smoothstep(0.45, 0.75, g2) * 0.18, 0.0, 1.0));
	vec2 s = aguada_en(dot(n, sol) - hondo * 0.20, mix(0.42, g1, 0.45));
	c *= mix(vec3(1.0), vec3(0.80, 0.77, 0.92), s.x) * (1.0 - 0.10 * s.y);
	// Rayitas de lapiz en la sombra.
	float raya = texture(papel, vec2(p.x + p.y, p.y - p.x) * vec2(0.6, 1.7)).r;
	c = mix(c, c * vec3(0.66, 0.62, 0.78), s.x * smoothstep(0.48, 0.72, raya) * 0.30 * smoothstep(9.0, 3.0, lejos));
	// Los cantos, gastados por el uso: seco y salteado.
	float gasto = smoothstep(0.42, 0.62, (1.0 - m.g) * 0.75 + (g2 - 0.45) * 0.9 + (grano - 0.5) * 0.25);
	c = mix(c, mix(base, BLANCO, mix(0.22, 0.62, smoothstep(0.10, 0.45, base.g))), 0.75 * gasto * (1.0 - 0.6 * s.x));
	c = mix(c, TINTA, 0.80 * smoothstep(0.52, 0.30, m.b + (grano - 0.5) * 0.16));
	ALBEDO = alejar(hora(c), lejos);
}
