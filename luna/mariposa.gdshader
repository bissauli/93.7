shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Dos alas con bisagra en el cuerpo. El vuelo lo decide mariposas.gd; aca solo se pliegan y se pintan.
#include "res://luna/dibujo.gdshaderinc"
uniform sampler2D plantas2 : repeat_disable, filter_linear_mipmap;
uniform vec3 orillas[6]; // el borde del ala de cada especie
uniform vec3 centros[6];
varying vec2 lugar;
varying flat vec2 celda_;
varying float lejos;
varying flat vec3 c1;
varying flat vec3 c2;
varying float luz;
varying float ala;
void vertex() {
	// INSTANCE_CUSTOM: especie, celda, apertura (radianes sobre el plano), fase
	ala = step(0.0, UV.x); // el cuerpito lleva UV negativa: el color por vertice no llega a un MultiMesh
	float lado = sign(VERTEX.x + 0.00001);
	float a = INSTANCE_CUSTOM.z;
	float l = abs(VERTEX.x);
	vec3 v = ala > 0.5 ? vec3(lado * l * cos(a), l * sin(a), VERTEX.z) : VERTEX;
	luz = 1.0 - 0.16 * step(0.0, lado) * ala;
	int e = int(INSTANCE_CUSTOM.x + 0.5);
	c1 = orillas[e];
	c2 = centros[e] * (0.95 + 0.10 * fract(INSTANCE_CUSTOM.w * 7.0));
	float cx = mod(floor(INSTANCE_CUSTOM.y + 0.5), 4.0);
	celda_ = vec2(cx, 0.0);
	lugar = (celda_ + vec2(UV.x, 1.0 - UV.y)) * 0.25;
	vec3 w = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
	lejos = distance(w, CAMERA_POSITION_WORLD);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(curvar(w, CAMERA_POSITION_WORLD), 1.0));
}
void fragment() {
	vec3 c = TINTA;
	if (ala > 0.5) {
		float chico = achicada(lugar, 2048.0);
		vec4 t = textureGrad(plantas2, en_su_celda(lugar, celda_, vec2(0.25), 2048.0, chico), dFdx(lugar), dFdy(lugar));
		if (t.a * (1.0 + chico * 0.30) < 0.42) { discard; } // de lejos no se deshace
		float agua = texture(papel, lugar * 5.0 + c1.xy).g;
		c = mix(c1, mix(c2, c2 * 1.10 + vec3(0.06), agua), t.b) * (0.62 + 0.46 * t.g) * luz;
		c = mix(c, TINTA, t.r * 0.92 * (1.0 - 0.17 * min(chico, 4.0)));
	}
	ALBEDO = alejar(mix(hora(c) * 1.5, c, dia), lejos * 0.6);
}
