extends SceneTree
# El juego sin ventana: del titulo al planetita, la vuelta entera caminando hacia los dos lados, las 35 fotos sacadas
# desde donde se puede llegar a pie, sentarse, el disco, los casetes, el gato, la pausa, el album y la salida.
# Las fotos van a una carpeta propia: nunca se tocan las de quien juega.
var m
var fallas: Array[String] = []
var archivo := "user://prueba_x_%d.cfg" % OS.get_process_id()
var carpeta := "user://prueba_fotos_%d" % OS.get_process_id()

var musica := "user://prueba_musica_%d.cfg" % OS.get_process_id()

func _initialize() -> void: run()

func ver(bien: bool, que: String) -> void:
	print("   ", "ok     " if bien else "FALLA  ", que)
	if not bien: fallas.append(que)

func esperar(s: float) -> void:
	for i in int(s * 60): await process_frame

func botones() -> Array:
	return m.menu.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree() and b.focus_mode != 0)

func palabras() -> Array: return botones().map(func(b): return b.palabra)

func tocar(palabra: String) -> void:
	for b in botones():
		if b.palabra == palabra:
			b.pressed.emit()
			return
	ver(false, "no esta '%s' en %s" % [palabra, palabras()])

func run() -> void:
	var Menu: GDScript = load("res://luna/menu.gd")
	Menu.archivo = archivo
	Fotos.carpeta = carpeta
	Musica.archivo = musica
	change_scene_to_file("res://explorar.tscn")
	await esperar(1.5)
	m = current_scene
	ver(m.en_titulo and m.menu.pagina == "titulo" and palabras() == ["Explore", "Album", "Options", "Exit"], "arranca en el titulo: " + str(palabras()))
	ver(Mundo.radio > 0.0, "con el planetita ya puesto detras")
	horno()
	var antes := Time.get_ticks_msec()
	var escena: Node = m
	tocar("Explore")
	await process_frame
	ver(current_scene == escena and Time.get_ticks_msec() - antes < 300, "Explore no carga nada (%d ms)" % (Time.get_ticks_msec() - antes))
	await esperar(2.5)
	ver(not m.en_titulo and m.listo and m.cam.position.distance_to(m.mundo.en(0, 9.0, 1.45)) < 0.1, "la camara baja hasta donde se camina")
	relieve()
	print("LA VUELTA AL MUNDO")
	# Por las sendas, hacia el fondo, y de vuelta por el puente.
	await camino([Vector2(0, 20), Vector2(0, 34), Vector2(1, 44), Vector2(-3.4, 51), Vector2(-3, 57), Vector2(-16, 68), Vector2(-34, 84), Vector2(-17, 91), Vector2(0, 97), Vector2(10, 114), Vector2(21, 128), Vector2(22, 131), Vector2(22, 148), Vector2(22, 165), Vector2(14, 176), Vector2(0, 180), Vector2(0, 169)], Vector2(0, 160), "hacia el fondo")
	# De costado: pergamino, el filo del mapa y la loma verde.
	await camino([Vector2(0, 194), Vector2(1, 204), Vector2(7, 210), Vector2(24, 206), Vector2(45, 200), Vector2(68, 196), Vector2(90, 196), Vector2(114, 200), Vector2(140, 205), Vector2(155, 208), Vector2(160, 194), Vector2(160, 169)], Vector2(160, 160), "de costado")
	await al_azar()
	await brujula()
	print("FOTOS")
	await todas()
	await gestos()
	await cintas()
	await instantanea()
	await pausa()
	print("SALIR")
	m.pausar()
	await esperar(0.4)
	tocar("Exit to main menu")
	await esperar(1.5)
	m = current_scene
	ver(m.en_titulo and m.menu.pagina == "titulo" and not paused, "vuelve al titulo")
	ver(Mundo.radio > 0.0 and m.brujula.visible == false, "con el planetita detras y sin brujula")
	ver(m.mundo.gestos.all(func(g): return g.hace != "cinta"), "lo que ya se tiene no vuelve a aparecer")
	limpiar()
	print("RESULTADO: ", "TODO OK" if fallas.is_empty() else "FALLA " + str(fallas))
	quit(0 if fallas.is_empty() else 1)

