class_name Estuche
extends Control
## El Walkman en la mano, con los casetes al lado: se gira para mirarlo, se aprietan sus teclas y se elige que casete va adentro.

signal volver
signal cerrado

const LEJOS := 4.2
const FRENTE := Vector3(0.10, -0.20, 0.02) # como se lo tiene cuando nadie lo gira
const SALE := 0.42 # segundos
# El cambio de casete: [empieza, termina].
const ABRE := [0.05, 0.32]
const AFUERA := [0.22, 0.50]
const VUELVE := [0.50, 0.92]
const VIENE := [0.42, 0.92]
const ADENTRO := [0.92, 1.24]
const CIERRA := [1.28, 1.56]
const APRIETA := 1.78
const PERILLA := 3 # despues de las tres teclas
const CASETE := 4 # el que esta puesto: tocarlo lo da vuelta
# Darlo vuelta: sale, gira y vuelve a entrar; la cinta no para de sonar.
const V_SALE := [0.12, 0.45]
const V_GIRA := [0.45, 0.85]
const V_ENTRA := [0.85, 1.16]
const V_CIERRA := [1.16, 1.42]

var musica: Musica
var walkman := Walkman.new()
var _mano := SubViewport.new()
var _ojo := Camera3D.new()
var _velo := ColorRect.new()
var _vista := TextureRect.new()
var _encima := Control.new() # los botones y las letras
var _back := Piezas.Pie.new("Back", 44)
var _cosas := {} # id -> Cinta suelta
var _botones := {} # id o numero de tecla -> Boton
var _bocetos := {} # id -> dibujo de lo que falta
var _u := 0.0 # 0 = guardado, 1 = en la mano
var _va := 0
var _giro := Vector2.ZERO # lo que se lo giro: x = de costado, y = arriba y abajo
var _impulso := Vector2.ZERO
var _agarrado := false
var _cerca := 0.0
var _acerca := 0.0
var _t := -1.0 # el cambio de casete; negativo = quieto
var _sale := ""
var _entra := ""
var _golpe := -1.0 # hace cuanto se apreto una tecla
var _v := -1.0 # dando vuelta el casete; negativo = quieto
var _girado := false # ya se cambio de lado
var _reloj := 0.0
var _asoma := {} # id -> cuanto se adelanta lo elegido

func _ready() -> void:
	_velo.color = Color(Pantalla.PAPEL, 0.66) # como un papel de calcar encima del mundo
	_lleno(_velo)
	_mano.own_world_3d = true
	_mano.transparent_bg = true
	_mano.msaa_3d = Viewport.MSAA_4X
	add_child(_mano)
	_ojo.fov = 30.0
	_ojo.near = 0.05
	_ojo.far = 20.0
	_mano.add_child(_ojo)
	_ojo.current = true
	_mano.add_child(walkman)
	walkman.sube = 0.84
	_vista.texture = _mano.get_texture()
	_vista.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_vista.material = m
	_lleno(_vista)
	_lleno(_encima)
	_encima.draw.connect(_letras)
	_back.pressed.connect(func() -> void: volver.emit())
	add_child(_back)
	visible = false
	set_process(false)

func _lleno(c: Control) -> void:
	add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE

# ---------- sacarlo y guardarlo ----------
func abrir() -> void:
	_terminar()
	_u = 0.0 if not visible else _u
	_va = 1
	_giro = Vector2.ZERO
	_impulso = Vector2.ZERO
	_cerca = 0.0
	_acerca = 0.0
	_agarrado = false
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_armar()
	set_process(true)
	_mano.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_process(0.0)
	_enfocar()

func cerrar() -> void:
	if not visible or _va < 0: return
	_va = -1
	_acabar_vuelta()
	_agarrado = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE # lo de abajo ya contesta mientras se guarda
	_back.visible = false
	_soltar_botones()

func _soltar_botones() -> void:
	for b: Control in _botones.values(): b.queue_free()
	_botones.clear()

