shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// El soplo, dibujado: trazos con un rulo en la punta que corren hacia donde va el aire.
#include "res://luna/dibujo.gdshaderinc"
uniform sampler2D plantas : repeat_disable, filter_linear_mipmap;
uniform vec3 soplo_pos;
uniform vec3 soplo_dir = vec3(0.0, 0.0, -1.0);
uniform float soplo = 0.0;
varying vec2 lugar;
varying float fuerza;
void vertex() {
	float fase = INSTANCE_CUSTOM.z;
	float k = fract(TIME * (0.38 + 0.22 * fase) + fase * 17.0);
	vec3 va = normalize(soplo_dir + vec3(0.0001, 0.0, 0.0));
	vec3 costado = normalize(cross(va, vec3(0.0, 1.0, 0.001)));
	vec3 arriba = cross(costado, va);
	float ang = fract(fase * 57.0) * TAU;
	float radio = 0.75 + 1.9 * fract(fase * 131.0);
	vec3 c = soplo_pos + va * (1.6 + k * 11.0) + (costado * cos(ang) + arriba * sin(ang) * 0.55) * radio;
	vec3 mira = normalize(CAMERA_POSITION_WORLD - c);
	vec3 alto = normalize(cross(mira, va) + vec3(0.0, 0.0001, 0.0));
	vec3 w = c + va * VERTEX.x * 2.3 + alto * (VERTEX.y - 0.5) * 0.85;
	fuerza = clamp(soplo, 0.0, 1.0) * smoothstep(0.0, 0.25, k) * smoothstep(1.0, 0.6, k);
	lugar = (vec2(0.0, 3.0) + vec2(UV.x, 1.0 - UV.y)) * 0.25;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(w, 1.0));
}
void fragment() {
	float t = texture(plantas, lugar).a * step(0.02, fuerza);
	if (t < 1.02 - 0.75 * fuerza) {
		discard;
	}
	ALBEDO = mix(vec3(0.88, 0.89, 0.97), vec3(0.36, 0.38, 0.62), dia);
}
