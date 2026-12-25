shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
// Dibujo a dos tonos: la luz decide si va el color o su sombra. El color de vertice trae los pliegues.
// Hecho para gl_compatibility, que toma ALBEDO, EMISSION y los colores en sRGB y solo la luz en lineal.
uniform sampler2D dibujo : source_color, hint_default_white, filter_linear_mipmap, repeat_disable;
uniform vec3 sombra : source_color = vec3(1.0); // Tono de la parte sin luz.
uniform bool plano = false; // Cara: sin sombra propia.
uniform vec2 corte = vec2(0.39, 0.47); // Donde cambia de luz a sombra.
uniform vec3 minimo : source_color = vec3(0.42, 0.44, 0.55); // Lo que se ve de ella sin ninguna luz cerca.

void fragment() {
	ALBEDO = texture(dibujo, UV).rgb * pow(COLOR.rgb, vec3(1.0 / 2.2)); // El color de vertice de glTF es lineal.
	EMISSION = ALBEDO * minimo * (plano ? vec3(1.0) : sombra);
	ROUGHNESS = 1.0;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL; // Las normales del pelo son las de la cabeza: Godot no las tiene que dar vuelta.
}

void light() {
	float lit = plano ? 1.0 : smoothstep(corte.x, corte.y, dot(NORMAL, LIGHT));
	vec3 tono = mix(pow(sombra, vec3(2.2)), vec3(1.0), lit);
	vec3 piso = pow(minimo, vec3(2.2)) * (plano ? vec3(1.0) : pow(sombra, vec3(2.2)));
	// Con tope: a plena luz queda el color tal como se pinto, y una lampara muy cerca no lo quema.
	DIFFUSE_LIGHT = min(DIFFUSE_LIGHT + LIGHT_COLOR * ATTENUATION / PI * tono, max(DIFFUSE_LIGHT, tono - piso));
}
