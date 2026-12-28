class_name Bolsillo
extends CanvasLayer
## Un casete recien levantado: el Walkman sale del bolsillo, el casete entra y se vuelve a guardar. Para usarlo esta estuche.gd.

const SALE := 0.45
var alto := false # la camara esta levantada: se guarda enseguida
var marcha := 0.0
var walkman := Walkman.new()
var _vista := TextureRect.new()
var _mano := SubViewport.new() # su propio mundo, como la camara
var _t := 0.0
var _fin := -1.0 # cuando se guarda; negativo = guardado
var _tecla := 0.0
var _pista := Control.new() # la letra que lo saca, hasta que se lo saque una vez
var _letra := ""
var _calienta := 3

func _ready() -> void:
	layer = 2
	_mano.own_world_3d = true
	_mano.transparent_bg = true
	_mano.msaa_3d = Viewport.MSAA_4X
	add_child(_mano)
	var ojo := Camera3D.new()
	ojo.fov = 50.0
	ojo.near = 0.02
	ojo.far = 20.0
	_mano.add_child(ojo)
	ojo.current = true
	_mano.add_child(walkman)
	walkman.cargar(Musica.casete if Musica.casete != "" else "stoneman")
	walkman.position = Vector3(0, 0, -4)
	_vista.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vista.texture = _mano.get_texture()
	_vista.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_vista.material = m
	_vista.self_modulate = Color(0, 0, 0, 0)
	add_child(_vista)
	_pista.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pista.draw.connect(_dibujar_pista)
	add_child(_pista)
	_mano.render_target_update_mode = SubViewport.UPDATE_ONCE # una vez de entrada: que el primer uso no se trabe

## letra = la tecla que lo saca, si todavia no la conoce.
func sacar(id: String, letra := "") -> void:
	walkman.cargar(id)
	_t = 0.0
	_letra = letra
	_tecla = Musica.TECLA_NUEVA + 0.07
	_fin = _tecla + (1.9 if letra == "" else 3.4)

func guardar() -> void:
	_fin = -1.0
	_vista.visible = false
	_pista.visible = false

func se_ve() -> bool: return _fin >= 0.0

static func _entre(a: float, b: float, t: float) -> float: return smoothstep(a, b, t)

func _process(dt: float) -> void:
	if _fin >= 0.0:
		_t += dt
		if alto and _t < _fin and _t > 0.1: _t = _fin
		if _t > _fin + 0.6: _fin = -1.0
	_vista.visible = _fin >= 0.0
	_pista.visible = _vista.visible and _letra != ""
	if _fin < 0.0:
		if _calienta > 0: _calienta -= 1
		else: _mano.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	_mano.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vista.self_modulate = Color.WHITE
	var t := Vector2(get_viewport().get_texture().get_size())
	if t.y > 1200.0: t *= 1200.0 / t.y
	if _mano.size != Vector2i(t): _mano.size = Vector2i(t)
	var ancho := tan(deg_to_rad(25.0)) * t.x / maxf(t.y, 1.0)
	var k := 1.0 - pow(1.0 - clampf(_t / SALE, 0.0, 1.0), 3.0)
	k *= 1.0 - pow(clampf((_t - _fin) / 0.6, 0.0, 1.0), 2.0)
	var arriba := Vector3(maxf(ancho * 3.3 - 1.25, 0.0), -0.62, -3.3)
	walkman.position = arriba + Vector3(0.25, -2.4, 0.3) * (1.0 - k) + Vector3(0, sin(_t * 1.7) * 0.012, 0)
	walkman.rotation = Vector3(-0.16 + 0.5 * (1.0 - k), -0.30 + sin(_t * 1.1) * 0.02, 0.05 - 0.25 * (1.0 - k))
	var entra := Musica.TAPA + 0.02
	walkman.mete = _entre(entra - 0.25, entra + 0.36, _t)
	walkman.abre = _entre(0.10, 0.40, _t) * (1.0 - _entre(entra + 0.62, entra + 0.97, _t))
	walkman.aprieta = _entre(_tecla - 0.10, _tecla, _t) * (1.0 - _entre(_tecla + 0.10, _tecla + 0.24, _t))
	walkman.position.y -= 0.02 * walkman.aprieta
	walkman.vivir(dt, marcha)
	if _pista.visible: _pista.queue_redraw()

## La letra en un redondel, al lado del Walkman.
func _dibujar_pista() -> void:
	var a := _entre(_tecla + 0.2, _tecla + 0.6, _t) * (1.0 - _entre(_fin - 0.1, _fin + 0.2, _t))
	if a <= 0.0: return
	var ojo := _mano.get_camera_3d()
	var p := ojo.unproject_position(Mundo.doblar(walkman.global_transform * Vector3(-0.66, 0.30, 0), ojo.global_position)) * _pista.size / Vector2(_mano.size)
	Pantalla.tecla(_pista, p - Vector2(22, 0), _letra, a)
