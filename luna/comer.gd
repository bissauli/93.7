class_name Comer
extends Control
## El principio de todo: se es una celula entre celulas, y se come a las mas chicas; despues un pez entre peces.
## Dura lo que dura la cancion. Comer agranda enseguida, pero nunca mas de lo que la cancion lleva; no hay como perder.

signal listo

const CANCION := "res://luna/musica/original/pier.ogg"
const DURA := 252.0 # segundos: ahi se apaga la ultima nota
const CAMBIA := Vector2(118.0, 128.0) # se va el bajo: la celula se hace pez
# Lo que crece la cancion, medido: [segundo, cuanto]
const BRIO := [[0, 0.15], [36, 0.35], [84, 0.45], [102, 0.75], [118, 0.35], [130, 0.10], [156, 0.40], [180, 0.85], [204, 1.0], [232, 1.0], [240, 0.30], [252, 0.0]]
const CALEIDO := Vector2(205.0, 227.0) # el caleidoscopio: una sola vez, cuando la cancion esta arriba de todo
const CRECE := 6.0 # veces, en cada mitad
const SALTO := 5.0 # y al hacerse pez, todo lo de antes queda asi de chico
const BOCADO := 1.0 / 105.0
const RADIO := 36.0

var t := 0.0
var g := 0.0 # cuanto se crecio, de 0 a 1
var comidos := 0
var yo := Bicho.new()
var lugar := Vector2.ZERO
var va := Vector2.ZERO
var cam := Vector2.ZERO
var otros: Array[Dictionary] = [] # p, v, r, pez, dib, c, s, sale
var musica := AudioStreamPlayer.new()
var sonido: Sonido
var _fondo := ColorRect.new()
var _celulas := Node2D.new()
var _nodos: Array[Node2D] = []
var _puestas := [] # [quien, que dibujo, con que radio] de cada nodo
var _peces := Node2D.new()
var rio := Escenario.new()
var _brillos := Node2D.new()
var _oscuro := ColorRect.new()
var _tapa_agua := AudioEffectLowPassFilter.new() # la cancion llega desde arriba
var _eco := AudioEffectReverb.new()
var _canal := 0
var _claro := 0.0
var _caleido := 0.0
var _susto := 0.0 # segundos en que nadie lo muerde
var _quieto := 9.0 # hace cuanto no se toca nada
var _mastica := 0.0
var _pide := 0.0
var _motas: Array[Vector2] = []
var _lamina: Texture2D = load("res://luna/peces.png")

static func material(nombre: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://luna/%s.gdshader" % nombre)
	m.set_shader_parameter("papel", load("res://luna/papel.png"))
	return m

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_fondo.material = material("fondo")
	(_fondo.material as ShaderMaterial).set_shader_parameter("orilla", 0.0)
	_fondo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_fondo.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_fondo)
	var m := material("lamina")
	m.set_shader_parameter("colea", 1.0)
	m.set_shader_parameter("celdas", Vector2(4, 1))
	_peces.material = m
	for n: Node2D in [rio.atras, _brillos, _celulas, _peces, rio.adelante]: add_child(n)
	_oscuro.material = material("oscuro")
	_oscuro.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_oscuro.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_oscuro)
	add_child(yo)
	_peces.draw.connect(_dibujar_peces)
	_brillos.draw.connect(_dibujar_motas)
	yo.tono = Vuelta.van() + 1
	yo.clavado = false
	_celulas.material = material("mano")
	for i in 46: _motas.append(Vector2(randf(), randf()) * 2000.0)
	_canal = Sonido.canal("Agua")
	while AudioServer.get_bus_effect_count(_canal) > 0: AudioServer.remove_bus_effect(_canal, 0)
	_tapa_agua.db = AudioEffectFilter.FILTER_18DB
	_eco.room_size = 0.85
	_eco.damping = 0.6
	for x: AudioEffect in [_tapa_agua, _eco]: AudioServer.add_bus_effect(_canal, x)
	_aclarar()
	if ResourceLoader.exists(CANCION):
		musica.stream = load(CANCION)
		musica.bus = "Agua"
		musica.playback_type = AudioServer.PLAYBACK_TYPE_STREAM # en la web, si no, el canal no tiene efectos
		add_child(musica)
		musica.play()
	else: Radio.poner("pier") # en la web
	for i in 22: _nacer(true)

