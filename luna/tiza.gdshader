shader_type canvas_item;
render_mode unshaded;
// El medidor de volver atras: una espiral de tiza hecha de un tiron, sin nada detras. En la punta va una de las mariposas
// del valle; al volver la desanda hacia el centro y atras queda el borron. Sin espiral, no hay mas atras.
uniform sampler2D plantas2 : repeat_disable, filter_linear_mipmap;
uniform float queda = 1.0;
uniform float aleteo = 0.6; // cuanto se levantan las alas, en radianes
uniform float polvo = 0.0; // el que se suelta mientras vuelve
uniform float reloj = 0.0;
uniform float a = 1.0;
uniform float medio = 112.0; // medio lado, en pixeles del dibujo
const float LARGO = 2.85 * TAU;
const vec3 BLANCA = vec3(0.985, 0.975, 0.955);
const vec3 NARANJA = vec3(1.0, 0.60, 0.24);
const vec3 NOCHE = vec3(0.17, 0.12, 0.28);
varying flat vec2 punta;
varying flat vec2 rumbo;

float azar(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}
float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + vec2(1, 1)), f.x), f.y);
}
// La mano: aprieta en el centro, se abre, y al final se le escapa.
float radio(float f) {
	float x = f / LARGO;
	return 5.0 + 54.0 * pow(x, 1.12) + 17.0 * pow(x, 9.0) + (1.7 * sin(f * 1.27 + 0.6) + 1.1 * sin(f * 2.9 + 2.0)) * min(x * 4.0, 1.0);
}
const mat2 LADEA = mat2(vec2(1.02, 0.17), vec2(-0.19, 0.90));
float hasta_donde(float x) { return LARGO * pow(clamp(x, 0.0, 1.0), 0.60); } // lo mismo de tiempo, lo mismo de tiza
vec2 lugar(float f) { return LADEA * (radio(f) * vec2(cos(f + 2.5), sin(f + 2.5))); }

