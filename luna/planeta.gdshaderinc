// El planetita de Explorar. x = 1 / radio (0 = plano, como en la historia), y = metros hasta volver al mismo lugar.
global uniform vec4 planeta;

// La copia mas cercana a quien mira: el mapa se repite y no tiene bordes.
vec3 envolver(vec3 raiz, vec3 ojo) {
	if (planeta.x > 0.0) { raiz.xz -= planeta.y * round((raiz.xz - ojo.xz) / planeta.y); }
	return raiz;
}

// Dobla el suelo plano como una esfera que se apoya justo debajo de quien mira. Igual que Mundo.doblar().
vec3 curvar(vec3 w, vec3 ojo) {
	vec2 d = w.xz - ojo.xz;
	float l = length(d);
	if (planeta.x <= 0.0 || l < 0.0001) { return w; }
	float a = min(l * planeta.x, 3.0);
	float r = 1.0 / planeta.x + w.y - ojo.y;
	return vec3(ojo.x + d.x / l * r * sin(a), ojo.y + r * cos(a) - 1.0 / planeta.x, ojo.z + d.y / l * r * sin(a));
}