func limpiar() -> void: # solo lo que hizo esta prueba
	if FileAccess.file_exists(musica): DirAccess.remove_absolute(ProjectSettings.globalize_path(musica))
	if FileAccess.file_exists(archivo): DirAccess.remove_absolute(ProjectSettings.globalize_path(archivo))
	if DirAccess.dir_exists_absolute(carpeta):
		for f in DirAccess.get_files_at(carpeta): DirAccess.remove_absolute(ProjectSettings.globalize_path(carpeta + "/" + f))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(carpeta))

func horno() -> void: # las plantas guardadas tienen que ser las que saldrian hoy
	var hecho: Dictionary = load(Valle.HORNO).get_meta("pasto")
	ver(hecho == m.mundo.sortear_pasto(), "pasto.res esta al dia")

func relieve() -> void:
	print("RELIEVE")
	var v: Valle = m.mundo
	var peor := 0.0
	for i in 640:
		var s := -80.0 + i * 0.25
		peor = maxf(peor, absf(v.altura(79.999, s) - v.altura(-80.0, s)))
		peor = maxf(peor, absf(v.altura(s, 115.999) - v.altura(s, -44.0)))
	ver(peor < 0.01, "el mapa se cierra sin escalon (%.4f m)" % peor)
	peor = -INF
	for i in 640: # ahi cambia la cuenta de una orilla a la otra
		var s := -80.0 + i * 0.25
		peor = maxf(peor, maxf(v.altura(s, -9.999), v.altura(s, -10.001)))
	ver(peor < -0.2, "la union del lecho queda bajo el agua (%.2f m)" % peor)
	peor = 0.0
	var ojo := Vector3(30, 4, 50)
	for i in 300:
		var p := ojo + Vector3(randf_range(-70, 70), randf_range(-5, 12), randf_range(-70, 70))
		peor = maxf(peor, Mundo.enderezar(Mundo.doblar(p, ojo), ojo).distance_to(p))
	ver(peor < 0.01, "doblar y enderezar se deshacen (%.4f m)" % peor)

func adentro() -> float: # cuanto se metio en algo que no se atraviesa
	var peor := 0.0
	for b: Vector3 in m.mundo.bultos:
		peor = maxf(peor, b.z - Valle.corta(Vector2(m.cam.position.x - b.x, m.cam.position.z - b.y)).length())
	return peor

func camino(puntos: Array, fin: Vector2, nombre: String) -> void:
	var salto := 0.0
	var sube := 0.0
	var mojado := 0
	var metido := 0.0
	var zonas := {}
	Input.action_press("adelante")
	Input.action_press("correr")
	for q: Vector2 in puntos:
		var llego := false
		var cruza := 0.0
		var antes := INF
		for i in 900:
			var p: Vector3 = m.cam.position
			var va := q - Vector2(p.x, p.z)
			if va.length() < 1.3:
				llego = true
				break
			if i % 30 == 0: # trabado contra algo: lo rodea, como cualquiera
				cruza = 0.9 if va.length() > antes - 0.8 and cruza == 0.0 else 0.0
				antes = va.length()
			m.yaw = atan2(-va.x, -va.y) + cruza
			await process_frame
			var d: Vector3 = m.cam.position - p
			salto = maxf(salto, Vector2(d.x, d.z).length())
			sube = maxf(sube, absf(d.y))
			mojado += int(not m.mundo._pisable(m.cam.position))
			metido = maxf(metido, adentro())
			zonas[Valle.zona(Vector2(p.x, p.z))] = true
		if not llego:
			ver(false, "%s: no llega a %s, queda en %s" % [nombre, q, m.cam.position])
			break
	Input.action_release("adelante")
	Input.action_release("correr")
	await esperar(0.5)
	var lejos := (Vector2(m.cam.position.x, m.cam.position.z) - fin).length()
	ver(lejos < 14.0, "%s: da la vuelta y llega al mismo lugar (%s), por %d zonas" % [nombre, Valle.doblez(m.cam.position), zonas.size()])
	ver(salto < 0.16 and sube < 0.16, "sin saltos (%.3f m de costado, %.3f de alto por cuadro)" % [salto, sube])
	ver(mojado == 0 and metido < 0.02, "ni pisa el agua ni atraviesa nada (%d, %.2f m)" % [mojado, metido])