func brio() -> float:
	for i in BRIO.size() - 1:
		if t < BRIO[i + 1][0]: return lerpf(BRIO[i][1], BRIO[i + 1][1], (t - BRIO[i][0]) / (BRIO[i + 1][0] - BRIO[i][0]))
	return 0.0

## Cuanto se ve y cuanto se oye: 0 al empezar, 1 un poco antes de terminar de crecer.
func claro() -> float: return clampf(maxf(g, t / DURA * 0.8) / 0.88, 0.0, 1.0)

## Hasta donde se ve, en pixeles.
func alcance() -> float: return lerpf(105.0, 980.0, pow(_claro, 1.35))

func _aclarar() -> void:
	_tapa_agua.cutoff_hz = 330.0 * pow(18000.0 / 330.0, pow(_claro, 1.25))
	_eco.wet = 0.55 * pow(1.0 - _claro, 1.3)
	_eco.dry = lerpf(0.55, 1.0, _claro)
	AudioServer.set_bus_volume_db(_canal, lerpf(-9.0, -3.0, sqrt(_claro)))
	for i in 2: AudioServer.set_bus_effect_enabled(_canal, i, _claro < 1.0)
	if Radio.cual == "pier": Radio.sube = pow(_claro, 0.6) # a YouTube no se le puede poner agua: empieza muda y sube con la misma luz

func pez() -> float: return smoothstep(CAMBIA.x, CAMBIA.y, t)
## El radio en el agua; en la pantalla lo achica zoom().
func radio() -> float: return RADIO * pow(CRECE, 2.0 * g) * lerpf(1.0, SALTO, pez())
func zoom() -> float: # se agranda, pero la vista tambien se aleja
	var u := fposmod(g * 2.0, 1.0) if g < 1.0 else 1.0
	return lerpf(30.0, 74.0, lerpf(smoothstep(0.0, 1.0, minf(g * 2.0, 1.0)), 0.25 + 0.75 * u if g >= 0.5 else 0.25, pez())) / radio()

func _e() -> float: return maxf(size.y, 1.0) / 720.0

## El rio tiene fondo y superficie: nadie nada mas alla.
func _adentro(p: Vector2, r: float) -> Vector2:
	var k := _e() / zoom()
	var arriba := cam.y - (Escenario.ALTO + rio.vista.y + Escenario.MARGEN + 30.0) * k + r * 0.9
	var abajo := cam.y + (-rio.vista.y + Escenario.MARGEN + 40.0) * k - r * 0.6
	return Vector2(p.x, clampf(p.y, minf(arriba, abajo), abajo))

# ---------- los demas ----------
func _nacer(cerca := false) -> void:
	var z := zoom()
	var medio := size * 0.5 / z
	var r := radio()
	var azar := randf()
	var cuanto := randf_range(0.34, 0.80) if azar < 0.74 else randf_range(1.35, 1.9 + 0.8 * brio())
	if t < 12.0 or t > DURA - 14.0: cuanto = randf_range(0.34, 0.74) # al empezar y al terminar, todo es comida
	if otros.filter(func(o: Dictionary) -> bool: return o.r > r * 1.2).size() >= 3 + int(3.0 * brio()): cuanto = randf_range(0.34, 0.80)
	var g_ := randf() * TAU
	if va.length() > 20.0 and randf() < 0.6: g_ = va.angle() + randf_range(-1.0, 1.0)
	var p := cam + Vector2.from_angle(g_) * (medio.length() + r * cuanto * 2.0) * (randf_range(0.35, 0.95) if cerca else 1.05)
	if _adentro(p, r * cuanto) != p: # nace del otro lado, no aplastado contra el fondo
		p.y = 2.0 * cam.y - p.y
		if _adentro(p, r * cuanto) != p: p = Vector2(cam.x + signf(p.x - cam.x + 0.01) * (medio.x + r * cuanto * 2.0) * (1.0 if not cerca else 0.7), cam.y)
	otros.append({"p": p, "v": Vector2.from_angle(randf() * TAU) * r, "r": r * cuanto, "pez": pez() > 0.45, "dib": randi() % 4,
		"c": Color.from_hsv(randf_range(0.42, 1.12), randf_range(0.22, 0.42), 0.96), "s": randf() * 90.0, "sale": 1.0 if cerca else 0.0})

