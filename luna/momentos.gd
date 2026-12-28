class_name Momentos
extends RefCounted
## Lo que se hizo en esta vuelta, para volver a verlo en los creditos. No son videos: es donde estaba todo, doce veces por segundo,
## y el valle lo actua de nuevo. De cada cosa queda la primera vez.

const PASO := 1.0 / 12.0
const ATRAS := 9.0 # segundos que se recuerdan sin que nadie los pida
const VERSION := 1

var _ultimos: Array[Array] = [] # [cuando, camara, hora, mundo, mariposas, peces, relojes, rebobina]
var _abiertos := {} # que -> [desde, hasta]
var _tengo := {}
var _reloj := 0.0 # siempre para adelante, tambien cuando el mundo vuelve
var _prox := 0.0

var _dir := Vuelta.momentos() # los de esta vuelta: si cambia la partida, no van a parar a la otra

func _init() -> void:
	if DirAccess.dir_exists_absolute(_dir):
		for f in DirAccess.get_files_at(_dir):
			if f.ends_with(".mem"): _tengo[f.get_basename()] = true

## Quedarse con esto: tantos segundos de antes y tantos de despues.
func marcar(que: String, antes: float, despues: float) -> void:
	que = que.validate_filename()
	if _tengo.has(que): return
	_tengo[que] = true
	_abiertos[que] = [_reloj - minf(antes, ATRAS), _reloj + despues]

func vivir(dt: float, cuadro: Callable) -> void:
	_reloj += dt
	if _reloj < _prox: return
	_prox = _reloj + PASO
	var q: Array = [_reloj]
	q.append_array(cuadro.call())
	_ultimos.append(q)
	for que: String in _abiertos.keys():
		if _reloj >= _abiertos[que][1]: _cerrar(que)
	var desde := _reloj - ATRAS
	for a: Array in _abiertos.values(): desde = minf(desde, a[0])
	while _ultimos.size() > 2 and _ultimos[1][0] < desde: _ultimos.pop_front()

## Al salir, lo que estaba por la mitad se guarda como este.
func cerrar() -> void:
	if _dir != Vuelta.momentos(): return
	for que: String in _abiertos.keys(): _cerrar(que)

func _cerrar(que: String) -> void:
	var a: Array = _abiertos[que]
	_abiertos.erase(que)
	var van := _ultimos.filter(func(q: Array) -> bool: return q[0] >= a[0] and q[0] <= a[1] + PASO)
	if van.size() < 6: # casi nada: que quede para otra vez
		_tengo.erase(que)
		return
	DirAccess.make_dir_recursive_absolute(_dir)
	var f := FileAccess.open_compressed("%s/%s.mem" % [_dir, que], FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		push_warning("could not keep a moment: " + error_string(FileAccess.get_open_error()))
		return
	f.store_var([VERSION, van])
	f.close()

## Los cuadros de algo, o vacio si no paso o el archivo no sirve.
static func leer(que: String) -> Array:
	var p := "%s/%s.mem" % [Vuelta.momentos(), que.validate_filename()]
	if not FileAccess.file_exists(p): return []
	var f := FileAccess.open_compressed(p, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null: return []
	var v: Variant = f.get_var()
	if not v is Array or v.size() != 2 or not v[0] is int or v[0] != VERSION or not v[1] is Array or v[1].size() < 2: return []
	for q: Variant in v[1]:
		if not q is Array or q.size() != 8 or not q[0] is float or not q[1] is PackedFloat32Array or q[1].size() != 7: return []
	return v[1]

## El cuadro de antes, el de despues y cuanto entre los dos, a tantos segundos del principio.
static func buscar(van: Array, t: float) -> Array:
	var ahora: float = van[0][0] + t
	var i := 0
	while i < van.size() - 2 and van[i + 1][0] <= ahora: i += 1
	var a: Array = van[i]
	var b: Array = van[i + 1]
	return [a, b, clampf((ahora - a[0]) / maxf(b[0] - a[0], 0.0001), 0.0, 1.0)]

static func dura(van: Array) -> float: return van[-1][0] - van[0][0] if van.size() else 0.0