func al_azar() -> void:
	print("AL AZAR")
	seed(5)
	var peor := 0.0
	var mojado := 0
	var metido := 0.0
	var alto := 0.0
	for tramo in 24:
		for a in ["adelante", "atras", "izquierda", "derecha", "correr"]: Input.action_release(a)
		Input.action_press(["adelante", "adelante", "izquierda", "derecha", "atras"][randi() % 5])
		if randf() < 0.6: Input.action_press("correr")
		m.yaw = randf() * 90.0 - 45.0
		if tramo % 4 == 0: # desde cualquier parte, tambien muy lejos: el mapa se repite
			var p := Vector2(randf_range(-400, 400), randf_range(-400, 400))
			while not m.mundo._pisable(Vector3(p.x, 0, p.y)): p.x += 1.0; p.y += 0.7
			m.cam.position = m.mundo.en(p.x, p.y, 1.45)
			for k in 30: m.cam.position = m.mundo.acomodar(m.cam.position, m.cam.position)
			await esperar(0.7)
		for i in 90:
			var p: Vector3 = m.cam.position
			await process_frame
			peor = maxf(peor, Vector2(m.cam.position.x - p.x, m.cam.position.z - p.z).length())
			mojado += int(not m.mundo._pisable(m.cam.position))
			metido = maxf(metido, adentro())
			alto = maxf(alto, absf(m.cam.position.y - 1.45 - m.mundo.piso(m.cam.position)))
	for a in ["adelante", "atras", "izquierda", "derecha", "correr"]: Input.action_release(a)
	ver(peor < 0.35 and mojado == 0 and metido < 0.05 and alto < 1.0, "36 s a los tumbos: paso %.2f m, en el agua %d, adentro de algo %.2f m, altura de ojos corrida %.2f m" % [peor, mojado, metido, alto])

## Lo que marca la brujula contra lo que ve la camara de verdad, desde cualquier parte y mirando a cualquier lado.
func brujula() -> void:
	print("BRUJULA")
	seed(11)
	var b: Brujula = m.brujula
	var peor := 0.0
	var tapados := 0
	var mal := 0
	var en := {}
	for k in 40:
		var p: Vector2 = Valle.CENTROS[k % 6] + Vector2(randf_range(-14, 14), randf_range(-14, 14)) + Vector2(randi_range(-2, 2), randi_range(-2, 2)) * Valle.LADO
		while not m.mundo._pisable(Vector3(p.x, 0, p.y)): p += Vector2(1.0, 0.7)
		m.cam.position = m.mundo.en(p.x, p.y, 1.45)
		m.yaw = randf_range(-7.0, 7.0)
		await esperar(1.1)
		p = Vector2(m.cam.position.x, m.cam.position.z)
		en[b.zona] = true
		mal += int(b.zona != Valle.zona(p) or not b.vistas.has(b.zona) or not b.visible or b._aca[b.zona] < 1.0)
		for i in 6:
			if i == b.zona: continue
			var h := Brujula.hacia(i, p)
			mal += int(Valle.zona(p + h) != i or h.length() > Brujula.LEJOS) # caminando para ahi se llega
			var q: Vector3 = m.cam.global_transform.affine_inverse() * Vector3(p.x + h.x, m.cam.position.y, p.y + h.y)
			var n := b.lugar(i)
			var va := Vector2(n.x, -n.y * sin(Brujula.ALZADA) - n.z * cos(Brujula.ALZADA)) # del dibujo al suelo
			if h.length() > 0.5: peor = maxf(peor, absf(angle_difference(atan2(q.x, -q.z), atan2(va.x, va.y))))
			tapados += int(n.z < 0.0 or b._ve[i] < 1.0)
	ver(en.size() == 6 and mal == 0, "dice bien donde se esta, en las %d zonas" % en.size())
	ver(rad_to_deg(peor) < 0.5, "cada zona queda hacia donde marca (error de %.3f grados)" % rad_to_deg(peor))
	ver(tapados == 0, "ninguna queda escondida detras de la bola")
	m.alza = 1.0
	Input.action_press("sostener")
	m._con = "camara"
	m._apretado = 1.0
	await esperar(0.3)
	ver(not b.visible, "se guarda al levantar la camara")
	m._con = ""
	Input.action_release("sostener")
	await esperar(0.6)
	ver(b.visible, "y vuelve")

