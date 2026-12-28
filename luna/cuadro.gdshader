shader_type canvas_item;
render_mode unshaded;
// Un recuerdo en un cuadrado: pintado hasta donde llego el agua. Con cinta = 1 es algo que se vio volver.
uniform sampler2D papel : repeat_enable, filter_linear_mipmap;
uniform sampler2D foto : filter_linear_mipmap;
uniform float es_foto = 0.0; // al final, lo que se miraba queda en la foto que se saco
uniform float destello = 0.0;
uniform float aparece = 1.0;
uniform float cinta = 0.0;
uniform float version = 0.0;
uniform float acerca = 0.0;
float hoja(vec2 p, float l) { return textureLod(papel, p, l).g; }
float azar(vec2 p) { p = fract(p * vec2(0.1031, 0.1130)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
void fragment() {
	vec2 uv = UV;
	float fila = floor(uv.y * 150.0);
	float barra = smoothstep(0.07, 0.0, abs(fract(uv.y + version * 0.23) - 0.5)) + smoothstep(0.03, 0.0, abs(fract(uv.y + version * 0.31 + 0.4) - 0.5));
	uv.x += cinta * ((azar(vec2(fila, version)) - 0.5) * 0.006 + barra * 0.05 * (azar(vec2(floor(fila / 3.0), version + 3.0)) - 0.3));
	float d = 0.006 * cinta;
	vec3 c = vec3(texture(TEXTURE, uv + vec2(d, 0.0)).r, texture(TEXTURE, uv).g, texture(TEXTURE, uv - vec2(d, 0.0)).b);
	c = mix(c, vec3(0.93, 0.92, 0.97), cinta * 0.55 * clamp(barra, 0.0, 1.0) * step(0.45, azar(vec2(floor(UV.x * 90.0), fila + version))));
	vec3 f = texture(foto, (UV - 0.5) * (1.0 - 0.07 * acerca) + 0.5).rgb;
	c = mix(c, f, es_foto);
	c = mix(c, vec3(1.0, 0.99, 0.96), destello);
	// La orilla del agua: despareja, con el pigmento juntado, y distinta en cada dibujo.
	vec2 q = min(UV, 1.0 - UV);
	float m = hoja(UV * 0.55 + version * 0.17, 2.0);
	float orilla = min(q.x, q.y) - 0.040 * m + 0.010 * (texture(papel, UV * 2.1 + version * 0.31).b - 0.5);
	float llega = smoothstep(0.0, 0.10, aparece * 1.25 - (0.55 * length(UV - 0.5) + 0.45 * hoja(UV * 0.8, 1.0)));
	float a = smoothstep(0.0, 0.012, orilla) * llega;
	c *= 1.0 - 0.30 * smoothstep(0.030, 0.0, orilla) - 0.25 * llega * (1.0 - llega) * 4.0;
	COLOR = vec4(c, a);
}
