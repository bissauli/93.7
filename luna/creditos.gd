class_name Creditos
extends CanvasLayer
## Los creditos: por que esta cada cosa, y al lado lo que se hizo con ella en esta vuelta, actuado de nuevo por el valle.
## Todo va con los compases de End & Start Again; empieza con ella y termina con ella.

signal termino # ya se vio todo: se puede dejar el planeta
signal otra_vez

const CANCION := "res://luna/musica/original/endstart.ogg"
const DURA := 138.3
const DE := 44.46 # los mismos que en creditos.py: donde se deja la primera parte,
const A := 252.14 # donde se entra a la ultima
const FIN := 346.0 # y donde termina
const COMPAS := 3.147 # segundos
const ENTRA := 5.70
const CADA := COMPAS * 2.0
const LADO := 500.0
# momento grabado, foto (si no hay grabacion), texto; lo que sigue es lo que va si ese momento no paso.
const PANELES := [
	["steps", "dock", "Everything here came out of the water.\nSo did you."],
	["photo", "curls", "Somebody left the camera by the river.\nThey knew you'd come."],
	["p_appletree", "appletree", "It came from one seed.\nNobody remembers who dropped it."],
	["p_fly0", "fly0", "They only land near people who can wait."],
	["cat", "cat", "He never leaves.\nSomebody has to remember everyone."],
	["p_mugs", "mugs", "Still warm.\nYou only just missed each other."],
	["tape", "", "Five songs, so the quiet\nhas something to lean on.", ["p_swing", "swing", "It never quite stops.\nSomebody only just got off."]],
	["p_door", "door", "There is no house.\nIt's only for leaving."],
	["p_whale", "whale", "It dreams of water.\nThat's where the tide went."],
	["p_deer", "deer", "It runs when you run.\nIt waits when you wait."],
	["p_note", "note", "It was your handwriting,\nthe last time."],
	["rewind", "", "The world goes back. You don't.\nWhat you saw is still yours.", ["p_pinwheels", "pinwheels", "The wind goes all the way around\nand comes back."]],
	["sit", "bench", "There's room for two.\nThey just never came at the same time."],
	["p_kite", "kite", "Nobody is holding it.\nSomebody was."],
	["p_school", "school", "They all swim the same way.\nYou came from there."],
	["around", "orchard", "However far you walked,\nyou were walking back."],
]
const FINAL := ENTRA + 16 * CADA # 106.4
const RADIO := 150.0 # el planeta chiquito

var t := 0.0
var musica := AudioStreamPlayer.new()
var actuar := Callable() # (antes, despues, cuanto): el valle vuelve a ese momento
var ojo: Camera3D # la del juego
var sonido: Sonido
var _paneles: Array[Array] = [] # [cuadros grabados, foto, texto]
var _i := -1
var _todo := Control.new()
var _vista := SubViewport.new()
var _cam := Camera3D.new()
var _cuadro := TextureRect.new()
var _marco := Control.new()
var _texto := Label.new()
var _final := Node2D.new()
var _yo := Bicho.new()
var _los_otros: Array[Bicho] = []
var _celula := Bicho.new()
var _giro := 0.0 # cuanto rodo el planeta
var _giro_visto := 0.0
var _boton: Piezas.Etiqueta
var _fin: Label
var _listo := false
var _salto := 0.0 # segundos que se le espera a YouTube
var _adelantada := false
var _hoja := ColorRect.new()
var _gracias := Control.new() # a Syd Matters, con las canciones
var _saltar := false
var _tapa := ColorRect.new()
var _flores := Node2D.new() # atras del planeta
var _bola := Node2D.new()
var _plantas: Array[Texture2D] = [load("res://luna/plantas.png"), load("res://luna/plantas2.png")]

func _init() -> void:
	layer = 4
	for p: Array in PANELES:
		var van := Momentos.leer(p[0])
		if van.is_empty() and p.size() > 3:
			p = p[3]
			van = Momentos.leer(p[0])
		_paneles.append([van, Fotos.textura(Fotos.archivo(p[1])) if p[1] != "" and Fotos.tiene(p[1]) else null, p[2], p[0]])