## Para cada cosa de la lista: un lugar pisable desde donde entra en la foto, y la foto.
func todas() -> void:
	m.set_process(false)
	var cam: Camera3D = m.cam
	for f: Array in Fotos.LISTA:
		var id: String = f[0]
		var noche := id in ["moon", "fireflies"]
		m.hora = 0.40
		if noche and m.buscar_foco() == id: ver(false, id + " de dia")
		m.hora = 0.82 if noche else 0.40
		m.mundo._borrar = 0.0
		m.mundo._lejos_t = 0.0
		var bien := false
		for intento in 900:
			var blanco := _blanco(id, intento)
			var d := 0.8 + 21.0 * pow(fposmod(intento * 0.618, 1.0), 1.6)
			var ang := intento * 2.4
			var p := blanco + Vector3(sin(ang) * d, 0, cos(ang) * d)
			if id == "moon": p = m.mundo.en(-50, 40)
			if not m.mundo._pisable(p) or m.mundo.acomodar(p, p).distance_to(p) > 0.01: continue
			p.y = m.mundo.piso(p) + 1.45
			m.mundo.acercar(p)
			var ve: Vector3 = Mundo.doblar(m.mundo.cerca(blanco), p) if id != "moon" else p + m.mundo.luna_dir * 60.0
			if ve.distance_to(p) < 0.3 or absf((ve - p).normalized().y) > 0.97: continue
			cam.fov = [56.0, 40.0, 24.0][intento % 3]
			cam.look_at_from_position(p, ve)
			if m.buscar_foco() == id:
				bien = true
				break
		if bien:
			await m.sacar()
			bien = Fotos.tiene(id) and m._encontradas.has(id)
		if not bien: ver(false, "no se puede fotografiar " + id)
	ver(Fotos.cuantas() == Fotos.LISTA.size() and Fotos.rollo().size() == Fotos.LISTA.size(), "%d de %d, a pie y guardadas" % [Fotos.cuantas(), Fotos.LISTA.size()])
	ver(Fotos.LISTA.all(func(f: Array) -> bool: return ResourceLoader.exists("res://luna/vistas/%s.webp" % f[0])), "cada una tiene su dibujo en el album")
	m.set_process(true)

func _blanco(id: String, n: int) -> Vector3:
	if id.begins_with("fly"): return m.mariposas.lugar[id.trim_prefix("fly").to_int() * Mariposas.POR_ESPECIE + n % Mariposas.POR_ESPECIE]
	if id.begins_with("fish") or id == "school":
		var cuales: Array = range(m.peces.lugar.size()).filter(func(i: int) -> bool: return id == "school" or m.peces.tipo[i] == id.trim_prefix("fish").to_int())
		return m.peces.lugar[cuales[n % cuales.size()]]
	if id == "moon": return Vector3.ZERO
	var s: Array = m.mundo.sujetos[id]
	return (s[0].global_position + (Vector3(0, 1.1, 0) if id == "deer" else Vector3.ZERO)) if s[0] is Node3D else s[0]

func parar_ante(g: Dictionary) -> bool:
	var p: Vector3 = g.en.global_position if g.en is Node3D else m.mundo.cerca(g.en)
	for i in 60:
		var q := p + Vector3(sin(i * 2.4), 0, cos(i * 2.4)) * (0.9 + 0.02 * i)
		if not m.mundo._pisable(q) or m.mundo.acomodar(q, q).distance_to(q) > 0.01: continue
		q.y = m.mundo.piso(q) + 1.45
		m.cam.position = q
		var va := (p - q).normalized()
		m.yaw = atan2(-va.x, -va.z)
		m.pitch = asin(va.y)
		await esperar(0.6)
		if m._gesto == g: return true
	return false

