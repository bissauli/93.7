shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
#include "res://luna/cielo.gdshaderinc"
uniform vec4 ondas[8]; // x, z, edad, fuerza
uniform vec3 soplo_pos;
uniform vec3 soplo_dir = vec3(0.0, 0.0, -1.0);
uniform float soplo = 0.0;
varying vec3 mundo;
varying vec2 plano; // en el planeta, el lugar en el mapa sin repetir

// Rayas de tinta, sueltas y a lo ancho del rio.
float olas(vec2 p, float paso, float reloj) {
	float v = p.y / paso + reloj * 0.05 + 0.35 * sin(p.x * (planeta.x > 0.0 ? 0.2010619 : 0.22) / paso + reloj * 0.35);
	float fila = floor(v);
	float grueso = max(fwidth(v), 0.0001);
	float corta = textureLod(papel, vec2(p.x * (planeta.x > 0.0 ? 0.064 : 0.045) / paso + fila * 0.377 + reloj * 0.006, fila * 0.1931), 1.0).g;
	float ancho = 1.7 * smoothstep(0.42, 0.62, corta);
	return smoothstep(ancho + 0.6, max(ancho - 0.6, 0.0), abs(fract(v) - 0.5) / grueso) * step(0.05, ancho) * smoothstep(0.70, 0.30, grueso);
}

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	plano = planeta.x > 0.0 ? VERTEX.xz : mundo.xz;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(curvar(mundo, CAMERA_POSITION_WORLD), 1.0));
}

void fragment() {
	vec3 v = mundo - CAMERA_POSITION_WORLD;
	float lejos = length(v);
	v /= lejos;
	bool redondo = planeta.x > 0.0; // aca las escalas dan vueltas enteras y no hay costura
	vec2 p = plano;
	vec2 a = texture(papel, p * vec2(redondo ? 0.0375 : 0.035, 0.10) + vec2(-TIME * 0.012, TIME * 0.006)).gb - vec2(0.42, 0.5);
	float b = texture(papel, p.yx * vec2(0.16, redondo ? 0.08125 : 0.08) + vec2(TIME * 0.010, -TIME * 0.018)).g - 0.42;
	vec3 s = mundo - soplo_pos;
	float viento = soplo * smoothstep(0.75, 0.97, dot(normalize(s), soplo_dir)) * smoothstep(17.0, 3.0, length(s));
	float c = texture(papel, p * 0.30 - soplo_dir.xz * TIME * 0.5).g - 0.42;
	vec2 pend = vec2(b * 0.05, a.x * 0.16 + b * 0.08) + viento * c * 0.35;
	float anillo = 0.0;
	for (int i = 0; i < 8; i++) {
		vec2 d = p - ondas[i].xy;
		float l = length(d) + 0.001;
		float t = l - ondas[i].z * 0.75;
		float o = sin(t * 16.0) * exp(-t * t * 9.0) * ondas[i].w * exp(-ondas[i].z * 0.8);
		pend += d / l * o;
		anillo = max(anillo, smoothstep(0.045, 0.085, o + b * 0.02));
	}
	vec3 n = normalize(vec3(-pend.x, 1.0, -pend.y));
	vec3 r = reflect(v, n);
	r.y = abs(r.y);
	float f = 0.28 + 0.52 * pow(1.0 - clamp(-v.y, 0.0, 1.0), 2.5);
	// Aguada azul pizarra, con charcos donde el pigmento se junto.
	float charco = texture(papel, p * vec2(redondo ? 0.025 : 0.022, 0.060) + pend * 0.12).g;
	vec3 aguada = mix(vec3(0.66, 0.74, 0.86), vec3(0.45, 0.53, 0.74), smoothstep(0.25, 0.70, charco));
	aguada = mix(aguada, vec3(0.66, 0.60, 0.80), 0.55 * smoothstep(0.45, 0.75, texture(papel, p * vec2(redondo ? 0.0125 : 0.013, 0.030) + 0.4).g));
	vec3 col = mix(hora(aguada), cielo(r, 0.0, TIME), f);
	// El reflejo de la otra orilla.
	col = mix(col, hora(vec3(0.56, 0.48, 0.70)), 0.65 * smoothstep(-19.5, -25.0, p.y + a.x * 7.0));
	// A lo lejos las rayas se separan, para no volverse gris.
	float nivel = log2(max(lejos, 1.0) * 0.55);
	float paso = 0.16 * exp2(floor(nivel));
	vec2 pp = p + pend * vec2(0.3, 0.9);
	float raya = mix(olas(pp, paso, TIME), olas(pp, paso * 2.0, TIME), fract(nivel));
	raya = max(raya * (0.55 + 0.45 * viento), anillo);
	vec3 tinta = mix(vec3(0.62, 0.65, 0.88), vec3(0.17, 0.17, 0.36), dia); // de noche las rayas son de papel
	col = mix(col, tinta, raya * mix(0.42, 0.62, dia));
	ALBEDO = velar(col, lejos);
}