func _mover(dt: float) -> void:
	var r := radio()
	var tope := size.length() / zoom()
	var vivos: Array[Dictionary] = []
	for o in otros:
		var d: Vector2 = lugar - o.p
		var l := d.length()
		var quiere := Vector2.from_angle(o.s + sin(t * 0.5 + o.s) * 1.4) * r * (1.0 + 0.8 * brio())
		var corre := 0.0
		if o.r > r * 1.15:
			if l < r * 6.5 and _susto <= 0.0: # viene, pero se le puede escapar
				quiere = d / l * r * (2.5 + 1.0 * brio())
				corre = 1.0
		elif l < r * 3.0:
			quiere = -d / l * r * 2.2
			corre = 1.0
		if t > DURA - 9.0 and o.r < r: quiere = d / maxf(l, 1.0) * r * 4.0 # los ultimos vienen solos
		o.v = (o.v as Vector2).lerp(quiere, 1.0 - exp(-(1.2 + corre) * dt))
		o.p = _adentro(o.p + o.v * dt, o.r)
		o.sale = minf(o.sale + dt * 1.4, 1.0)
		if l < r * 0.9 + o.r * 0.35 and o.r < r * 0.95:
			_comer(o)
			continue
		if o.r > r * 1.15 and _susto <= 0.0 and l < o.r * 0.80 + r * 0.55: _morder(o)
		if (o.p - cam).length() < tope * 0.95 + o.r * 2.0 and o.r * zoom() > 1.6: vivos.append(o)
	otros = vivos
	_pide -= dt
	var caben := 24 + int(14.0 * brio())
	if _pide < 0.0 and otros.size() < caben:
		_pide = 0.12
		_nacer()

func _comer(o: Dictionary) -> void:
	comidos += 1
	_mastica = 0.26
	var tope := t / DURA + 0.035
	g = minf(g + BOCADO * lerpf(0.7, 1.5, o.r / radio()) * clampf((tope - g) / 0.03, 0.0, 1.0), 1.0)
	if sonido: # cuanto mas grande quien come, mas grave
		sonido.suena("trago", -11.0, lerpf(1.45, 0.85, g))
		if comidos % 3 == 0: sonido.suena("burbuja", -17.0, lerpf(1.3, 0.8, g))

func _morder(o: Dictionary) -> void:
	_susto = 2.6
	if sonido: sonido.suena("mordida", -8.0, 0.9)
	g = maxf(g - 0.018, 0.0)
	va += (lugar - o.p as Vector2).normalized() * radio() * 9.0
	o.v = -o.v

func _exit_tree() -> void:
	if Radio.cual == "pier": Radio.callar()

func _process(dt: float) -> void:
	dt = minf(dt, 0.6) # un telefono lento pinta pocos cuadros, pero el tiempo es el mismo
	while dt > 0.0:
		vivir(minf(dt, 0.1))
		dt -= 0.1