func gestos() -> void:
	print("GESTOS")
	for g: Dictionary in m.mundo.gestos.filter(func(x): return x.hace != "cinta"):
		m.sentada = false
		m.vel = Vector3.ZERO
		if not await parar_ante(g):
			ver(false, "no se llega a: %s %s" % [g.palabra, g.en])
			continue
		var antes: int = m.fotos
		Input.action_press("sostener")
		await esperar(0.7)
		Input.action_release("sostener")
		await esperar(1.6)
		match g.hace:
			"sentarse":
				var h: float = m.hora
				ver(m.sentada and m.cam.position.distance_to(m.mundo.cerca(g.ojos)) < 0.05, "se sienta en %s" % Valle.doblez(m.cam.position))
				await esperar(1.0)
				ver(m.hora > h, "sentada, pasa la tarde")
				Input.action_press("adelante")
				await esperar(0.8)
				Input.action_release("adelante")
				ver(not m.sentada and m.mundo._pisable(m.cam.position) and adentro() < 0.05, "y se levanta caminando")
			"disco":
				ver(m.musica.medio == "vinilo" and Musica.tiene("eyes"), "suena el disco")
			"gato":
				ver(m._ronroneo.playing, "el gato ronronea")
		ver(m.fotos == antes, "sin sacar una foto de mas")
	# El mismo boton lejos de todo levanta la camara, y al soltar saca.
	m.cam.position = m.mundo.en(0, 27, 1.45)
	m.yaw = 0.0
	m.pitch = 0.6
	await esperar(0.5)
	var n: int = m.fotos
	Input.action_press("sostener")
	await esperar(0.8)
	ver(m.alza > 0.95 and m.cam.fov < 58.0, "sostener levanta la camara")
	Input.action_release("sostener")
	await esperar(0.8)
	ver(m.fotos == n + 1 and m.alza == 0.0, "soltar saca la foto")

func esperar_a(que: Callable, tope := 20.0) -> bool:
	for i in int(tope * 60):
		if que.call(): return true
		await process_frame
	return false

