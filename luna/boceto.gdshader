shader_type canvas_item;
// Un recuerdo que todavia no paso: queda apenas el lapiz sobre el papel.
uniform float fuerza = 0.60; // de cerca, el lapiz aprieta mas
void fragment() {
	vec2 p = max(TEXTURE_PIXEL_SIZE * 2.5, fwidth(UV) * 1.3) * (0.4 + fuerza);
	float c = dot(texture(TEXTURE, UV).rgb, vec3(0.333));
	float al = 0.25 * (dot(texture(TEXTURE, UV + vec2(p.x, 0.0)).rgb, vec3(0.333)) + dot(texture(TEXTURE, UV - vec2(p.x, 0.0)).rgb, vec3(0.333))
		+ dot(texture(TEXTURE, UV + vec2(0.0, p.y)).rgb, vec3(0.333)) + dot(texture(TEXTURE, UV - vec2(0.0, p.y)).rgb, vec3(0.333)));
	float raya = smoothstep(0.02, 0.12, al - c);
	COLOR = vec4(mix(vec3(0.945, 0.940, 0.915), vec3(0.50, 0.47, 0.60), raya * fuerza), COLOR.a);
}