func vivir(dt: float) -> void:
	if t >= DURA: return
	t += dt
	if musica.playing and DisplayServer.get_name() != "headless": # manda la cancion
		var suena := musica.get_playback_position() + AudioServer.get_time_since_last_mix()
		if absf(suena - t) > 0.15: t = maxf(suena, t - dt)
	else: t = Radio.al_compas("pier", Radio.segundo(), t, dt, 45.0)
	# Aunque no se coma nada, al final se llega: el agua tambien alimenta.
	var piso := t / DURA * lerpf(0.55, 1.0, smoothstep(DURA * 0.80, DURA, t))
	if g < piso: g = minf(g + dt * 0.05, piso)
	_susto -= dt
	_mastica -= dt
	var manda := Input.get_vector("izquierda", "derecha", "adelante", "atras")
	var va_a := Tactil.nada if Tactil.hay else get_local_mouse_position() if Input.is_action_pressed("sostener") else Vector2.INF
	if manda == Vector2.ZERO and va_a != Vector2.INF:
		manda = ((va_a - size * 0.5 - (lugar - cam) * zoom()) / 160.0).limit_length()
	_quieto = 0.0 if manda != Vector2.ZERO else _quieto + dt
	var r := radio()
	var cerca := INF
	var hacia := Vector2.ZERO
	for o in otros:
		var l := lugar.distance_to(o.p)
		if o.r < r * 0.95 and l < cerca:
			cerca = l
			hacia = (o.p - lugar) / maxf(l, 1.0)
	if _quieto > 3.0 and hacia != Vector2.ZERO: manda = hacia * 0.5 # solo, va hacia lo que se come
	va = va.lerp(manda * r * 5.2, 1.0 - exp(-3.4 * dt))
	lugar += va * dt
	var z := zoom()
	cam += rio.mover((cam.lerp(lugar + va * 0.25, 1.0 - exp(-2.6 * dt)) - cam) * z / _e()) * _e() / z
	var donde := _adentro(lugar, r)
	if donde.y != lugar.y: # el fondo o la superficie
		lugar.y = donde.y
		va.y = 0.0
	_mover(dt)
	_ver(dt, cerca)
	if t >= DURA: listo.emit()

func _ver(dt: float, cerca: float) -> void:
	var z := zoom()
	_claro = move_toward(_claro, claro(), dt * 0.06) # un mordisco no apaga la luz de golpe
	_aclarar()
	var os := _oscuro.material as ShaderMaterial
	os.set_shader_parameter("tam", size)
	os.set_shader_parameter("yo", size * 0.5 + (lugar - cam) * z)
	os.set_shader_parameter("radio", alcance())
	os.set_shader_parameter("claro", _claro)
	os.set_shader_parameter("version", floorf(fposmod(t * 3.0, 5.0)))
	_oscuro.visible = _claro < 1.0
	for n: Node2D in [_celulas, _peces, _brillos]: n.modulate = Color(0.74, 0.71, 0.90).lerp(Color.WHITE, _claro)
	yo.position = size * 0.5 + (lugar - cam) * z
	yo.forma = pez()
	var k := radio() * z / 42.0
	yo.scale = Vector2.ONE * k
	if absf(va.x) > radio() * 0.4: yo.mira = signf(va.x)
	yo.rotation = lerp_angle(yo.rotation, clampf(va.y / maxf(radio() * 5.2, 1.0), -1.0, 1.0) * 0.7 * yo.mira, 1.0 - exp(-6.0 * dt))
	yo.nada = 0.7 + va.length() / radio() * 0.12
	yo.abre = lerpf(yo.abre, 0.0 if _mastica > 0.0 else smoothstep(radio() * 2.6, radio() * 1.3, cerca), 1.0 - exp(-18.0 * dt))
	yo.modulate.a = 1.0 if _susto <= 0.0 or fposmod(_susto, 0.3) > 0.12 else 0.45
	var m := _fondo.material as ShaderMaterial
	m.set_shader_parameter("tam", size)
	var fijo := rio.vista * 0.06 * _e()
	m.set_shader_parameter("cam", fijo)
	m.set_shader_parameter("techo", rio.techo() * _e())
	_caleido = 0.94 * smoothstep(CALEIDO.x, CALEIDO.x + 4.0, t) * (1.0 - smoothstep(CALEIDO.y - 4.0, CALEIDO.y, t))
	m.set_shader_parameter("caleido", _caleido)
	m.set_shader_parameter("centro", yo.position.lerp(size * 0.5, 0.5))
	m.set_shader_parameter("giro", t * 0.045)
	m.set_shader_parameter("gajos", 6.0)
	var medio := (CALEIDO.x + CALEIDO.y) * 0.5 # a la mitad, dos petalos mas
	m.set_shader_parameter("junta", smoothstep(medio - 3.0, medio + 3.0, t))
	# Cerca de la superficie hay mas luz. Al final da lo mismo: lo que sigue empieza siempre igual.
	var hondo := lerpf(0.86, 0.34, t / DURA) + lerpf(0.10, -0.26, rio.subido()) * (1.0 - smoothstep(DURA - 14.0, DURA - 2.0, t))
	m.set_shader_parameter("hondo", hondo)
	var agua := Color(0.80, 0.79, 0.94).lerp(Color(0.50, 0.52, 0.80), smoothstep(0.0, 0.45, hondo)).lerp(Color(0.27, 0.23, 0.47), smoothstep(0.35, 1.0, hondo))
	rio.ver(size, lerpf(lerpf(1.45, 1.20, minf(g * 2.0, 1.0)), lerpf(1.10, 0.85, clampf(g * 2.0 - 1.0, 0.0, 1.0)), pez()), agua, _claro, 1.0 - smoothstep(0.0, 0.6, _caleido))
	var cambio := smoothstep(CAMBIA.x, CAMBIA.x + 2.0, t) * (1.0 - smoothstep(CAMBIA.y - 1.0, CAMBIA.y + 5.0, t))
	m.set_shader_parameter("tono", Bicho.TONOS[yo.tono % Bicho.TONOS.size()][0])
	m.set_shader_parameter("mancha", Vector4(fijo.x + yo.position.x - size.x * 0.5, fijo.y + yo.position.y - size.y * 0.5, 430.0 * smoothstep(CAMBIA.x, CAMBIA.y, t), cambio))
	_poner_celulas()
	for n: Node2D in [_peces, _brillos]: n.queue_redraw()

