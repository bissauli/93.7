extends SceneTree
# Volver atras, la musica del titulo y de la pausa, y los sonidos del menu. Sin ventana, y con archivos propios.
var m
var fallas: Array[String] = []
var normal := 0.0 # lo que salta una mariposa al despegar, sin volver atras
var archivo := "user://prueba_t_%d.cfg" % OS.get_process_id()
var raiz := "user://prueba_t_%d/" % OS.get_process_id()

func _initialize() -> void: run()

func ver(bien: bool, que: String) -> void:
	print("   ", "ok     " if bien else "FALLA  ", que)
	if not bien: fallas.append(que)

func esperar(s: float) -> void:
	for i in int(s * 60): await process_frame

func esperar_a(que: Callable, tope := 12.0) -> bool:
	for i in int(tope * 60):
		if que.call(): return true
		await process_frame
	return false

func derecho(si: bool) -> void: # el boton de verdad, por donde pasa de verdad
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_RIGHT
	e.pressed = si
	e.position = Vector2(600, 300)
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func pose() -> Dictionary: # lo que se ve
	return {"hora": m.hora, "peces": m.peces.lugar.duplicate(), "moscas": m.mariposas.lugar.duplicate(), "bote": m.mundo._bote.rotation, "barrilete": m.mundo._barrilete.position, "molino": m.mundo._molinos[0].rotation.z, "cierva": m.mundo._borrar, "quien": m.cam.position}

func lejos(a: Array, b: Array) -> float:
	var peor := 0.0
	for i in a.size():
		var d: Vector3 = a[i] - b[i]
		var c := Valle.corta(Vector2(d.x, d.z))
		peor = maxf(peor, Vector3(c.x, d.y, c.y).length())
	return peor

func grabar(s: float) -> Dictionary: # reloj -> pose
	var visto := {}
	var p := pose()
	for i in int(s * 60):
		await process_frame
		visto[m.reloj] = pose()
		normal = maxf(normal, lejos(p.moscas, visto[m.reloj].moscas))
		p = visto[m.reloj]
	return visto

## Vuelve hasta la hora t del reloj y compara cada cuadro con lo que de verdad paso.
func comparar(visto: Dictionary, s: float, que: String) -> void:
	var tiempos: Array = visto.keys()
	var peor := {"peces": 0.0, "moscas": 0.0, "hora": 0.0, "resto": 0.0}
	var quien: Vector3 = m.cam.position
	var n := 0
	derecho(true)
	for i in int(s * 60):
		await process_frame
		var j := tiempos.bsearch(m.reloj)
		if j <= 0 or j >= tiempos.size(): continue
		var a: Dictionary = visto[tiempos[j if tiempos[j] - m.reloj < m.reloj - tiempos[j - 1] else j - 1]] # el cuadro mas cercano: a 1/120 s
		var b := pose()
		n += 1
		peor.peces = maxf(peor.peces, lejos(a.peces, b.peces))
		peor.moscas = maxf(peor.moscas, lejos(a.moscas, b.moscas))
		peor.hora = maxf(peor.hora, absf(fposmod(a.hora - b.hora + 0.5, 1.0) - 0.5))
		peor.resto = maxf(peor.resto, maxf((a.bote - b.bote).length(), maxf((a.barrilete - b.barrilete).length(), absf(angle_difference(a.molino, b.molino)))))
		peor.resto = maxf(peor.resto, absf(a.cierva - b.cierva))
	ver(n > 30 and peor.peces < 0.06 and peor.moscas < 0.25 and peor.hora < 0.0006 and peor.resto < 0.09, "%s: %d cuadros iguales a los que pasaron (peces %.3f m, mariposas %.3f m, hora %.5f, resto %.3f)" % [que, n, peor.peces, peor.moscas, peor.hora, peor.resto])
	ver(m.cam.position.distance_to(quien) < 0.05, "%s: quien mira no se mueve" % que)

func run() -> void:
	seed(3)
	var Menu: GDScript = load("res://luna/menu.gd")
	Menu.archivo = archivo
	Partidas.raiz = raiz
	Partidas.papelera = false
	DirAccess.make_dir_recursive_absolute(raiz)
	change_scene_to_file("res://explorar.tscn")
	await esperar(3.5)
	m = current_scene
	Vuelta.llegar() # la llegada desde el agua la prueba test_vuelta
	await titulo()
	await vuelta()
	await cierva()
	await noche()
	await cinta()
	await cortes()
	derecho(false)
	Partidas._tirar(raiz.trim_suffix("/"))
	if FileAccess.file_exists(archivo): DirAccess.remove_absolute(ProjectSettings.globalize_path(archivo))
	print("RESULTADO: ", "TODO OK" if fallas.is_empty() else "FALLA " + str(fallas))
	quit(0 if fallas.is_empty() else 1)

