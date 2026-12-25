// Las seis zonas del valle. El orden y los centros son los de Valle.CENTROS.
const vec2 Z_CENTRO[6] = {vec2(0.0, 2.0), vec2(2.0, 50.0), vec2(50.0, 40.0), vec2(40.0, 88.0), vec2(-38.0, 88.0), vec2(-50.0, 36.0)};
// lila | claro del bosque | pergamino | crema y oxido | gris | verde
const vec3 Z_UNO[6] = {vec3(0.79, 0.70, 0.89), vec3(0.86, 0.80, 0.66), vec3(0.88, 0.70, 0.38), vec3(0.97, 0.90, 0.80), vec3(0.76, 0.77, 0.79), vec3(0.56, 0.79, 0.45)};
const vec3 Z_DOS[6] = {vec3(0.70, 0.46, 0.66), vec3(0.94, 0.60, 0.52), vec3(0.64, 0.36, 0.17), vec3(0.80, 0.30, 0.19), vec3(0.45, 0.46, 0.51), vec3(0.17, 0.48, 0.38)};
const vec3 Z_TRES[6] = {vec3(0.60, 0.67, 0.87), vec3(0.66, 0.77, 0.67), vec3(0.94, 0.82, 0.50), vec3(0.94, 0.77, 0.38), vec3(0.92, 0.92, 0.90), vec3(0.80, 0.92, 0.42)};
const vec3 Z_CLARO[6] = {vec3(0.945, 0.935, 0.930), vec3(0.965, 0.940, 0.890), vec3(0.960, 0.875, 0.660), vec3(0.970, 0.930, 0.865), vec3(0.930, 0.930, 0.920), vec3(0.900, 0.955, 0.790)};
const vec3 Z_MEDIO[6] = {vec3(0.800, 0.740, 0.875), vec3(0.900, 0.840, 0.700), vec3(0.880, 0.730, 0.440), vec3(0.930, 0.810, 0.690), vec3(0.770, 0.780, 0.800), vec3(0.650, 0.860, 0.500)};
const vec3 Z_HONDO[6] = {vec3(0.655, 0.530, 0.735), vec3(0.850, 0.660, 0.580), vec3(0.700, 0.490, 0.250), vec3(0.760, 0.470, 0.330), vec3(0.540, 0.550, 0.600), vec3(0.250, 0.580, 0.390)};

vec2 corta(vec2 d) { return d - 160.0 * round(d / 160.0); } // por el lado mas corto de la vuelta

void pesos(vec2 p, out float w[6]) {
	float menor = 1e9;
	for (int i = 0; i < 6; i++) {
		vec2 d = corta(p - Z_CENTRO[i]);
		if (i == 0) { d = vec2(0.0, max(abs(corta(p + 11.5).y) - 13.5, 0.0)); } // el rio da toda la vuelta, y sus dos orillas son lila
		w[i] = dot(d, d) / 420.0;
		menor = min(menor, w[i]);
	}
	float suma = 0.0;
	for (int i = 0; i < 6; i++) {
		w[i] = exp(menor - w[i]);
		suma += w[i];
	}
	for (int i = 0; i < 6; i++) { w[i] /= suma; }
}
