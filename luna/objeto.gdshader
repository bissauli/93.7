shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "res://luna/objeto.gdshaderinc"
void vertex() {
	vec3 mide = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	punto = (CUSTOM0.w > 1.5 ? CUSTOM0.xyz : VERTEX) * mide; // el lapiz queda pegado a la cosa
	normal = (MODEL_MATRIX * vec4(NORMAL / max(mide * mide, vec3(0.0000001)), 0.0)).xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lejos = distance(w, CAMERA_POSITION_WORLD);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(curvar(w, CAMERA_POSITION_WORLD), 1.0));
}
void fragment() {
	vec3 n = normalize(normal);
	ALBEDO = pintar(FRONT_FACING ? n : -n, UV);
}
