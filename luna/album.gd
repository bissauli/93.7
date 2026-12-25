class_name Album
extends Cuaderno
## El cuaderno de fotos de Explorar: una hoja por zona, con el lapiz de lo que falta, y al final el rollo entero.

const LUGAR := [[Vector2(190, 236), -0.06], [Vector2(478, 214), 0.05], [Vector2(352, 494), -0.035], [Vector2(806, 330), 0.06], [Vector2(1090, 292), -0.05]]
const TONOS := [Color(0.79, 0.70, 0.89), Color(0.98, 0.74, 0.64), Color(0.94, 0.78, 0.42), Color(0.88, 0.46, 0.33), Color(0.72, 0.73, 0.78), Color(0.58, 0.82, 0.52), Color(0.68, 0.85, 0.94), Color(0.97, 0.93, 0.84)]
const POR_HOJA := 8

var _rollo := PackedStringArray()

func mostrar() -> void:
	uno = ""
	_rollo = Fotos.rollo()
	par = clampi(par, 0, _hojas() - 1)
	_armar()

func _hojas() -> int:
	return Fotos.HOJAS.size() + maxi(ceili(_rollo.size() / float(POR_HOJA)), 1)

func _mirar(que: String) -> void:
	uno = que
	_armar()

## Lo que hay para mirar de cerca en orden: las encontradas de esta hoja, o el rollo.
func _orden() -> Array:
	if par >= Fotos.HOJAS.size(): return Array(_rollo)
	return Fotos.LISTA.map(func(f: Array) -> String: return f[0]).filter(func(id: String) -> bool: return Fotos.tiene(id))

func _vecino(cuanto: int) -> String:
	var o := _orden()
	var i := o.find(uno) + cuanto
	return o[i] if i >= 0 and i < o.size() else ""

func _pasar(cuanto: int) -> void:
	if uno == "":
		par = clampi(par + cuanto, 0, _hojas() - 1)
	else:
		uno = _vecino(cuanto)
		var f := Fotos.fila(uno)
		par = f[2] if f.size() else Fotos.HOJAS.size() + _rollo.find(uno) / POR_HOJA
	_armar("", cuanto)

func _armar(foco := "", paso := 0) -> void:
	for h in _mesa.get_children():
		_mesa.remove_child(h)
		h.queue_free()
	(_fondo.material as ShaderMaterial).set_shader_parameter("par", 0.0 if par % 2 == 0 else 1.0)
	var elegida: Control = null
	var en_rollo := par >= Fotos.HOJAS.size()
	for i in Fotos.HOJAS.size() + 1:
		var t := Lengueta.new(TONOS[i], i == mini(par, Fotos.HOJAS.size()))
		t.position = Vector2(112 + i * 62, -4)
		t.pressed.connect(func() -> void:
			par = i
			uno = ""
			_armar())
		_mesa.add_child(t)
	if uno == "" and not en_rollo:
		var ids := Fotos.de_hoja(par)
		for i in ids.size():
			var id := ids[i]
			var si := Fotos.tiene(id)
			var p := Polaroid.new(id, si, 196.0, Fotos.textura(Fotos.archivo(id)) if si else Fotos.vista(id), Fotos.fila(id)[1])
			p.position = LUGAR[i][0] - p.size * 0.5
			p.rotation = LUGAR[i][1]
			if si: p.pressed.connect(_mirar.bind(id))
			_mesa.add_child(p)
			if id == foco or elegida == null and si: elegida = p
		_escribir(Fotos.HOJAS[par], Vector2(700, 40), 46)
		_escribir("%d of %d" % [Fotos.cuantas(), Fotos.LISTA.size()], Vector2(42, 646), 38)
	elif uno == "":
		_escribir("Every photo", Vector2(700, 40), 46)
		var desde := (par - Fotos.HOJAS.size()) * POR_HOJA
		for i in POR_HOJA:
			if desde + i >= _rollo.size(): break
			var cual := _rollo[desde + i]
			var p := Polaroid.new(cual, true, 176.0, Fotos.textura(cual), " ")
			p.position = Vector2(150 + (i % 4) * 292 + (40 if i % 4 > 1 else 0), 212 + (i / 4) * 262 + (i % 2) * 14) - p.size * 0.5
			p.rotation = sin((desde + i) * 2.3) * 0.06
			p.pressed.connect(_mirar.bind(cual))
			_mesa.add_child(p)
			if cual == foco or elegida == null: elegida = p
		_escribir("%d photos" % _rollo.size() if _rollo.size() != 1 else "1 photo", Vector2(42, 646), 38)
	else:
		var f := Fotos.fila(uno)
		var p := Polaroid.new(uno, true, 440.0, Fotos.textura(Fotos.archivo(uno) if f.size() else uno), " ")
		p.titulo = false
		p.position = Vector2(318, 372) - p.size * 0.5
		p.rotation = -0.035
		p.focus_mode = Control.FOCUS_NONE
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mesa.add_child(p)
		if f.size():
			_escribir(Fotos.HOJAS[f[2]], Vector2(730, 175), 36, Color(Piezas.TINTA, 0.6))
			_escribir(f[1], Vector2(728, 215), 50)
			_escribir(f[3], Vector2(740, 330), 38, Color(0.43, 0.14, 0.33))
	var pie := HBoxContainer.new()
	pie.add_theme_constant_override("separation", 16)
	var tira := Tira.new()
	_mesa.add_child(tira)
	_mesa.add_child(pie)
	if not OS.has_feature("web") and en_rollo and _rollo.size():
		_pie(pie, "Open folder", func() -> void: OS.shell_open(ProjectSettings.globalize_path(Fotos.carpeta)), true)
	var antes := _pie(pie, "Previous", _pasar.bind(-1), par > 0 if uno == "" else _vecino(-1) != "")
	var despues := _pie(pie, "Next", _pasar.bind(1), par < _hojas() - 1 if uno == "" else _vecino(1) != "")
	var atras := _pie(pie, "Back", func() -> void: volver.emit(), true)
	pie.position = Vector2(1250 - pie.get_combined_minimum_size().x, 652)
	tira.position = pie.position - Vector2(34, 0)
	tira.size = Vector2(1400, 80)
	if paso < 0 and not antes.disabled: elegida = antes
	elif paso > 0 and not despues.disabled: elegida = despues
	(elegida if elegida else atras).grab_focus()

## Una cinta de color por zona.
class Lengueta extends Piezas.Tocable:
	var tono: Color
	var activa := false
	func _init(c: Color, a: bool) -> void:
		super("", 30)
		tono = c
		activa = a
		size = Vector2(50, 60 if a else 42)
	func _draw() -> void:
		var pts := PackedVector2Array([Vector2(2, 0), Vector2(size.x - 2, 0), Vector2(size.x - 3, size.y), Vector2(size.x * 0.5, size.y - 11), Vector2(3, size.y - 1)])
		draw_colored_polygon(pts, tono)
		pts.append(pts[0])
		draw_polyline(pts, Piezas.ROJO if has_focus() else Color(Piezas.TINTA, 0.8 if activa else 0.4), 2.6 if has_focus() else 1.6, true)
