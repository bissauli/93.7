// Lo que comparten todos los dibujos: el papel, la tinta, la hora del dia y el lapiz.
// gl_compatibility toma ALBEDO en sRGB: los colores van tal como se ven.
#include "res://luna/planeta.gdshaderinc"
uniform sampler2D papel : repeat_enable, filter_linear_mipmap; // R lapiz a lo largo de X, G acuarela, B grano
uniform float claro = 0.0; // 0 = luna tapada, 1 = luna afuera
uniform float dia = 0.0;
uniform vec4 clima = vec4(0.0); // el aire de la zona donde se esta, solo al explorar: color y cuanto
uniform float tarde = 0.0; // 1 = la hora dorada
const vec3 BLANCO = vec3(0.955, 0.955, 0.94);
const vec3 TINTA = vec3(0.125, 0.105, 0.20);

// Las laminas tienen un dibujo por celda. De lejos se usa la version achicada, y ahi el dibujo vecino se mete por el borde
// (una linea negra arriba de cada bicho): no se lee mas cerca del borde que medio punto de esa version.
float achicada(vec2 uv, float mide) { // cuantas veces a la mitad
	vec2 dx = dFdx(uv) * mide;
	vec2 dy = dFdy(uv) * mide;
	return max(0.5 * log2(max(max(dot(dx, dx), dot(dy, dy)), 1.0)), 0.0);
}
vec2 en_su_celda(vec2 uv, vec2 celda, vec2 cuanto, float mide, float chico) {
	float m = min(0.5 * exp2(ceil(chico)) / mide, 0.45 * min(cuanto.x, cuanto.y));
	return clamp(uv, celda * cuanto + m, (celda + 1.0) * cuanto - m);
}

// Un color pensado para la manana, a la hora que sea. De noche el papel se vuelve anil.
vec3 hora(vec3 c) {
	vec3 noche = c * vec3(0.34, 0.36, 0.58) + vec3(0.012, 0.016, 0.050);
	noche += c * claro * vec3(0.20, 0.10, 0.02);
	vec3 manana = mix(c, c * vec3(1.03, 0.90, 0.78) + vec3(0.035, 0.012, 0.0), tarde);
	return mix(noche, manana, dia);
}

// Lo lejano se aclara como en una aguada.
vec3 alejar(vec3 c, float lejos) {
	vec3 alba = mix(mix(vec3(0.93, 0.915, 0.945), clima.rgb, clima.a), vec3(0.98, 0.80, 0.64), tarde * 0.65);
	vec3 aire = mix(vec3(0.20, 0.21, 0.36), alba, dia);
	return mix(c, aire, 0.72 * (1.0 - exp(-max(lejos - 3.0, 0.0) * 0.022)));
}

// Una segunda mano de aguada donde no da la luz: x = cuanta sombra, y = el borde donde se junto el pigmento.
vec2 aguada_en(float luz, float mancha) {
	float s = smoothstep(0.17, 0.07, luz + (mancha - 0.42) * 0.22);
	return vec2(s, 4.0 * s * (1.0 - s));
}