func _ready() -> void:
	_todo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_todo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_todo)
	_hoja.color = Pantalla.PAPEL
	_hoja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_todo.add_child(_hoja)
	_vista.size = Vector2i(560, 560)
	_vista.msaa_3d = Viewport.MSAA_4X
	_vista.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vista)
	_vista.world_3d = get_viewport().find_world_3d()
	_cam.near = 0.05
	_cam.far = 400
	_vista.add_child(_cam)
	_cam.current = true
	_cuadro.texture = _vista.get_texture()
	_cuadro.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cuadro.material = Comer.material("cuadro")
	_cuadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cuadro.size = Vector2.ONE * LADO
	_cuadro.pivot_offset = _cuadro.size * 0.5
	_todo.add_child(_cuadro)
	_marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marco.size = _cuadro.size
	_marco.draw.connect(_enmarcar)
	_cuadro.add_child(_marco)
	_letra(_texto, 44)
	_todo.add_child(_texto)
	_todo.add_child(_final)
	_final.visible = false
	_bola.material = Comer.material("mano")
	_bola.draw.connect(_planeta)
	_final.add_child(_bola)
	var luz := Node2D.new()
	luz.draw.connect(_dar.bind(luz))
	_final.add_child(luz)
	_final.draw.connect(luz.queue_redraw)
	_flores.material = Comer.material("lamina")
	_flores.show_behind_parent = true
	_flores.draw.connect(_crecer)
	_final.add_child(_flores)
	var n := Vuelta.van()
	for k in mini(n + 1, 5): # los que ya pasaron: cada uno en su lado
		var b := Bicho.new()
		b.forma = Bicho.GENTE
		b.tono = n - k
		b.clavado = false
		b.anda = 1.0
		b.scale = Vector2.ONE * 0.62
		_final.add_child(b)
		_los_otros.append(b)
	_yo.forma = Bicho.GENTE
	_yo.tono = n + 1
	_yo.anda = 1.0
	_yo.clavado = false
	_yo.scale = Vector2.ONE * 0.62
	_final.add_child(_yo)
	_celula.tono = n + 2
	_celula.clavado = false
	_celula.modulate.a = 0.0
	_todo.add_child(_celula)
	_fin = Label.new()
	_letra(_fin, 96)
	_fin.text = "End"
	_fin.size = Vector2(500, 120)
	_fin.modulate.a = 0.0
	_todo.add_child(_fin)
	_boton = Piezas.Etiqueta.new("& start again", 2)
	_boton.modulate.a = 0.0
	_boton.visible = false
	_boton.pressed.connect(func() -> void: otra_vez.emit())
	_todo.add_child(_boton)
	_agradecer()
	var grano := ColorRect.new()
	grano.material = Comer.material("grano")
	_llenar(grano, self)
	_tapa.material = Comer.material("pantalla")
	(_tapa.material as ShaderMaterial).set_shader_parameter("fondo", Pantalla.PAPEL)
	_llenar(_tapa, self)
	if ResourceLoader.exists(CANCION):
		musica.stream = load(CANCION)
		musica.volume_db = -3.0
		add_child(musica)
		musica.play()
	else: Radio.poner("endstart") # en la web
	_acomodar()

func _exit_tree() -> void:
	if Radio.cual == "endstart": Radio.callar()