func _armar() -> void:
	_soltar_botones()
	for c: Node in _cosas.values() + _bocetos.values(): c.queue_free()
	_cosas.clear()
	_bocetos.clear()
	_asoma.clear()
	walkman.cargar(Musica.casete)
	for f: Array in Musica.LISTA:
		var id: String = f[0]
		if not Musica.tiene(id):
			var t := TextureRect.new()
			t.texture = Cinta.dibujo(id)
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			t.mouse_filter = Control.MOUSE_FILTER_IGNORE
			t.material = Libro._material("boceto")
			_encima.add_child(t)
			_bocetos[id] = t
			continue
		var c := Cinta.new(id)
		_mano.add_child(c)
		_cosas[id] = c
		_asoma[id] = 0.0
		_boton(id, elegir.bind(id))
	if walkman.tiene() != "": _controles()
	_back.visible = true
	move_child(_back, -1)

func _boton(que: Variant, hace: Callable) -> void:
	var b := Boton.new()
	b.redondo = que is int and que != CASETE
	b.pressed.connect(hace)
	_encima.add_child(b)
	_botones[que] = b

func _controles() -> void:
	for i in 3: _boton(i, apretar.bind(i))
	_boton(CASETE, dar_vuelta)
	_boton(PERILLA, func() -> void: pass)
	var b: Boton = _botones[PERILLA]
	b.lleno = Musica.volumen
	b.gui_input.connect(_perilla)

## Arrastrar para arriba o a la derecha sube; tambien la rueda y las flechas de los costados.
func _perilla(e: InputEvent) -> void:
	var b: Boton = _botones[PERILLA]
	var sube := 0.0
	if e is InputEventMouseMotion:
		if e.button_mask & MOUSE_BUTTON_MASK_LEFT and b.button_pressed: sube = (e.relative.x - e.relative.y) / 260.0 * 720.0 / maxf(size.y, 1.0)
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		sube = 0.06 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -0.06
	elif e.is_action_pressed("ui_right", true): sube = 0.06
	elif e.is_action_pressed("ui_left", true): sube = -0.06
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed: Musica.guardar()
	if sube == 0.0: return
	musica.poner_volumen(Musica.volumen + sube)
	b.lleno = Musica.volumen
	b.queue_redraw()
	b.accept_event()
	if not e is InputEventMouseMotion: Musica.guardar()

func _enfocar() -> void:
	var va: Variant = 1 if Musica.sonando != "" else 0
	if walkman.tiene() == "" and _cosas.size(): va = _cosas.keys()[0]
	(_botones[va] if _botones.has(va) else _back).grab_focus()

# ---------- usarlo ----------
func elegir(id: String) -> void:
	_terminar()
	if id == walkman.tiene(): return
	_sale = walkman.tiene()
	_entra = id
	_t = 0.0 if _sale != "" else 0.18
	_agarrado = false
	musica.poner(id, ADENTRO[1] - 0.10 - _t, APRIETA - _t)
	if not _botones.has(0): _controles()
	_botones[0].grab_focus()

## Saca el casete, lo da vuelta y lo vuelve a poner: del lado A al B y al reves.
func dar_vuelta() -> void:
	if _v >= 0.0 or _t >= 0.0 and _t < CIERRA[1] or not Musica.hay_b(walkman.tiene()): return
	_terminar()
	_v = 0.0
	_girado = false
	_golpe = -1.0
	_agarrado = false
	musica._golpe("salta", -16.0)

func _girar_casete() -> void:
	if _girado: return
	_girado = true
	musica.dar_vuelta(walkman.tiene())
	walkman.marcar()

func _acabar_vuelta() -> void:
	if _v < 0.0: return
	_girar_casete()
	_v = -1.0
	walkman.vuelta = 0.0
	walkman.mete = 1.0
	walkman.abre = 0.0

## Lo que falte del cambio, de una vez.
func _terminar() -> void:
	_acabar_vuelta()
	if _t < 0.0: return
	walkman.cargar(_entra)
	walkman.mete = 1.0
	walkman.abre = 0.0
	walkman.aprieta = 0.0
	_t = -1.0

func apretar(i: int) -> void:
	if _v >= 0.0 or _t >= 0.0 and _t < CIERRA[1]: return # la tapa esta abierta
	_terminar()
	walkman.cual = i
	_golpe = 0.0
	match i:
		0:
			if Musica.sonando == "": musica.poner(walkman.tiene(), -1.0, 0.06)
			else: musica._golpe("tecla", -16.0)
		1:
			if Musica.sonando != "": musica.parar(0.06)
			else: musica._golpe("tecla", -16.0)
		2: musica.rebobinar()

