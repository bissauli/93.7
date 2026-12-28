shader_type canvas_item;
render_mode unshaded;
// Una foto que paso por el agua y por otras manos: desteñida, con dobleces y una mancha.
uniform sampler2D papel : repeat_enable, filter_linear_mipmap;
uniform float cuanto = 1.0;
float hoja(vec2 p) { return texture(papel, p).g; }
void fragment() {
	vec4 f = texture(TEXTURE, UV);
	float gris = dot(f.rgb, vec3(0.299, 0.587, 0.114));
	vec3 c = mix(vec3(gris), f.rgb, 0.48);
	c = mix(vec3(0.42, 0.34, 0.36), vec3(0.965, 0.915, 0.80), pow(clamp(gris * 0.4 + dot(c, vec3(0.2)), 0.0, 1.0), 0.85)) * 0.55 + c * 0.45;
	float m = textureLod(papel, UV * 0.42 + 0.21, 2.0).g;
	c = mix(c, vec3(0.93, 0.80, 0.62), 0.42 * smoothstep(0.50, 0.62, m)); // el agua que se seco
	c *= 1.0 - 0.16 * smoothstep(0.500, 0.520, m) * smoothstep(0.545, 0.525, m);
	float orilla = min(min(UV.x, UV.y), min(1.0 - UV.x, 1.0 - UV.y));
	c = mix(c, vec3(0.95, 0.90, 0.80), 0.75 * smoothstep(0.10, 0.0, orilla + 0.07 * (hoja(UV * 1.3) - 0.5)));
	// Dos dobleces y unas rayitas donde se salto la tinta.
	float d1 = abs(UV.y - 0.52 - 0.05 * (UV.x - 0.5) + 0.006 * (hoja(vec2(UV.x * 2.0, 0.1)) - 0.5));
	float d2 = abs(UV.x - 0.66 + 0.09 * (UV.y - 0.5));
	float salta = smoothstep(0.40, 0.62, hoja(UV * 3.1));
	c = mix(c, vec3(0.97, 0.95, 0.90), 0.85 * (smoothstep(0.0055, 0.0015, d1) + 0.7 * smoothstep(0.0045, 0.001, d2)) * salta);
	c *= 1.0 - 0.10 * smoothstep(0.03, 0.0, d1);
	c = mix(c, vec3(0.97, 0.95, 0.90), 0.55 * smoothstep(0.735, 0.76, hoja(UV * vec2(5.0, 0.9) + 0.4)));
	COLOR = vec4(mix(f.rgb, c, cuanto), f.a);
}
