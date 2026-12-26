class_name Libro
extends SubViewport
## El album de verdad (modelos.py): llega a la mesa, se abre, pasan las hojas y uno se acerca hasta que las hojas son la pantalla.
## Toda la animacion es una sola pose que depende de u, de 0 a 1: para atras se cierra igual.

const HOJA := Vector2(0.92, 1.12)
const SUELTAS := 4 # las hojas que pasan
const LOMO := 0.17
const TAPA := 0.028
const TACO := 0.1125
const APERTURA := 30.0 # de la lente, en grados
var _libro := Node3D.new()
var _lomo: MeshInstance3D
var _tapa: MeshInstance3D
var _tacos: Array[MeshInstance3D] = [] # derecha, izquierda
var _hojas: Array[MeshInstance3D] = [] # las sueltas, y la de arriba de cada taco
var _sombra := MeshInstance3D.new()
var _ojo := Camera3D.new()
var _avance := 0.5
var _faltan := [] # [hoja, lado, id]: una foto por cuadro, que no se trabe

func _ready() -> void:
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	size = Vector2i(1280, 720)
	_ojo.fov = APERTURA
	_ojo.near = 0.05
	_ojo.far = 12.0
	add_child(_ojo)
	_ojo.current = true
	add_child(_libro)
	# Siempre de dia, como las hojas: la hora del planeta no le toca.
	var m := Modelo.pintura().duplicate() as ShaderMaterial
	m.next_pass = m.next_pass.duplicate()
	for x: ShaderMaterial in [m, m.next_pass]:
		x.set_shader_parameter("dia", 1.0)
		x.set_shader_parameter("tarde", 0.0)
		x.set_shader_parameter("clima", Vector4.ZERO)
	var pieza := func(padre: Node3D, cual: String, p := Vector3.ZERO) -> MeshInstance3D:
		var mi := Modelo.poner(padre, cual, Color.WHITE, p)
		mi.material_override = m
		return mi
	(pieza.call(_libro, "album_tapa", Vector3(LOMO * 0.5, 0, 0)) as Node3D).rotation.y = PI
	_lomo = pieza.call(_libro, "album_lomo", Vector3(LOMO * 0.5, 0, 0))
	_tapa = pieza.call(_lomo, "album_tapa", Vector3(-LOMO, 0, 0))
	for i in 2: _tacos.append(pieza.call(_libro, "album_taco"))
	_tacos[1].rotation.y = PI
	var c := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.886, 1.186)
	q.subdivide_width = 14 # se curva con el planeta igual que lo de abajo
	q.subdivide_depth = 18
	c.mesh = q
	c.material_override = _material("calcos", {"dibujo": load("res://luna/modelos/album.webp")})
	c.transform = Transform3D(Basis(Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN), Vector3(-0.520, -0.0065, 0))
	_tapa.add_child(c)
	var plano := PlaneMesh.new()
	plano.size = HOJA
	plano.subdivide_width = 24
	plano.subdivide_depth = 12
	plano.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2))
	for i in SUELTAS + 2:
		var h := MeshInstance3D.new()
		h.mesh = plano
		h.material_override = _material("pagina", {"papel": load("res://luna/papel.png"), "semilla": i + 1.0})
		_libro.add_child(h)
		_hojas.append(h)
	var suelo := PlaneMesh.new()
	suelo.size = Vector2(5, 4)
	_sombra.mesh = suelo
	_sombra.material_override = _material("sombra_libro")
	add_child(_sombra)
	posar(0.6, Vector2(320, 180))
	render_target_update_mode = SubViewport.UPDATE_ONCE # una vez de entrada: que el primer uso no se trabe

