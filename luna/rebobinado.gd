class_name Rebobinado
extends CanvasLayer
## Lo que se ve al volver atras: la cinta sobre la pantalla y el medidor, una espiral de tiza (tiza.gdshader).
## La espiral es el tiempo que queda para volver: una mariposa la desanda mientras se sostiene, y crece sola despues.

const ESQUINA := Vector2(14, 14)
const LADO := 264.0
const ESQUINA_DEDOS := Vector2(278, 14) # al lado de la brujula
const DURA := 1.6 # segundos que sigue despues de soltar

var _capa := ColorRect.new()
var _dibujo := ColorRect.new()
var _m := ShaderMaterial.new()
var _tiza := ShaderMaterial.new()
var _a := 0.0
var _ve := 0.0 # el medidor
var _golpe := 0.0
var _queda := 0.0
var _lleno := 0.0 # se mueve de a poco
var _t := 0.0
var _estaba := false
var _vacio := 0.0
var _alas := 0.0 # por donde va el aleteo
var _polvo := 0.0
var _ritmo := 0.0
var _esquina := ESQUINA
var _calienta := 4 # unos cuadros de entrada, sin que se note: que el primer uso no se trabe

func _ready() -> void:
	layer = 5
	_capa.set_anchors_preset(Control.PRESET_FULL_RECT)
	acomodar()
	_dibujo.size = Vector2.ONE * LADO
	_dibujo.pivot_offset = _dibujo.size * 0.5
	for c: Control in [_capa, _dibujo]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
	_m.shader = load("res://luna/vhs.gdshader")
	_m.set_shader_parameter("papel", load("res://luna/papel.png"))
	_capa.material = _m
	_tiza.shader = load("res://luna/tiza.gdshader")
	_tiza.set_shader_parameter("plantas2", load("res://luna/plantas2.png"))
	_tiza.set_shader_parameter("a", 0.0)
	_dibujo.material = _tiza

func acomodar() -> void:
	_esquina = (ESQUINA_DEDOS if Tactil.hay else ESQUINA) + Vector2(Radio.hueco, 0)
	_dibujo.position = _esquina

## lleno = cuanto queda, de 0 a 1.
func vivir(dt: float, tiempo: Tiempo, lleno: float) -> void:
	var si := tiempo.activo()
	_t += dt
	if si != _estaba:
		_estaba = si
		_golpe = 1.0
		if si and _ve <= 0.0: _lleno = lleno
	_golpe = move_toward(_golpe, 0.0, dt * 2.6)
	_a = move_toward(_a, 1.0 if si else 0.0, dt * (5.0 if si else 2.2))
	_queda = DURA if si else maxf(_queda - dt, 0.0)
	_ve = move_toward(_ve, 1.0 if _queda > 0.0 else 0.0, dt * (6.0 if si else 2.0))
	_lleno = lerpf(_lleno, lleno, 1.0 - exp(-14.0 * dt))
	_vacio = move_toward(_vacio, 1.0 if si and tiempo.agotado else 0.0, dt * 5.0)
	_ritmo = tiempo.ritmo
	_polvo = move_toward(_polvo, 1.0 if si and _ritmo > 0.3 else 0.0, dt * 4.0)
	_alas += dt * (3.0 + 5.5 * _ritmo)
	_capa.visible = _a > 0.0 or _calienta > 0
	_dibujo.visible = _ve > 0.0 or _calienta > 0
	if _calienta > 0: _calienta -= 1
	if _capa.visible:
		var s := _a * _a * (3.0 - 2.0 * _a)
		_m.set_shader_parameter("a", s)
		_m.set_shader_parameter("ritmo", _ritmo)
		_m.set_shader_parameter("golpe", _golpe * _golpe * s)
		_m.set_shader_parameter("reloj", fposmod(_t, 600.0))
		_m.set_shader_parameter("relacion", _capa.size.x / maxf(_capa.size.y, 1.0))
	if _dibujo.visible:
		var a := smoothstep(0.0, 1.0, _ve)
		_dibujo.scale = Vector2.ONE * (0.90 + 0.10 * a)
		_dibujo.position = _esquina + Vector2(sin(_t * 47.0), cos(_t * 39.0)) * 1.4 * _vacio
		_tiza.set_shader_parameter("a", a)
		_tiza.set_shader_parameter("queda", _lleno)
		_tiza.set_shader_parameter("polvo", _polvo)
		_tiza.set_shader_parameter("reloj", fposmod(_t, 600.0))
		_tiza.set_shader_parameter("aleteo", lerpf(0.62 + 0.50 * sin(_alas), 1.18, _vacio)) # sin mas espiral, se posa

## Se corta de una: pausa, Walkman o album.
func cortar() -> void:
	_a = 0.0
	_ve = 0.0
	_queda = 0.0
	_golpe = 0.0
	_estaba = false
	_capa.visible = false
	_dibujo.visible = false