func _en(p: Vector2) -> Vector2: return size * 0.5 + (p - cam) * zoom()

func _dibujar_motas() -> void:
	for i in 14: # burbujas: un aro que no cierra y un brillo
		var r := 3.0 + 9.0 * fposmod(i * 0.618, 1.0)
		var p := Vector2(i * 173.0 - rio.vista.x * 0.75 + 16.0 * sin(t * 1.1 + i), -t * (20.0 + r * 3.0) + i * 97.0 - rio.vista.y * 0.75)
		p = Vector2(fposmod(p.x, size.x + 60.0) - 30.0, fposmod(p.y, size.y + 60.0) - 30.0)
		var a := 0.55 - 0.03 * r
		_brillos.draw_circle(p, r, Color(0.94, 0.97, 0.98, a * 0.28), true, -1.0, true)
		_brillos.draw_arc(p, r, i + 0.4, i + 5.9, 18, Color(0.97, 0.97, 0.96, a), 1.5, true)
		_brillos.draw_circle(p + Vector2(-0.35, -0.38) * r, r * 0.18, Color(1, 1, 1, a), true, -1.0, true)
	for i in _motas.size():
		var p := _motas[i] - rio.vista * (0.4 + 0.3 * (i % 3)) + Vector2(sin(t * 0.3 + i), cos(t * 0.23 + i * 2.0)) * 20.0
		p = Vector2(fposmod(p.x, size.x + 40.0) - 20.0, fposmod(p.y, size.y + 40.0) - 20.0)
		_brillos.draw_circle(p, 1.4 + (i % 4) * 0.7, Color(0.97, 0.95, 0.94, 0.20 + 0.10 * (i % 3)), true, -1.0, true)