## En la web es la cancion entera, y se hace con ella lo mismo que luna/creditos.py: el comienzo, y de ahi al final, unidos en el mismo golpe del compas.
func _seguir(dt: float) -> void:
	if Radio.estado() != "suena": return
	var s := Radio.segundo()
	_salto -= dt
	if _saltar and not _adelantada:
		_adelantada = true
		_saltar_a(A - DE + minf(t, DURA - 8.0))
	elif s < A - 2.0:
		if _salto > 0.0: return # todavia no llego
		Radio.sube = 1.0 - smoothstep(DE - 0.35, DE, s)
		if s >= DE: _saltar_a(A)
		else: t = Radio.al_compas("endstart", s, t, dt, 8.0)
	else:
		Radio.sube = move_toward(Radio.sube, 1.0, dt / 0.35) if s < FIN - 1.0 else 1.0 - smoothstep(FIN - 1.0, FIN, s)
		if s >= FIN: Radio.callar()
		elif not _saltar: t = Radio.al_compas("endstart", s - A + DE, t, dt, 8.0)

func _saltar_a(s: float) -> void:
	Radio.ir_a(s)
	_salto = 5.0

## El reproductor ocupa un costado: todo entra en lo que queda.
func _acomodar() -> void:
	var v := get_viewport().get_visible_rect().size
	var libre := v.x - Radio.hueco
	var k := minf(libre / 1080.0, 1.0)
	_todo.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_todo.position = Vector2(Radio.hueco, 0)
	_todo.scale = Vector2.ONE * k
	_todo.size = Vector2(libre, v.y) / k
	_hoja.position = Vector2(-Radio.hueco / k, 0)
	_hoja.size = v / k