## Cada casete y cada disco se puede levantar a pie, suena donde tiene que sonar y queda guardado.
func cintas() -> void:
	print("CASETES Y DISCOS")
	var mu: Musica = m.musica
	var canal := func(nombre: String) -> bool: return mu._cancion.playing and mu._cancion.bus == nombre and mu.marcha == 1.0
	for f: Array in Musica.LISTA:
		ver(ResourceLoader.exists("res://luna/musica/%s.ogg" % f[0]) and ResourceLoader.exists("res://luna/musica/%s.webp" % f[0]), "%s tiene cancion y dibujo" % f[1])
	for b: String in ["Walkman", "Vinilo"]: ver(AudioServer.get_bus_effect_count(AudioServer.get_bus_index(b)) >= 5, "el canal %s tiene sus efectos" % b)
	m.tocar_walkman()
	ver(mu.medio == "vinilo" and not m.bolsillo.se_ve(), "sin casetes la tecla no hace nada")
	for g: Dictionary in m.mundo.gestos.filter(func(x): return x.hace == "cinta"):
		m.sentada = false
		m.vel = Vector3.ZERO
		if not await parar_ante(g):
			ver(false, "no se llega a: %s en %s" % [g.id, Valle.doblez(g.en.global_position)])
			continue
		await apretar(0.7)
		await process_frame
		if not Musica.tiene(g.id): print("      quedo: ", m._gesto.get("hace", "nada"), " ", m._con)
		ver(Musica.tiene(g.id) and not g.en.visible and not m.mundo.gestos.has(g), "se levanta %s en %s" % [g.id, Valle.doblez(m.cam.position)])
		if Musica.fila(g.id)[2] == "casete":
			ver(m.bolsillo.se_ve() and mu.medio == "casete", "y entra al Walkman")
			ver(await esperar_a(canal.bind("Walkman")), "suena en el canal del Walkman")
			ver(await esperar_a(func(): return not m.bolsillo.se_ve()), "y el Walkman se guarda solo")
	ver(Musica.LISTA.all(func(f): return Musica.tiene(f[0])), "estan los %d" % Musica.LISTA.size())
	var e := InputEventAction.new()
	e.action = "walkman"
	e.pressed = true
	m._unhandled_input(e)
	ver(mu.medio == "" and await esperar_a(func(): return not mu._ruido.playing), "la tecla lo para, y la cinta se frena")
	var quedo: float = mu._donde.get(Musica.casete, 0.0)
	m._unhandled_input(e)
	ver(quedo > 0.0 and await esperar_a(canal.bind("Walkman")) and mu._cancion.get_playback_position() >= quedo, "y sigue por donde iba (%.1f s)" % quedo)
	# El tocadiscos, ya con dos discos.
	for paso: Array in [["disco", "olympus"], ["otro disco", "eyes"]]:
		var g: Dictionary = m.mundo.gestos.filter(func(x): return x.hace == paso[0])[0]
		ver(await parar_ante(g), "se llega a: " + g.palabra)
		await apretar(0.7)
		ver(await esperar_a(canal.bind("Vinilo")) and Musica.sonando == paso[1], "suena %s en el canal del vinilo" % paso[1])
	m.cam.position = m.mundo.en(-50, 40, 1.45)
	await esperar(0.5)
	ver(mu._cancion.volume_db < -60.0, "lejos no se escucha (%.0f dB)" % mu._cancion.volume_db)
	mu._cancion.stop()
	mu._cancion.finished.emit()
	ver(await esperar_a(func(): return mu._cancion.playing), "cuando termina, vuelve a empezar")
	# El album: un casete suena desde ahi, tambien en pausa.
	m.pausar()
	m.menu.abrir("fotos")
	m.menu.album.par = Album.MUSICA
	m.menu.album.mostrar()
	var piezas: Array = m.menu.album.find_children("*", "Button", true, false).filter(func(b): return b is Album.Pieza)
	ver(piezas.size() == Musica.LISTA.size() and piezas.all(func(b): return b.vivida), "el album los muestra a todos")
	piezas[0].pressed.emit()
	ver(await esperar_a(canal.bind("Walkman")) and Musica.sonando == Musica.LISTA[0][0], "y desde ahi suena, en pausa")
	m.menu.album.par = 0
	m.seguir()
	await esperar(0.3)
	Musica._leido = "" # como al abrir el juego de nuevo
	ver(Musica.LISTA.all(func(f): return Musica.tiene(f[0])) and Musica.casete == "stoneman" and Musica.plato == "eyes", "queda guardado")
	mu.parar()

func apretar(s: float) -> void:
	Input.action_press("sostener")
	await esperar(s)
	Input.action_release("sostener")

## La camara en la mano: sale la foto, se revela y se va, sin saltos; y se puede volver a sacar en cualquier momento.
func instantanea() -> void:
	print("INSTANTANEA")
	var v: Visor = m.visor
	await esperar(8.0)
	ver(not v._vista.visible and v._mano.render_target_update_mode == SubViewport.UPDATE_DISABLED, "guardada no gasta nada")
	await apretar(0.8)
	var salto := 0.0
	var gira := 0.0
	var sono := false
	var vio := {}
	var antes := {}
	for i in 470:
		await process_frame
		sono = sono or m._motor.playing
		for n: Node3D in [v._camara, v._foto]:
			if not n.visible:
				antes.erase(n)
				continue
			vio[n] = true
			if antes.has(n):
				salto = maxf(salto, n.position.distance_to(antes[n].origin))
				gira = maxf(gira, n.basis.get_rotation_quaternion().angle_to(antes[n].basis.get_rotation_quaternion()))
			antes[n] = n.transform
	ver(vio.size() == 2 and sono, "la camara escupe la foto, y suena")
	ver(salto < 0.22 and gira < 0.20, "sin saltos (%.3f y %.3f por cuadro)" % [salto, gira])
	ver(not v._vista.visible and v._papel.get_shader_parameter("revela") == 1.0 and v._papel.get_shader_parameter("escribe") == 1.0, "se revela entera y se va")
	var n: int = m.fotos
	var encima := 0
	for espera: float in [0.05, 0.25, 0.5, 1.2, 1.7, 2.6, 5.0]: # apurada
		await apretar(0.7)
		await esperar(espera)
		Input.action_press("sostener")
		for i in 45:
			await process_frame
			encima += int(v.alza >= 1.0 and v._t > 0.6 and v._camara.visible)
		Input.action_release("sostener")
		await esperar(1.0)
	ver(m.fotos == n + 14 and encima == 0, "14 fotos seguidas en 14, y la camara nunca tapa el visor (%d)" % encima)
	await esperar(8.0)

