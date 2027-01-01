class_name Alivio
extends Node
## Mira si el telefono da abasto y, si no, pinta el valle mas chico (los dibujos y las letras quedan como estan). Solo baja: no anda probando.

const PASOS := [[0.85, 1.0], [0.70, 1.0], [0.58, 0.75], [0.48, 0.6]] # [tamaño del valle, hasta donde hay pasto]
const QUIERE := 1.0 / 33.0 # segundos por cuadro
const MIDE := 1.6

const CINE := [1.0, 0.80, 0.64, 0.50] # lo dibujado (el pez, los creditos) es toda la pantalla: ahi se achica entera

static var paso := 0 # vale para toda la visita
static var paso_cine := 0

var juego: Node
var _t := -2.0 # los primeros segundos no cuentan: se arma todo
var _n := 0
var _k := 1.0
var _era := false
var _cine := false

func _init(quien: Node) -> void: juego = quien

func _ready() -> void:
	if Tactil.hay and OS.has_feature("web"): _poner()

func _achicar(k: float) -> void:
	if k != _k: JavaScriptBridge.eval("window.achicar && achicar(%f)" % k)
	_k = k

func _exit_tree() -> void:
	if Tactil.hay and OS.has_feature("web"): _achicar(1.0)

func _poner() -> void:
	get_viewport().scaling_3d_scale = PASOS[paso][0]
	juego.mundo.ralear(PASOS[paso][1])

func _process(dt: float) -> void:
	if not Tactil.hay or not OS.has_feature("web"): return
	var va: bool = (juego.en_titulo or juego.listo) and juego.origen == null and juego.creditos == null
	var cine: bool = (juego.origen != null or juego.creditos != null) and not get_tree().paused
	if cine != _cine:
		_cine = cine
		_t = -1.0
		_n = 0
		_achicar(CINE[paso_cine] if cine else 1.0)
	if cine:
		if paso_cine >= CINE.size() - 1: return
		_t += minf(dt, 0.5)
		if _t < 0.0: return
		_n += 1
		if _t < MIDE: return
		if _t / _n > QUIERE:
			paso_cine += 1
			_achicar(CINE[paso_cine])
			_t = -0.6
		else: _t = 0.0
		_n = 0
		return
	if va != _era or dt > 0.4: # recien empieza, o la pagina estuvo escondida
		_era = va
		_t = -1.0
		_n = 0
		return
	if not va or paso >= PASOS.size() - 1: return
	_t += dt
	if _t < 0.0: return
	_n += 1
	if _t < MIDE: return
	if _t / _n > QUIERE:
		paso += 1
		_poner()
		_t = -0.6
	else: _t = 0.0
	_n = 0