func _gui_input(e: InputEvent) -> void:
	if _va < 0 or _t >= 0.0 or _v >= 0.0: return
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT: _agarrado = e.pressed and e.position.x > Radio.hueco + (size.x - Radio.hueco) * 0.42
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP: _cerca = minf(_cerca + 0.2, 1.0)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN: _cerca = maxf(_cerca - 0.2, 0.0)
	elif e is InputEventMouseMotion and _agarrado:
		_impulso = e.relative * 0.0075 * 720.0 / maxf(size.y, 1.0)
		_girar(_impulso)

func _girar(r: Vector2) -> void:
	_giro.x += r.x
	_giro.y = clampf(_giro.y + r.y, -1.1, 1.1)

# ---------- cada cuadro ----------
static func _entre(q: Array, t: float) -> float: return smoothstep(q[0], q[1], t)

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	_reloj += dt
	_u = clampf(_u + dt * (1.0 / SALE if _va > 0 else -1.0 / 0.30), 0.0, 1.0)
	if _va < 0 and _u <= 0.0:
		visible = false
		_va = 0
		_mano.render_target_update_mode = SubViewport.UPDATE_DISABLED
		set_process(false)
		cerrado.emit()
		return
	var t := Vector2(get_viewport().get_texture().get_size())
	if t.y > 1200.0: t *= 1200.0 / t.y
	if _mano.size != Vector2i(t): _mano.size = Vector2i(t)
	var k := 1.0 - pow(1.0 - _u, 3.0)
	_velo.modulate.a = k
	_encima.modulate.a = smoothstep(0.5, 1.0, _u)
	_ojo.position.z = maxf(1.70 / ((size.x - Radio.hueco) / maxf(size.y, 1.0)) - 1.0, 0.0) * LEJOS # en una pantalla angosta, mas atras
	_ojo.h_offset = -Radio.hueco / maxf(size.y, 1.0) * tan(deg_to_rad(_ojo.fov * 0.5)) * (LEJOS + _ojo.position.z) # y al costado del reproductor
	_posar_walkman(dt, k)
	_posar_cosas(dt, k)
	_posar_botones()
	_back.position = Vector2(Radio.hueco + (size.x - Radio.hueco) * 0.43 - _back.size.x * 0.5, size.y - _back.size.y - 26.0) # lejos del cable
	_back.modulate.a = _encima.modulate.a
	_encima.queue_redraw()