func titulo() -> void:
	print("TITULO")
	var mu: Musica = m.musica
	var cuarto := AudioServer.get_bus_index("Cuarto")
	ver(mu._titulo.playing and mu._titulo_a == 1.0 and mu._titulo.bus == "Cuarto", "suena una cancion en el titulo (%s)" % Musica._ultima)
	ver(mu.puerta == 1.0 and AudioServer.is_bus_effect_enabled(cuarto, 0) and mu._pared.cutoff_hz < 600.0, "de lejos: hasta %d Hz" % mu._pared.cutoff_hz)
	ver(AudioServer.get_bus_send(cuarto) == "Mundo" and AudioServer.get_bus_send(AudioServer.get_bus_index("Walkman")) == "Cuarto", "los canales van uno adentro del otro")
	derecho(true)
	await esperar(0.5)
	ver(not m.tiempo.activo(), "en el titulo no hay nada que volver")
	derecho(false)
	var b: Array = m.menu.find_children("*", "Button", true, false).filter(func(x): return x.is_visible_in_tree() and x.focus_mode != 0)
	ver(not is_instance_valid(Lapiz._pasa), "abrir el menu no hace ruido")
	b[2].mouse_entered.emit()
	ver(b[2].has_focus() and Lapiz._pasa.playing and not Lapiz._elige.playing, "pasar por una opcion suena a lapiz")
	b[3].pressed.emit()
	ver(Lapiz._elige.playing and m.menu.pagina == "opciones", "elegirla, a garabato")
	m.menu.atras()
	await esperar(0.2)
	m.empezar()
	await esperar(2.2)
	ver(mu.puerta == 0.0 and not AudioServer.is_bus_effect_enabled(cuarto, 0) and not AudioServer.is_bus_effect_enabled(cuarto, 1), "al entrar se abre la puerta, y el filtro ya no toca nada")
	ver(await esperar_a(func(): return not mu._titulo.playing), "y la del titulo se va de a poco")

func vuelta() -> void:
	print("LA VUELTA ATRAS")
	var t: Tiempo = m.tiempo
	m.cam.position = m.mundo.en(0, 9, 1.45)
	var visto: Dictionary = await grabar(36.0)
	ver(absf(t.queda(m.reloj) - Tiempo.MEMORIA) < 0.2 and t._cuadros.size() < 370, "guarda %.1f s en %d cuadros, y no mas" % [t.queda(m.reloj), t._cuadros.size()])
	ver(t._largo > 0 and t._largo <= Tiempo.MEMORIA * AudioServer.get_mix_rate(), "y lo que se oyo (%.1f s)" % (t._largo / AudioServer.get_mix_rate()))
	Input.action_press("adelante") # apretado, igual no camina
	Input.action_press("correr")
	m.vel = Vector3.ZERO
	derecho(true)
	await process_frame
	Input.action_release("adelante")
	Input.action_release("correr")
	var antes: float = m.reloj
	await comparar(visto, 4.0, "36 s")
	ver(t.activo() and antes - m.reloj > 8.0 and t.ritmo > 4.0, "cada vez mas rapido: %.1f s en 4, a %.1fx" % [antes - m.reloj, t.ritmo])
	ver(m.rebobinado._a == 1.0 and m.rebobinado._capa.visible and absf(m.rebobinado._lleno - t.queda(m.reloj) / 30.0) < 0.02, "con la cinta puesta y el medidor bajando (%.2f)" % m.rebobinado._lleno)
	ver(AudioServer.get_bus_volume_db(t._mundo) < -60.0 and t._zumba.playing, "el mundo calla y suena la cinta")
	await esperar(6.0)
	ver(t.agotado and t.queda(m.reloj) < 0.05, "se acaba (%.3f s) y no se pasa" % t.queda(m.reloj))
	var p := pose()
	await esperar(0.5)
	ver(lejos(p.peces, pose().peces) < 0.01 and p.hora == m.hora, "sin nada mas atras, el mundo queda quieto")
	derecho(false)
	var salto := 0.0
	p = pose()
	for i in 60:
		await process_frame
		var q := pose()
		salto = maxf(salto, maxf(lejos(p.peces, q.peces), lejos(p.moscas, q.moscas)))
		p = q
	ver(not t.activo() and salto < normal + 0.03, "al soltar sigue su curso, sin saltos (%.3f m por cuadro; siempre es %.3f)" % [salto, normal])
	ver(AudioServer.get_bus_volume_db(t._mundo) == 0.0 and not t._zumba.playing and not t._reves.playing, "y vuelve el sonido")
	await esperar(3.0)
	ver(not m.rebobinado._capa.visible and not m.rebobinado._dibujo.visible, "la cinta y el medidor se van, y no gastan nada")
	ver(absf(t.queda(m.reloj) - 4.0) < 0.5, "se vuelve a llenar solo (%.1f s)" % t.queda(m.reloj))
	# A los toques, en cualquier momento.
	var baja := 0.0
	for i in 40:
		var r: float = m.reloj
		derecho(true)
		await esperar(randf_range(0.0, 0.25))
		derecho(false)
		await esperar(randf_range(0.0, 0.2))
		baja = maxf(baja, r - m.reloj)
	await esperar(0.5)
	var orden := true
	for i in range(1, t._cuadros.size()): orden = orden and t._cuadros[i][0] > t._cuadros[i - 1][0]
	ver(not t.activo() and orden and baja < 1.0, "40 toques seguidos no lo desordenan")