## Lo ultimo que se lee.
func _agradecer() -> void:
	_gracias.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gracias.modulate.a = 0.0
	_todo.add_child(_gracias)
	var canciones := ["pier", "stoneman", "olympus", "bones", "eyes", "tired", "endstart"].map(func(id: String) -> String: return Radio.VIDEOS[id][1])
	for q: Array in [ # texto, cuerpo, donde queda el medio de arriba
		["All the music is by", 34, Vector2(-365, -150)], ["Syd Matters", 68, Vector2(-365, -112)], ["Thank you for the songs.", 34, Vector2(-365, -14)],
		["The songs", 34, Vector2(365, -178)], ["\n".join(canciones), 34, Vector2(365, -128)],
		["A small tribute. The songs belong to their authors.", 26, Vector2(0, 292)]]:
		var l := Label.new()
		_letra(l, q[1])
		l.text = q[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(1000, 0)
		l.position = q[2] - Vector2(500, 0)
		_gracias.add_child(l)

func _llenar(c: Control, padre: Node) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _letra(l: Label, cuerpo: int) -> void:
	l.add_theme_font_override("font", Pantalla.LETRA)
	l.add_theme_font_size_override("font_size", cuerpo)
	l.add_theme_color_override("font_color", Pantalla.TINTA)
	l.add_theme_constant_override("line_spacing", 2)
	l.material = Comer.material("letra")
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE

func saltar() -> void: _saltar = true

func _process(dt: float) -> void:
	dt = minf(dt, 0.6)
	while dt > 0.0:
		vivir(minf(dt, 0.1))
		dt -= 0.1

func vivir(dt: float) -> void:
	t += dt
	if _saltar and t < FINAL + 24.0:
		t = FINAL + 24.0
		if musica.playing: musica.seek(minf(t, DURA - 1.0))
	elif musica.playing and DisplayServer.get_name() != "headless":
		var suena := musica.get_playback_position() + AudioServer.get_time_since_last_mix()
		if absf(suena - t) > 0.12: t = maxf(suena, t - dt)
	elif Radio.cual == "endstart": _seguir(dt)
	_acomodar()
	(_tapa.material as ShaderMaterial).set_shader_parameter("fundido", 1.0 - smoothstep(0.0, 2.2, t))
	(_tapa.material as ShaderMaterial).set_shader_parameter("relacion", _tapa.size.x / maxf(_tapa.size.y, 1.0))
	if t < FINAL: _un_panel(dt)
	else: _terminar(dt)

# ---------- lo que se hizo ----------
func _un_panel(_dt: float) -> void:
	var i := int(floorf((t - ENTRA) / CADA))
	_cuadro.visible = i >= 0
	_texto.visible = i >= 0
	if i < 0: return
	var p := _paneles[i]
	var van: Array = p[0]
	var u := t - ENTRA - i * CADA
	var m := _cuadro.material as ShaderMaterial
	var lado := -1.0 if i % 2 == 0 else 1.0
	if i != _i:
		_i = i
		m.set_shader_parameter("foto", p[1])
		_texto.text = p[2]
		_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS if van.size() else SubViewport.UPDATE_DISABLED
	var medio := _todo.size * 0.5
	var sale := smoothstep(CADA - 0.7, CADA, u)
	_cuadro.position = medio + Vector2(lado * 270.0, sin(i * 2.3) * 12.0) - _cuadro.size * 0.5
	_cuadro.rotation = sin(i * 4.1) * 0.035
	_texto.reset_size()
	_texto.position = Vector2(medio.x - lado * 290.0 - _texto.size.x * 0.5, medio.y - _texto.size.y * 0.5 + cos(i * 1.9) * 30.0)
	_texto.position.x = clampf(_texto.position.x, 34.0, _todo.size.x - _texto.size.x - 34.0)
	_texto.visible_ratio = clampf((u - 0.5) / (0.022 * p[2].length()), 0.0, 1.0) # escrito de corrido
	_texto.modulate.a = 1.0 - sale
	var version := floorf(t * Bicho.REDIBUJA)
	m.set_shader_parameter("version", fposmod(version, Bicho.VERSIONES))
	m.set_shader_parameter("aparece", smoothstep(0.0, 0.8, u) * (1.0 - sale))
	m.set_shader_parameter("acerca", u / CADA)
	var es_foto := 1.0
	var vuelve := 0.0
	if van.size():
		var queda: float = CADA - (1.6 if p[1] and (p[3] as String).begins_with("p_") else 0.0) # la foto que salio de ahi
		var dura := Momentos.dura(van)
		var en := u / queda * dura if dura < queda else maxf(dura - queda, 0.0) * 0.5 + u # si sobra, lo del medio
		if (p[3] as String).begins_with("p_"): en = dura - queda + u if dura > queda else u / queda * dura # hasta el disparo
		es_foto = 0.0 if queda == CADA else smoothstep(queda, queda + 0.12, u)
		m.set_shader_parameter("destello", (1.0 - smoothstep(0.0, 0.5, absf(u - queda))) * 0.9 if queda < CADA else 0.0)
		if es_foto < 1.0 and actuar.is_valid():
			var q := Momentos.buscar(van, clampf(en, 0.0, dura))
			actuar.call(q[0], q[1], q[2])
			_cam.global_transform = ojo.global_transform
			_cam.fov = ojo.fov * 0.86 # el cuadrado es mas angosto
			vuelve = lerpf(q[0][7], q[1][7], q[2])
	else: m.set_shader_parameter("destello", 0.0)
	m.set_shader_parameter("es_foto", es_foto)
	m.set_shader_parameter("cinta", vuelve)
	_marco.modulate.a = smoothstep(0.35, 0.9, u) * (1.0 - sale)
	_marco.queue_redraw()

func _enmarcar() -> void: # cuatro trazos apurados que se pasan
	var k := int(t * Bicho.REDIBUJA) % Bicho.VERSIONES
	var s := LADO - 14.0
	for i in 4:
		var a: Vector2 = [Vector2(14, 14), Vector2(s, 14), Vector2(s, s), Vector2(14, s)][i]
		var b: Vector2 = [Vector2(s, 14), Vector2(s, s), Vector2(14, s), Vector2(14, 14)][i]
		var va := (b - a).normalized()
		var p := PackedVector2Array()
		for j in 25: p.append((a - va * (5.0 + (i * 3 + _i) % 6)).lerp(b + va * (6.0 + (i * 5 + _i) % 8), j / 24.0) + va.orthogonal() * 2.0 * sin(j * 0.3 + i + _i))
		_marco.draw_polyline(Bicho._tiembla(p, k + i, 1.5), Pantalla.TINTA, 3.0 + 0.8 * sin(i * 2.0 + k), true)

# ---------- el planeta es uno ----------
func _terminar(dt: float) -> void:
	var u := t - FINAL
	_cuadro.visible = false
	_vista.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_final.visible = true
	var medio := _todo.size * 0.5
	# Se aleja hasta que el planeta es una celula.
	var lejos := smoothstep(18.0, 23.0, u)
	var k := lerpf(1.0, 0.40, lejos) # entero, y con lugar arriba para lo que se lee
	_final.position = medio + Vector2(0, lerpf(108.0, -26.0, lejos))
	_final.scale = Vector2.ONE * k
	_final.modulate.a = smoothstep(0.0, 1.2, u) * (1.0 - smoothstep(21.5, 23.5, u))
	var paso := 74.0 * dt
	_giro += paso / RADIO
	_yo.fase = fposmod(_yo.fase + paso / _yo.scale.x * Bicho.APOYO / Bicho.largo_del_paso(_yo.forma), 1.0)
	if int((_yo.tiempo + dt) * Bicho.REDIBUJA) != _yo._dib: # el planeta gira con cada dibujo, no entre medio: asi nadie patina
		_giro_visto = _giro
	_yo.position = Vector2(0, -RADIO)
	for i in _los_otros.size(): # caminan para el mismo lado, y nunca se alcanzan
		var b := _los_otros[i]
		var g := (i + 1) * TAU / (_los_otros.size() + 1)
		b.position = Vector2(0, -RADIO).rotated(g)
		b.rotation = g
		b.fase = fposmod(_yo.fase + 0.37 * (i + 1), 1.0)
	_final.queue_redraw()
	_bola.rotation = -_giro_visto
	(_bola.material as ShaderMaterial).set_shader_parameter("version", float(int(t * Bicho.REDIBUJA) / 3 % Bicho.VERSIONES))
	_bola.queue_redraw()
	_flores.queue_redraw()
	_celula.position = _final.position
	_celula.scale = Vector2.ONE * lerpf(RADIO * k / 37.0, 1.45, smoothstep(22.5, 24.0, u))
	_celula.modulate.a = smoothstep(20.5, 22.5, u)
	var dice := "" if u < 0.6 else "You are the planet.\nThe planet is you." if u < 8.6 else "What you give it goes all the way around\nand comes back to you." if u < 18.0 else ""
	if dice != "" and _texto.text != dice: _texto.text = dice
	var desde := 0.6 if u < 8.6 else 8.6
	_texto.visible = u < 18.0
	_texto.visible_ratio = clampf((u - desde - 0.3) / (0.028 * maxf(_texto.text.length(), 1.0)), 0.0, 1.0) if dice != "" else 0.0
	_texto.modulate.a = 1.0 - (smoothstep(7.9, 8.6, u) if u < 8.6 else smoothstep(17.0, 18.0, u))
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto.reset_size()
	_texto.position = Vector2(medio.x - _texto.size.x * 0.5, 26.0)
	_fin.position = medio + Vector2(-250.0, -262.0)
	_fin.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fin.modulate.a = smoothstep(24.0, 25.5, u)
	_gracias.position = medio
	_gracias.modulate.a = smoothstep(25.5, 27.5, u)
	if u > 24.0 and not _listo:
		_listo = true
		termino.emit()
	if u > 25.2 + (0.0 if _saltar else 1.6) and not _boton.visible:
		_boton.visible = true
		Lapiz.mudo = true
		_boton.grab_focus()
		Lapiz.mudo = false
	if _boton.visible:
		_boton.position = medio + Vector2(-_boton.custom_minimum_size.x * 0.5, 108.0)
		_boton.modulate.a = move_toward(_boton.modulate.a, 1.0, dt / 1.2)

func _planeta() -> void: # del color de quien se va, con un charco de cada lugar
	var k := int(t * Bicho.REDIBUJA) % Bicho.VERSIONES
	var borde := PackedVector2Array()
	for i in 73: borde.append(Vector2.from_angle(i * TAU / 72.0) * (RADIO + 2.0 * sin(i * 0.52)))
	var tono: Array = Bicho.TONOS[_yo.tono % Bicho.TONOS.size()]
	_bola.draw_colored_polygon(borde.slice(0, 72), Bicho.HOJA)
	var agua := PackedVector2Array()
	for q: Vector2 in Bicho._tiembla(borde.slice(0, 72), k * 3 + 1, 3.0): agua.append(q * 0.975 + Vector2(-3, 3).rotated(_giro_visto))
	_bola.draw_colored_polygon(agua, tono[0])
	for i in 6:
		var medio := Vector2.from_angle(i * TAU / 6.0 + 0.3) * RADIO * (0.60 + 0.06 * sin(i * 2.6))
		for capa in 3: # cada mano de agua, mas chica y mas cargada
			var charco := PackedVector2Array()
			for j in 40:
				var g := j * TAU / 40.0
				var r := RADIO * (0.36 - capa * 0.075) * (1.0 + 0.16 * sin(g * 2.0 + i * 1.7) + 0.10 * sin(g * 3.0 - i + capa) + 0.05 * sin(g * 7.0 + i * 2.0))
				charco.append((medio + Vector2.from_angle(g) * r).limit_length(RADIO * 0.955))
			_bola.draw_colored_polygon(charco, Color(Album.TONOS[i], 0.34))
	_bola.draw_polyline(Bicho._tiembla(borde, k, 1.9), Pantalla.TINTA, 4.0, true)
	_bola.draw_polyline(Bicho._tiembla(borde.slice(8, 50), k + 2, 3.2), Color(Pantalla.TINTA, 0.7), 1.8, true)

## Lo que se da: sale de la mano, da toda la vuelta y vuelve. Una pincelada sola.
func _dar(donde: Node2D) -> void:
	var u := (t - FINAL - 9.2) / 7.4
	if u <= 0.0 or u >= 1.0: return
	var k := int(t * Bicho.REDIBUJA) % Bicho.VERSIONES
	var antes := Vector2.INF
	for j in 46:
		var v := smoothstep(0.0, 1.0, u - j * 0.0055)
		if v <= 0.0: break
		var p := Vector2(0, -(RADIO + 46.0 + 58.0 * sin(PI * v))).rotated(TAU * v + 0.10)
		var f := 1.0 - j / 46.0
		if antes != Vector2.INF: donde.draw_line(antes, p, Color(Pantalla.MANDARINA, 0.62 * f), 19.0 * f + 2.0 * sin(k * 2.0 + j * 0.7), true)
		else: donde.draw_circle(p, 9.5 + 0.8 * sin(k * 2.0), Color(Pantalla.MANDARINA, 0.9), true, -1.0, true)
		antes = p

## Lo que crece, girando: las mismas laminas del valle.
func _crecer() -> void:
	for i in 26:
		var g := i * TAU / 26.0 - _giro_visto + sin(i * 5.1) * 0.05
		var alto := 58.0 + 30.0 * absf(sin(i * 2.3))
		var q: Array = [[1, Valle.LAVANDA], [0, Mundo.HELECHO], [1, Valle.MARGARITAS], [0, Mundo.JUNCOS], [1, Valle.PENACHO], [0, Mundo.MATA], [1, Valle.CORAL]][i * 3 % 7]
		_planta(q, g, alto, Color.from_hsv(fposmod(0.62 + 0.42 * sin(i * 2.3), 1.0), 0.34, 0.93))

func _planta(q: Array, g: float, alto: float, c: Color) -> void:
	_flores.draw_set_transform(Vector2(0, -RADIO + 6.0).rotated(g), g + 0.05 * sin(t * 1.5 + g * 3.0))
	var celda: int = q[1]
	_flores.draw_texture_rect_region(_plantas[q[0]], Rect2(-alto * 0.5, -alto, alto, alto), Rect2(celda % 4 * 512, celda / 4 * 512, 512, 512), c)
	_flores.draw_set_transform(Vector2.ZERO)