func _posar_walkman(dt: float, k: float) -> void:
	if _t >= 0.0:
		_t += dt
		if _t > AFUERA[1] and walkman.tiene() == _sale: walkman.cargar("")
		if _t > VIENE[1] and walkman.tiene() == "": walkman.cargar(_entra)
		walkman.mete = _entre(ADENTRO, _t) if walkman.tiene() == _entra else 1.0 - _entre(AFUERA, _t)
		walkman.abre = _entre(ABRE, _t) * (1.0 - _entre(CIERRA, _t))
		walkman.cual = 0
		walkman.aprieta = _entre([APRIETA - 0.10, APRIETA], _t) * (1.0 - _entre([APRIETA + 0.10, APRIETA + 0.24], _t))
		if _t > APRIETA + 0.25: _terminar()
	elif _v >= 0.0:
		_v += dt
		walkman.abre = _entre(ABRE, _v) * (1.0 - _entre(V_CIERRA, _v))
		walkman.mete = 1.0 - _entre(V_SALE, _v) * (1.0 - _entre(V_ENTRA, _v))
		var g := _entre(V_GIRA, _v)
		if g >= 0.5: _girar_casete() # de canto no se ve: ahi cambia de cara
		walkman.vuelta = PI * (g if g < 0.5 else g - 1.0)
		if _v > V_CIERRA[1]: _acabar_vuelta()
	elif _golpe >= 0.0:
		_golpe += dt
		walkman.aprieta = _entre([0.0, 0.06], _golpe) * (1.0 - _entre([0.14, 0.28], _golpe))
		if _golpe > 0.3: _golpe = -1.0
	walkman.puesta = Musica.sonando != "" and _t < 0.0
	if not _agarrado: # sigue un poco solo; con un casete en camino, vuelve a mirar al frente
		_girar(_impulso)
		_impulso *= exp(-5.0 * dt)
		if _t >= 0.0 or _v >= 0.0 or _golpe >= 0.0:
			_impulso = Vector2.ZERO
			_giro.x = wrapf(_giro.x, -PI, PI)
			_giro = _giro.lerp(Vector2.ZERO, 1.0 - exp(-9.0 * dt))
			if _t >= 0.0 or _v >= 0.0: _cerca = 0.0
	elif dt > 0.0: _impulso *= exp(-20.0 * dt)
	_acerca = lerpf(_acerca, _cerca, 1.0 - exp(-8.0 * dt))
	var en := Vector3(0.80, -0.04, -LEJOS).lerp(Vector3(0.42, 0.0, -LEJOS + 1.35), _acerca)
	walkman.position = en + Vector3(0.3, -2.6, 0.4) * (1.0 - k) + Vector3(0, sin(_reloj * 1.7) * 0.010 - 0.015 * walkman.aprieta, 0)
	walkman.basis = Basis(Vector3.RIGHT, FRENTE.x + _giro.y + 0.5 * (1.0 - k)) * Basis(Vector3.UP, FRENTE.y + _giro.x + sin(_reloj * 1.1) * 0.015) * Basis(Vector3.BACK, FRENTE.z - 0.25 * (1.0 - k))
	walkman.vivir(dt, musica.carretes())

## Donde descansa cada casete: tres en una pila y dos en la otra, a la izquierda.
func _estante(id: String) -> Transform3D:
	var i := Musica.LISTA.find(Musica.fila(id))
	var ladea := sin(i * 2.4 + 0.6)
	var col := i / 3
	return Transform3D(Basis.from_euler(Vector3(-0.05, 0.18, 0.045 * ladea)).scaled(Vector3.ONE * 0.66), Vector3(-1.42 + 0.76 * col + 0.02 * ladea, 0.60 - (i % 3) * 0.56 - 0.28 * col, -LEJOS))

func _posar_cosas(dt: float, k: float) -> void:
	for id: String in _cosas:
		var c: Cinta = _cosas[id]
		var b: Boton = _botones.get(id)
		_asoma[id] = lerpf(_asoma[id], 1.0 if b and b.has_focus() else 0.0, 1.0 - exp(-14.0 * dt))
		var en := _estante(id)
		en.origin += Vector3(0.03, 0.0, 0.22) * _asoma[id] + Vector3(-0.6, -2.2, 0) * (1.0 - k)
		var viaja := 0.0 # 1 = en la boca del Walkman
		if _t >= 0.0: viaja = _entre(VIENE, _t) if id == _entra else 1.0 - _entre(VUELVE, _t) if id == _sale else 0.0
		if viaja > 0.0:
			en = en.interpolate_with(walkman.transform * walkman.lugar(0.0), viaja)
			en.origin += Vector3(0, 0.16, 0.30) * sin(viaja * PI)
		c.transform = en
		c.visible = walkman.tiene() != id

func _en_pantalla(p: Vector3) -> Vector2:
	return _ojo.unproject_position(Mundo.doblar(p, _ojo.global_position)) * size / Vector2(_mano.size)

