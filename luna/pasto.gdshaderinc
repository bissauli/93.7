// Todas las plantas: laminas recortadas que giran para mirar a la camara. Con VALLE el color sale de la zona.
#include "res://luna/dibujo.gdshaderinc"
#ifdef VALLE
#include "res://luna/zonas.gdshaderinc"
uniform float alcance = 1000.0; // mas alla no crece nada
#endif
uniform sampler2D plantas : repeat_disable, filter_linear_mipmap;
uniform vec3 soplo_pos;
uniform vec3 soplo_dir = vec3(0.0, 0.0, -1.0);
uniform float soplo = 0.0;
uniform bool plena = false; // del arbol: mira a la camara tambien hacia arriba y se mueve entera
uniform vec3 uno : source_color = vec3(0.79, 0.70, 0.89);
uniform vec3 dos : source_color = vec3(0.70, 0.46, 0.66);
uniform vec3 tres : source_color = vec3(0.60, 0.67, 0.87);
varying vec3 color_a;
varying vec3 color_b;
varying vec2 lugar;
varying float lejos;

void vertex() {
	// INSTANCE_CUSTOM: celda, tono, fase, giro
	vec3 raiz = envolver(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD);
	vec2 mide = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	vec3 hacia = CAMERA_POSITION_WORLD - raiz;
	lejos = length(hacia);
	float fase = INSTANCE_CUSTOM.z;
	float alto = UV.y;
	vec3 uno_ = uno;
	vec3 dos_ = dos;
	vec3 tres_ = tres;
#ifdef VALLE
	mide *= smoothstep(alcance, alcance * 0.78, lejos);
	float w_[6];
	pesos(raiz.xz, w_);
	uno_ = dos_ = tres_ = vec3(0.0);
	for (int i = 0; i < 6; i++) {
		uno_ += Z_UNO[i] * w_[i];
		dos_ += Z_DOS[i] * w_[i];
		tres_ += Z_TRES[i] * w_[i];
	}
#endif
	float brisa = textureLod(papel, raiz.xz * 0.05 + vec2(TIME * 0.03, 0.0), 0.0).g - 0.40 + 0.16 * sin(TIME * 1.3 + fase * TAU);
	vec3 s = raiz - soplo_pos;
	float g = soplo * smoothstep(0.70, 0.95, dot(normalize(s + vec3(0.0001)), soplo_dir)) * smoothstep(17.0, 2.0, length(s));
	g *= 0.75 + 0.35 * sin(TIME * 15.0 + raiz.x * 3.0 + raiz.z * 5.0);
	vec3 w = raiz;
	if (plena) {
		vec3 lado = vec3(VIEW_MATRIX[0].x, VIEW_MATRIX[1].x, VIEW_MATRIX[2].x);
		vec3 sube = vec3(VIEW_MATRIX[0].y, VIEW_MATRIX[1].y, VIEW_MATRIX[2].y);
		float t = INSTANCE_CUSTOM.w * TAU + 0.12 * brisa + 0.30 * g;
		vec2 q = vec2(VERTEX.x, VERTEX.y - 0.5) * mide;
		q = vec2(q.x * cos(t) - q.y * sin(t), q.x * sin(t) + q.y * cos(t));
		w += lado * q.x + sube * q.y + soplo_dir * g * mide.y * 0.25;
	} else {
		float t = atan(hacia.x, hacia.z) + (INSTANCE_CUSTOM.w - 0.5) * 0.9;
		vec3 lado = vec3(cos(t), 0.0, -sin(t));
		float cerca = smoothstep(0.20, 0.75, length(hacia.xz)); // la que se pisa se aparta
		w += lado * VERTEX.x * mide.x * mix(0.4, 1.0, cerca);
		w.y += VERTEX.y * mide.y * mix(0.15, 1.0, cerca);
		vec3 empuje = vec3(0.26 * brisa, 0.0, 0.12 * brisa) + vec3(soplo_dir.x, 0.0, soplo_dir.z) * g * 0.75;
		w += empuje * alto * alto * mide.y * 0.6;
		w.y -= g * alto * alto * mide.y * 0.22;
	}
	float celda = floor(INSTANCE_CUSTOM.x + 0.5);
	float cx = mod(celda, 4.0);
	lugar = (vec2(cx, floor((celda - cx) * 0.25 + 0.5)) + vec2(UV.x, 1.0 - UV.y)) * 0.25;
	float tono = INSTANCE_CUSTOM.y;
	color_a = mix(mix(uno_, tres_, smoothstep(0.45, 0.95, tono)), dos_, smoothstep(0.35, 0.0, tono) * 0.55);
	color_b = mix(dos_, mix(uno_, BLANCO, 0.45), smoothstep(0.60, 0.95, tono));
	color_a *= 0.94 + 0.12 * fract(fase * 7.0);
	color_a += g * alto * 0.05;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(curvar(w, CAMERA_POSITION_WORLD), 1.0));
}

void fragment() {
	vec4 t = texture(plantas, lugar);
	vec2 dx = dFdx(lugar) * 2048.0;
	vec2 dy = dFdy(lugar) * 2048.0;
	float chico = max(0.5 * log2(max(max(dot(dx, dx), dot(dy, dy)), 1.0)), 0.0);
	if (t.a * (1.0 + chico * 0.30) < 0.45) { // de lejos no se deshace
		discard;
	}
	vec3 c = mix(color_a, color_b, t.b) * (0.60 + 0.50 * t.g);
	c = mix(c, TINTA, t.r * (1.0 - 0.17 * min(chico, 4.0)));
	ALBEDO = alejar(hora(c), lejos);
}