## Cada celula es un nodo: se mueve siempre, y se vuelve a dibujar al ritmo del trazo. Dibujarlas todas en cada cuadro costaba la mitad de los cuadros.
func _poner_celulas() -> void:
	var i := 0
	for o in otros:
		if o.pez: continue
		var p := _en(o.p)
		var r: float = o.r * zoom()
		if not Rect2(Vector2.ZERO, size).grow(r * 1.6).has_point(p): continue
		if i == _nodos.size():
			var nuevo := Node2D.new()
			nuevo.use_parent_material = true
			_celulas.add_child(nuevo)
			nuevo.draw.connect(_dibujar_celula.bind(nuevo))
			_nodos.append(nuevo)
			_puestas.append([null, -1, 1.0])
		var n_ := _nodos[i]
		var q: Array = _puestas[i]
		var k := int(t * Bicho.REDIBUJA + i * 0.37)
		if not is_same(q[0], o) or q[1] != k:
			_puestas[i] = [o, k, r]
			n_.queue_redraw()
		n_.visible = true
		n_.position = p
		n_.scale = Vector2.ONE * (r / (_puestas[i][2] as float))
		n_.modulate.a = o.sale
		i += 1
	for j in range(i, _nodos.size()): _nodos[j].visible = false

func _dibujar_celula(n_: Node2D) -> void:
	var q: Array = _puestas[_nodos.find(n_)]
	var o = q[0]
	if o == null: return
	var r: float = q[2]
	var pts := PackedVector2Array()
	var agua := PackedVector2Array() # el color, corrido de la linea
	var n := 26
	var k := int(t * Bicho.REDIBUJA + o.s) % Bicho.VERSIONES
	var th := floorf(t * Bicho.REDIBUJA) / Bicho.REDIBUJA
	for i in n:
		var w := TAU * i / n
		pts.append(Vector2(cos(w) * 1.12, sin(w) * 0.90).rotated(o.s + t * 0.12) * r * (1.0 + 0.07 * sin(w * 3.0 + th * 1.6 + o.s) + 0.05 * sin(w * 2.0 - th + o.s) + 0.022 * sin(w * 7.0 + k * 2.4)))
		agua.append(pts[i] * 0.96 + Vector2(-0.07, 0.05) * r + Vector2(sin(w * 4.0 + k), cos(w * 3.0 - k)) * r * 0.05)
	var c: Color = o.c
	for i in range(0, n, 2): # los pelitos
		var fuera := pts[i] / r
		n_.draw_line(pts[i], pts[i] + fuera.rotated(0.5 * sin(th * 8.0 + i + o.s)) * r * 0.24, Color(Pantalla.TINTA, 0.75), maxf(r * 0.035, 1.0), true)
	n_.draw_colored_polygon(pts, Color(Bicho.HOJA, 0.75))
	n_.draw_colored_polygon(agua, Color(c, 0.92))
	n_.draw_circle(Vector2(0.24, 0.20).rotated(o.s) * r, r * 0.62, Color(c.lightened(0.45), 0.55), true, -1.0, true)
	n_.draw_circle(Vector2(-0.22, 0.1).rotated(o.s) * r, r * 0.30, Color(c.darkened(0.30), 0.85), true, -1.0, true)
	n_.draw_circle(Vector2(0.35, -0.3).rotated(o.s) * r, r * 0.10, Color(c.darkened(0.4), 0.7), true, -1.0, true)
	var trazo := PackedVector2Array() # una vuelta que no cierra justo
	for i in n + 3: trazo.append(pts[(i + k * 5) % n] + Vector2(1, -1) * (r * 0.05 if i > n else 0.0))
	n_.draw_polyline(trazo, Color(Pantalla.TINTA, 0.95), clampf(r * 0.07, 1.3, 3.6), true)

func _dibujar_peces() -> void:
	for o in otros:
		if not o.pez: continue
		var l: float = o.r * zoom() * 2.7
		var v: Vector2 = o.v
		var lado := -1.0 if v.x < 0.0 else 1.0
		_peces.draw_set_transform(_en(o.p), clampf(v.y / maxf(absf(v.x), 1.0), -0.6, 0.6) * lado, Vector2(lado, 1.0))
		_peces.draw_texture_rect_region(_lamina, Rect2(-l * 0.5, -l * 0.5, l, l), Rect2(o.dib * 512, 0, 512, 512), Color(o.c, o.sale))
	_peces.draw_set_transform(Vector2.ZERO)
