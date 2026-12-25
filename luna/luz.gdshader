shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
// Luciernagas y halos de los faroles. INSTANCE_CUSTOM: cuanto deriva, brillo de dia, fase, -
#include "res://luna/dibujo.gdshaderinc"
uniform vec3 tono = vec3(1.0, 0.78, 0.40);
varying float fuerza;
varying vec2 q;
void vertex() {
	vec3 raiz = envolver(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD);
	float mide = length(MODEL_MATRIX[0].xyz);
	float f = INSTANCE_CUSTOM.z;
	float t = TIME * (0.20 + 0.15 * f) + f * 50.0;
	raiz += vec3(sin(t) + sin(t * 2.7) * 0.4, sin(t * 1.9) * 0.45, cos(t * 1.3)) * INSTANCE_CUSTOM.x;
	float late = mix(1.0, smoothstep(-0.2, 0.9, sin(TIME * (0.9 + f) + f * 40.0)), step(0.01, INSTANCE_CUSTOM.x));
	fuerza = late * mix(1.0, INSTANCE_CUSTOM.y, dia);
	q = vec2(VERTEX.x, VERTEX.y - 0.5) * 2.0;
	vec3 lado = vec3(VIEW_MATRIX[0].x, VIEW_MATRIX[1].x, VIEW_MATRIX[2].x);
	vec3 sube = vec3(VIEW_MATRIX[0].y, VIEW_MATRIX[1].y, VIEW_MATRIX[2].y);
	vec3 w = curvar(raiz, CAMERA_POSITION_WORLD) + (lado * q.x + sube * q.y) * mide * 0.5 * step(0.01, fuerza);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(w, 1.0));
}
void fragment() {
	float r = length(q);
	float grano = texture(papel, q * 0.4).g;
	float a = 0.55 * smoothstep(1.0, 0.0, r + (grano - 0.45) * 0.35) * smoothstep(1.0, 0.8, r) + smoothstep(0.20, 0.12, r);
	ALBEDO = tono * a * fuerza * (1.0 - bruma);
}