func pausa() -> void:
	print("PAUSA")
	m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await esperar(0.5)
	ver(paused and palabras() == ["Resume game", "Album", "Settings", "Exit to main menu"], "perder la ventana pausa: " + str(palabras()))
	tocar("Album")
	var al: Album = m.menu.album
	await esperar(0.5)
	ver(al.visible and al._va == 1 and al._u > 0.1 and al._u < 0.5, "el album se va abriendo (%.2f)" % al._u)
	var tecla := InputEventKey.new()
	tecla.physical_keycode = KEY_ENTER
	tecla.keycode = KEY_ENTER
	tecla.pressed = true
	root.push_input(tecla)
	ver(is_equal_approx(al._u, Album.LEIBLE) and al.par == 0 and m.menu.pagina == "fotos", "una tecla lo termina de abrir, y no aprieta nada")
	await esperar(0.6)
	ver(al._va == 0 and al._mesa.modulate.a == 1.0 and al._libro.render_target_update_mode == SubViewport.UPDATE_DISABLED, "abierto, el libro ya no se dibuja")
	var vistas := 0
	for i in 30:
		vistas = maxi(vistas, i + 1)
		if "Next" not in palabras(): break
		var b: Array = botones().filter(func(x): return x.palabra == "Next")
		if b[0].disabled: break
		tocar("Next")
		await esperar(0.1)
	ver(m.menu.pagina == "fotos" and vistas >= 8, "el album pasa %d hojas" % vistas)
	tocar("Back")
	await esperar(0.3)
	ver(m.menu.pagina == "pausa" and al.visible and al._va == -1 and botones().all(func(b): return not al.is_ancestor_of(b)), "y vuelve a la pausa mientras se cierra")
	await esperar(0.8)
	ver(not al.visible and al._u == 0.0, "se cierra del todo")
	tocar("Album")
	await esperar(0.3)
	m.menu.atras()
	await esperar(1.0)
	ver(m.menu.pagina == "pausa" and not al.visible, "arrepentirse a mitad de camino tambien lo cierra")
	tocar("Resume game")
	await esperar(0.3)
	ver(not paused and not m.menu.visible, "sigue")
	# Con la tecla, en pleno juego.
	var q := InputEventAction.new()
	q.action = "album"
	q.pressed = true
	root.push_input(q)
	await esperar(0.5)
	ver(paused and m.menu.pagina == "fotos" and al._en_mano and al._va == 1 and al._u > 0.1, "la tecla saca el album, animado")
	await esperar(2.0)
	ver(al._va == 0 and al._mesa.modulate.a == 1.0 and "Back" in palabras(), "y queda abierto")
	root.push_input(q)
	await esperar(0.2)
	ver(not paused and m.menu.pagina == "" and al.visible and al._va == -1, "la misma tecla lo guarda, y ya se puede caminar")
	root.push_input(q)
	await esperar(0.1)
	ver(paused and al._va == 1 and al._u > 0.3, "si se arrepiente, se vuelve a abrir desde ahi (%.2f)" % al._u)
	m.menu.atras()
	await esperar(1.2)
	ver(not paused and not al.visible and not m.menu.visible, "guardado del todo")
	m.pausar()
	ver(m.menu.pagina == "pausa" and m.menu.visible, "y la pausa sigue andando")
	m.seguir()
	await esperar(0.2)
	ver(not paused and not m.menu.visible, "sigue")
