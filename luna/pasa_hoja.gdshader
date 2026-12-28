shader_type canvas_item;
// La hoja que se esta pasando: de un lado lo que habia, del otro lo que ya esta abajo.
uniform sampler2D antes : filter_linear;
uniform sampler2D ahora : hint_screen_texture, filter_linear, repeat_disable;
uniform float alto = 1.0; // de la pantalla, en 720
varying vec4 dato; // r: 0 la de antes, 0.33 la de ahora, 0.66 sombra, 1 tinta; g: luz
void vertex() { dato = COLOR; }
void fragment() {
	float borde = 0.0675 - 0.016 * sin(abs(UV.x - 0.5) * 2.0 * 3.14159);
	float papel = smoothstep(0.0, 0.002, UV.y * alto - borde); // arriba de la hoja esta la mesa
	vec3 c = dato.r < 0.16 ? texture(antes, UV).rgb : textureLod(ahora, UV, 0.0).rgb;
	c *= dato.g * 1.25;
	if (dato.r > 0.5) c = dato.r < 0.83 ? vec3(0.13, 0.08, 0.20) : vec3(0.30, 0.24, 0.34);
	COLOR = vec4(c, dato.a * papel);
}