func _marco(t: Transform3D, m: Vector2, z: float) -> Rect2:
	var r := Rect2(_en_pantalla(t * Vector3(-m.x, -m.y, z)), Vector2.ZERO)
	for q: Vector2 in [Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: r = r.expand(_en_pantalla(t * Vector3(m.x * q.x, m.y * q.y, z)))
	return r

func _posar_botones() -> void:
	var m := Vector2(0.5, 0.5 * Cinta.ALTO)
	for id: String in _bocetos:
		var c: TextureRect = _bocetos[id]
		var r := _marco(_estante(id), m * 0.96, 0.0)
		c.position = r.position
		c.size = r.size
	for que: Variant in _botones:
		var b: Boton = _botones[que]
		var r := Rect2()
		if que is int and que == CASETE:
			r = _marco(walkman.global_transform * walkman.lugar(1.0), m * 0.94, 0.07)
			b.visible = walkman.basis.z.z > 0.25 and _v < 0.0 and _t < 0.0 and Musica.hay_b(walkman.tiene())
		elif que is int:
			if que == PERILLA: r = _marco(walkman.global_transform * Transform3D(Basis(), walkman.perilla.position), Vector2(0.060, 0.060), 0.03)
			else: r = _marco(walkman.global_transform * walkman.tecla(que).transform, Vector2(0.085, 0.05), 0.08)
			b.visible = walkman.basis.z.z > 0.25 # dado vuelta no hay teclas que apretar
			b.modulate.a = 1.0 if _t < 0.0 else _entre(CIERRA, _t) # los casetes pasan por delante
		else:
			r = _marco(_cosas[que].global_transform, m, 0.05)
			b.visible = _cosas[que].visible and (_t < 0.0 or que != _entra and que != _sale)
		if not b.visible and b.has_focus() and _back.visible: _back.grab_focus()
		if Tactil.hay and que is int and que != CASETE: r = r.grow(14.0) # lo chico, para un dedo
		b.position = r.position
		b.size = r.size

func _letras() -> void:
	var cual := _entra if _t >= 0.0 else walkman.tiene()
	var donde := Vector2(_en_pantalla(Vector3(0.80, 0, -LEJOS)).x, size.y * 0.935)
	_decir(Musica.fila(cual)[1] + (", side B" if Musica.en_b(cual) else ", side A" if Musica.hay_b(cual) else "") if cual != "" else "Pick a tape" if _cosas.size() else "No tapes yet", donde, 50, 1.0 - _acerca)

func _decir(t: String, p: Vector2, cuerpo: int, a := 1.0) -> void:
	var w := Pantalla.LETRA.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, cuerpo).x
	p.x -= w * 0.5
	_encima.draw_string_outline(Pantalla.LETRA, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, cuerpo, 16, Color(Pantalla.PAPEL, 0.92 * a))
	_encima.draw_string(Pantalla.LETRA, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, cuerpo, Color(Pantalla.TINTA, a))

## Invisible, encima de la cosa de verdad: solo una linea a mano cuando esta elegida.
class Boton extends Piezas.Tocable:
	var redondo := false
	var lleno := -1.0 # la perilla: cuanto volumen, dibujado alrededor
	func _init() -> void:
		super("", 32)
		lapiz = false # suenan las teclas de verdad
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		resized.connect(queue_redraw)
	func _draw() -> void:
		if not has_focus(): return
		if lleno >= 0.0:
			_volumen()
			return
		var m := size * 0.5 + (Vector2(5, 6) if redondo else Vector2(9, 9))
		var pts := PackedVector2Array()
		for i in 49:
			var g := i * TAU / 47.0 - 2.0
			var e := 0.55 if redondo else 0.22 # casi un rectangulo, dibujado de un trazo
			pts.append(size * 0.5 + Vector2(signf(cos(g)) * pow(absf(cos(g)), e) * (m.x + sin(g * 3.0) * 1.4), signf(sin(g)) * pow(absf(sin(g)), e) * (m.y + sin(g * 2.0 + 1.0) * 1.4)))
		draw_polyline(pts, Color(Pantalla.PAPEL, 0.95), 7.0, true)
		draw_polyline(pts, Pantalla.MANDARINA, 3.5, true)
	func _volumen() -> void:
		var arco := func(hasta: float) -> PackedVector2Array:
			var pts := PackedVector2Array()
			for i in 41:
				var g := -PI * 0.5 + lerpf(-2.4, 2.4, hasta * i / 40.0)
				pts.append(size * 0.5 + Vector2.from_angle(g) * (size.x * 0.5 + 10.0 + sin(g * 3.0) * 0.8))
			return pts
		draw_polyline(arco.call(1.0), Color(Pantalla.PAPEL, 0.95), 9.0, true)
		draw_polyline(arco.call(1.0), Color(Pantalla.TINTA, 0.45), 2.0, true)
		if lleno > 0.01: draw_polyline(arco.call(lleno), Pantalla.MANDARINA, 5.0, true)
