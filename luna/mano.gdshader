shader_type canvas_item;
render_mode unshaded;
// Dibujado rapido y a mano: lo oscuro es tinta seca que raspa el papel, lo demas acuarela suelta con charcos y huecos.
uniform sampler2D papel : repeat_enable, filter_linear_mipmap;
uniform float version = 0.0; // cada dibujo tiene sus manchas
varying vec2 lugar;
varying vec4 color;
void vertex() { lugar = VERTEX; color = COLOR; }
void fragment() {
	vec2 corre = vec2(version * 0.37, version * 0.61);
	if (textureSize(TEXTURE, 0).x > 4) { // la camara y el Walkman (enseres.gd): el pulso, los charcos y el papel de lo demas
		vec2 pulso = vec2(texture(papel, UV * 1.3 + corre).g, texture(papel, UV * 1.3 + corre + 0.5).g) - 0.5;
		vec4 t = texture(TEXTURE, UV + pulso * 0.018);
		float mancha = textureLod(papel, lugar / 120.0 + corre * 0.5, 3.0).g;
		float fino = texture(papel, lugar / 95.0 + corre).b;
		float libre = smoothstep(0.24, 0.34, max(t.r, max(t.g, t.b))); // la tinta queda entera
		vec3 d = mix(vec3(dot(t.rgb, vec3(0.3, 0.59, 0.11))), t.rgb, 1.35) * (0.88 + 0.20 * mancha); // el color, cargado como el del personaje
		d = mix(d, vec3(0.972, 0.962, 0.945), 0.22 * libre * smoothstep(0.52, 0.66, mancha) * smoothstep(0.30, 0.55, fino));
		COLOR = vec4(d, t.a * color.a);
	} else {
		float brillo = max(color.r, max(color.g, color.b));
		float tinta = 1.0 - smoothstep(0.24, 0.34, brillo);
		float grano = texture(papel, lugar / 95.0 + corre).b;
		float raspa = texture(papel, lugar / 160.0 + corre * 1.7).g;
		vec4 a = color;
		a.a *= COLOR.a > 0.0 ? 1.0 - 0.55 * smoothstep(0.58, 0.70, raspa) * smoothstep(0.35, 0.6, grano) : 0.0;
		float charco = textureLod(papel, lugar / 420.0 + corre * 0.5, 3.0).g;
		float seco = textureLod(papel, lugar / 340.0 - corre * 0.8, 3.0).g;
		vec3 c = color.rgb * (0.84 + 0.30 * charco);
		c = mix(c, vec3(0.972, 0.962, 0.945), 0.60 * smoothstep(0.52, 0.66, seco) * smoothstep(0.30, 0.55, grano)); // el pincel no llego
		c *= 1.0 - 0.16 * smoothstep(0.495, 0.515, charco) * smoothstep(0.545, 0.525, charco); // la orilla de un charco
		COLOR = mix(vec4(c, color.a), a, tinta);
	}
}