static func _material(cual: String, con := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://luna/%s.gdshader" % cual)
	for k: String in con: m.set_shader_parameter(k, con[k])
	return m

static func _entre(a: float, b: float, u: float) -> float: return smoothstep(a, b, u)

## En que hoja se abre, y que fotos se ven al pasar: primero las propias de esa hoja, despues el lapiz de lo que falta.
func cargar(par: int, cuantas: int) -> void:
	_avance = lerpf(0.32, 0.68, par / maxf(cuantas - 1.0, 1.0))
	var ids := Fotos.LISTA.map(func(f: Array) -> String: return f[0])
	var propias := ids.filter(func(id: String) -> bool: return Fotos.tiene(id))
	var otras := ids.filter(func(id: String) -> bool: return id not in propias)
	otras.shuffle()
	propias.shuffle()
	var van: Array = propias.slice(0, SUELTAS * 2 - 1) + otras
	_faltan.clear()
	for h in _hojas: (h.material_override as ShaderMaterial).set_shader_parameter("par", float(par % 2))
	for i in SUELTAS * 2 - 1: # la ultima cara queda en blanco: ahi va la hoja de verdad
		_faltan.append([i / 2, i % 2, van[i]])
	for i in SUELTAS: (_hojas[i].material_override as ShaderMaterial).set_shader_parameter("hay", Vector2.ZERO)

func sobre_la_mesa(si: bool) -> void: _sombra.visible = si

func _pegar_una() -> void:
	if _faltan.is_empty(): return
	var f: Array = _faltan.pop_front()
	var m := _hojas[f[0]].material_override as ShaderMaterial
	var si := Fotos.tiene(f[2])
	m.set_shader_parameter("foto_b" if f[1] else "foto_a", Fotos.textura(Fotos.archivo(f[2])) if si else Fotos.vista(f[2]))
	var hay: Vector2 = m.get_shader_parameter("hay")
	hay[f[1]] = 1.0 if si else 2.0
	m.set_shader_parameter("hay", hay)

func posar(u: float, pantalla: Vector2) -> void:
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_pegar_una()
	if pantalla.y > 1200.0: pantalla *= 1200.0 / pantalla.y
	if size != Vector2i(pantalla): size = Vector2i(pantalla)
	# Llega desde abajo y se apoya.
	var llega := 1.0 - pow(1.0 - clampf(u / 0.25, 0.0, 1.0), 3.0)
	var falta := 1.0 - llega
	_libro.position = Vector3(0.10, 0.55, 2.1) * falta
	_libro.rotation = Vector3(0.45 * falta, -0.10 - 0.55 * falta, 0.10 * falta) * (1.0 - _entre(0.30, 0.62, u))
	# La tapa sube primero, y el lomo se acuesta detras.
	var a2 := _entre(0.23, 0.48, u)
	var a1 := _entre(0.32, 0.53, u)
	_tapa.rotation.z = -PI * 0.5 * (1.0 - a2)
	_lomo.rotation.z = -PI * 0.5 * (1.0 - a1)
	var corre := lerpf(LOMO * 0.5 + TAPA + 0.003, 0.0, a1)
	var pasan := 0.0
	var giros: Array[float] = []
	for i in SUELTAS:
		var g := _entre(0.40 + i * 0.05, 0.66 + i * 0.05, u)
		giros.append(g * PI)
		pasan += g / SUELTAS
	var izq := maxf(_avance * pasan, 0.02)
	var der := 1.0 - _avance * pasan
	_tacos[0].position = Vector3(corre, TAPA + 0.002, 0)
	_tacos[0].scale.y = der * 0.93
	_tacos[1].position = Vector3(corre, TAPA + 0.002, 0)
	_tacos[1].scale.y = izq * 0.93
	_tacos[1].visible = pasan > 0.24
	var alto := [TAPA + TACO * der, TAPA + TACO * izq]
	for i in SUELTAS + 2:
		var h := _hojas[i]
		var g := giros[i] if i < SUELTAS else 0.0 if i == SUELTAS else PI
		var k := g / PI
		var pila := (SUELTAS - i) * 0.0006 * (1.0 - k) + (i + 1) * 0.0006 * k if i < SUELTAS else 0.0
		h.position = Vector3(corre, lerpf(alto[0], alto[1], k) + pila, 0)
		h.visible = i <= SUELTAS or _tacos[1].visible
		var m := h.material_override as ShaderMaterial
		m.set_shader_parameter("giro", g)
		m.set_shader_parameter("comba", 1.15 * sin(g))
		m.set_shader_parameter("ancho", pantalla.x / maxf(pantalla.y, 1.0))
	# La sombra sigue lo que hay sobre la mesa.
	var s := _sombra.material_override as ShaderMaterial
	var izquierda := lerpf(0.085, -1.055, _entre(0.36, 0.53, u))
	s.set_shader_parameter("caja", Vector4((1.055 + izquierda) * 0.5 + _libro.position.x, _libro.position.z, (1.055 - izquierda) * 0.5, 0.60))
	s.set_shader_parameter("alto", _libro.position.y)
	# El ojo: de costado al llegar; al final, justo encima, con el borde de las hojas donde lo dibuja cuaderno.gdshader.
	var c := _entre(0.34, 0.83, u)
	var y: float = maxf(alto[0], alto[1])
	var cerca := 0.955 * 0.5 / tan(deg_to_rad(APERTURA * 0.5)) # 1 = el alto de la pantalla
	var gira := Basis.from_euler(Vector3(-deg_to_rad(lerpf(54.0, 90.0, c)), 0.10 * (1.0 - c), 0))
	var mira := Vector3(lerpf(0.57, 0.0, _entre(0.28, 0.62, u)), y * c, lerpf(0.0, 0.5 - 0.066 - HOJA.y * 0.5, c))
	_ojo.transform = Transform3D(gira, mira + gira.z * lerpf(3.1, cerca, c))