func cierva() -> void:
	print("LA CIERVA")
	var v: Valle = m.mundo
	m.cam.position = v.en(-46, 85, 1.45)
	for k in 30: m.cam.position = v.acomodar(m.cam.position, m.cam.position)
	await esperar(3.0)
	var en: Vector3 = Valle.doblez(v.cierva.position)
	m.cam.position = v.cierva.position + Vector3(3.5, 0, 0) # demasiado cerca
	m.cam.position.y = v.piso(m.cam.position) + 1.45
	var visto: Dictionary = await grabar(5.5)
	ver(Valle.doblez(v.cierva.position).distance_to(en) > 5.0, "se asusta y aparece en otro lado")
	await comparar(visto, 2.6, "la cierva")
	ver(await esperar_a(func(): return Valle.doblez(v.cierva.position).distance_to(en) < 0.1 and v._borrar < 0.1, 3.0), "volviendo atras esta de nuevo donde estaba")
	derecho(false)
	await esperar(2.0)
	ver(v.se_ve_la_cierva() and Valle.doblez(v.cierva.position).distance_to(en) < 0.1, "y se queda un rato: hay tiempo para la foto")

func noche() -> void:
	print("LA NOCHE")
	m.hora = 0.99
	m.sentada = true
	m._de_pie = m.cam.position
	m.tiempo._cuadros.clear()
	var visto: Dictionary = await grabar(10.0)
	ver(m.hora > 0.1 and m.hora < 0.5, "sentada paso la medianoche (%.2f)" % m.hora)
	await comparar(visto, 5.0, "de dia a la noche")
	ver(m.hora > 0.95, "el sol vuelve a salir para atras (%.2f)" % m.hora)
	derecho(false)
	await esperar(0.5)
	ver(m.sentada, "sigue sentada")
	m.sentada = false
	m.hora = 0.4

func cinta() -> void:
	print("LA CINTA")
	var mu: Musica = m.musica
	mu.poner("bones")
	await esperar_a(func(): return mu._cancion.playing)
	await esperar(9.0)
	var iba: float = m.tiempo._cuadros[-1][5][1]
	derecho(true)
	await esperar(2.5)
	ver(mu._cancion.stream_paused, "el Walkman espera")
	derecho(false)
	await esperar(0.4)
	ver(mu._cancion.playing and Musica.sonando == "bones" and mu._cancion.get_playback_position() < iba, "la cancion tambien volvio (de %.1f a %.1f s)" % [iba, mu._cancion.get_playback_position()])
	ver(await esperar_a(func(): return mu.marcha == 1.0), "y toma velocidad")

func cortes() -> void:
	print("CORTES")
	var t: Tiempo = m.tiempo
	var mu: Musica = m.musica
	await esperar(3.0)
	derecho(true)
	await esperar(0.6)
	m.pausar()
	await process_frame
	ver(paused and not t.activo() and not m.rebobinado._capa.visible and AudioServer.get_bus_volume_db(t._mundo) == 0.0 and not mu._cancion.stream_paused, "la pausa lo corta entero")
	await esperar(0.8)
	ver(mu.puerta == 1.0 and mu._cancion.playing, "y la musica se oye desde otra habitacion")
	m.menu.abrir("walkman")
	await esperar(1.8)
	ver(mu.puerta == 0.0, "con el Walkman en la mano se oye bien")
	m.menu.atras()
	await esperar(0.8)
	ver(mu.puerta == 1.0, "de vuelta en la pausa, de lejos")
	derecho(false)
	m.seguir()
	await esperar(1.8)
	ver(mu.puerta == 0.0 and not t.activo(), "al seguir se abre de a poco")
	# Con la camara en la mano no se vuelve; volviendo no se levanta la camara.
	Input.action_press("sostener")
	await esperar(0.8)
	derecho(true)
	await esperar(0.3)
	ver(m.alza > 0.9 and not t.activo(), "con la camara levantada no vuelve")
	derecho(false)
	Input.action_release("sostener")
	await esperar(1.0)
	var n: int = m.fotos
	var guardadas: int = Fotos.rollo().size()
	derecho(true)
	await esperar(0.4)
	Input.action_press("sostener")
	await esperar(0.8)
	ver(t.activo() and m.alza == 0.0, "y volviendo no la levanta")
	derecho(false)
	await esperar(0.5)
	Input.action_release("sostener")
	await esperar(0.5)
	ver(m.fotos == n and Fotos.rollo().size() == guardadas and guardadas > 0, "ninguna foto de mas, y las sacadas quedan (%d)" % guardadas)
	derecho(true)
	await esperar(0.3)
	m.salir() # en plena vuelta
	await esperar(2.0)
	derecho(false)
	m = current_scene
	ver(m.en_titulo and AudioServer.get_bus_volume_db(m.tiempo._mundo) == 0.0 and m.musica._titulo.playing, "salir en plena vuelta deja todo en su lugar, y suena otra (%s)" % Musica._ultima)
