shader_type canvas_item;
// El cuaderno abierto: dos hojas, el lomo, y aguadas distintas en cada par de paginas.
uniform sampler2D papel : repeat_enable, filter_linear_mipmap;
uniform vec2 tam = vec2(1280.0, 720.0);
uniform float par = 0.0;
uniform float mesa_sola = 0.0; // 1 = la mesa sin el cuaderno, mientras se abre
#include "res://luna/hojas.gdshaderinc"
void fragment() {
	vec2 p = UV * tam / 720.0;
	float ancho = tam.x / 720.0;
	float x = p.x - ancho * 0.5; // 0 en el lomo
	float n = texture(papel, p * 1.2 + 0.2 + par * 0.21).g - 0.42;
	float g = texture(papel, FRAGCOORD.xy / 512.0).b;
	vec3 mesa = mix(vec3(0.16, 0.13, 0.24), vec3(0.30, 0.25, 0.42), smoothstep(-0.2, 0.25, texture(papel, vec2(p.x * 0.3, p.y * 2.5)).g - 0.42));
	vec3 c = pintar_hojas(p, ancho, par, x);
	c *= 0.90 + 0.17 * g;
	// el borde de arriba, combado, y otra hoja que asoma detras
	float arriba = 0.066 - 0.016 * sin(clamp(abs(x) / (ancho * 0.5), 0.0, 1.0) * 3.14159) + n * 0.004;
	float detras = smoothstep(0.0, 0.002, p.y - arriba + 0.012 + 0.004 * sin(x * 9.0));
	mesa = mix(mesa, vec3(0.80, 0.77, 0.74), detras * (1.0 - mesa_sola));
	mesa *= mix(1.0, 0.65, smoothstep(0.020, 0.0, arriba - p.y) * (1.0 - mesa_sola));
	COLOR = vec4(mix(mesa, c, smoothstep(0.0, 0.002, p.y - arriba) * (1.0 - mesa_sola)), COLOR.a);
}