void vertex() {
	float f = hasta_donde(queda);
	punta = lugar(f);
	rumbo = normalize(lugar(max(f - 0.25, 0.0)) - lugar(max(f, 0.25)) + vec2(0.0, -0.001));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * medio;
	float cuadro = floor(reloj * 4.0); // se redibuja unas veces por segundo
	vec2 q = inverse(LADEA) * (p + (vec2(ruido(p * 0.05 + cuadro * 7.3), ruido(p * 0.05 - cuadro * 5.1 + 40.0)) - 0.5) * 1.8);
	float hasta = hasta_donde(queda);
	float r = length(q);
	float g = mod(atan(q.y, q.x) - 2.5, TAU);

	// Lo mas cerca que pasa la tiza, la naranja que la acompana y lo ya borrado.
	float blanca = 1e3, naranja = 1e3, borron = 1e3, donde = 0.0, donde_b = 0.0;
	for (int k = 0; k < 4; k++) {
		float f = g + TAU * float(k);
		float d = r - radio(min(f, LARGO));
		if (f <= hasta) {
			if (abs(d) < abs(blanca)) { blanca = d; donde = f; }
			float e = d + 4.6 * sin(f * 0.83 + 2.2) + 1.2;
			if (abs(e) < abs(naranja)) { naranja = e; }
		} else if (f <= LARGO && abs(d) < abs(borron)) { borron = d; donde_b = f; }
	}
	float diente = 0.65 * ruido(p * 1.55) + 0.35 * ruido(p * 0.70 + 17.0); // el grano del papel, siempre el mismo
	float aprieta = smoothstep(0.15, 0.85, ruido(vec2(donde * 1.15, 3.0 + cuadro * 0.10)));
	float veta = ruido(vec2(donde * radio(donde) * 0.13, blanca * 1.15 + 20.0)); // la tiza se corre a lo largo
	float ancho = mix(1.9, 3.7, aprieta) * smoothstep(0.0, 1.2, donde + 0.5) * mix(1.0, 0.5, smoothstep(LARGO - 1.6, LARGO, donde));

	// Una sombra corrida debajo, para que se lea sobre el papel claro. Sigue al trazo, no es un fondo.
	float cerca = exp(-blanca * blanca / 22.0) * 0.56 + exp(-borron * borron / 16.0) * 0.17 * smoothstep(0.30, 0.62, diente);
	vec4 c = vec4(NOCHE, cerca * (0.70 + 0.5 * ruido(p * 0.09 + 9.0)));

	// El borron del dedo.
	float dedo = smoothstep(7.5, 0.0, abs(borron + 1.5 * sin(donde_b * 3.0))) * (0.10 + 0.34 * ruido(vec2(donde_b * 7.0, borron * 0.55))) * smoothstep(0.25, 0.75, diente + 0.18);
	c = mix(c, vec4(BLANCA, 1.0), dedo * 0.62);

	float t2 = smoothstep(1.9, 0.5, abs(naranja)) * smoothstep(0.34, 0.60, diente + 0.10);
	c = mix(c, vec4(NARANJA, 1.0), t2 * 0.88);
	float carga = 1.18 - 0.98 * pow(clamp(abs(blanca) / max(ancho + 0.8, 0.1), 0.0, 1.3), 2.0) - 0.30 * (1.0 - aprieta);
	float t1 = smoothstep(0.0, 0.34, carga - 0.62 * diente - 0.58 * veta + 0.16);
	t1 = max(t1 * 0.96, 0.42 * smoothstep(0.15, 0.6, carga)); // el polvillo que queda entre las vetas
	c = mix(c, vec4(BLANCA, 1.0), t1);

	// El polvo que cae.
	vec2 z = p - vec2(sin(reloj * 1.3) * 3.0, reloj * 26.0);
	vec2 celda = floor(z / 7.0);
	vec2 en = (fract(z / 7.0) - 0.5) * 7.0 - (vec2(azar(celda), azar(celda + 31.0)) - 0.5) * 4.5;
	vec2 baja = p - punta - vec2(0.0, 13.0);
	float mota = smoothstep(1.35, 0.5, length(en)) * step(0.52, azar(celda + 77.0)) * exp(-dot(baja * vec2(1.0, 0.62), baja * vec2(1.0, 0.62)) / 420.0);
	c = mix(c, vec4(mix(BLANCA, NARANJA, step(0.72, azar(celda + 5.0))), 1.0), mota * polvo);

	// La mariposa.
	vec2 b = p - punta;
	b = vec2(dot(b, vec2(-rumbo.y, rumbo.x)), dot(b, rumbo)) / 33.0; // y = adelante
	float lado = sign(b.x + 0.0001);
	float u = abs(b.x) / max(cos(aleteo * (1.0 + 0.22 * lado)), 0.12);
	c = mix(c, vec4(NOCHE, 1.0), 0.40 * exp(-dot(b * vec2(1.7, 2.1), b * vec2(1.7, 2.1)) * 2.4) * (1.0 - c.a));
	if (u < 0.97 && abs(b.y) < 0.495) {
		vec4 ala = textureLod(plantas2, vec2(0.004 + u * 0.246, (0.5 - b.y) * 0.25), 2.6);
		float hay = smoothstep(0.35, 0.60, ala.a);
		vec3 tinte = mix(BLANCA, mix(NARANJA, vec3(1.0, 0.80, 0.42), smoothstep(0.62, 0.15, u)), smoothstep(0.3, 0.7, ala.b));
		tinte = mix(tinte, tinte * vec3(0.80, 0.70, 0.86), 0.5 * step(0.0, lado)); // un lado a la sombra
		tinte = mix(tinte, NOCHE, clamp(ala.r * 0.95, 0.0, 1.0));
		c = mix(c, vec4(tinte, 1.0), hay * mix(0.80, 1.0, smoothstep(0.25, 0.5, diente)));
	}
	float cuerpo = smoothstep(0.062, 0.030, length(vec2(b.x, max(abs(b.y + 0.02) - 0.20, 0.0))));
	float antena = smoothstep(0.036, 0.010, abs(abs(b.x) - 0.02 - 0.9 * pow(max(b.y - 0.18, 0.0), 1.5))) * step(0.18, b.y) * step(b.y, 0.44);
	c = mix(c, vec4(NOCHE, 1.0), max(cuerpo, antena));

	COLOR = vec4(c.rgb, clamp(c.a, 0.0, 1.0) * a);
}
