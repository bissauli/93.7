extends SceneTree
# El juego sin ventana: del titulo al planetita, la vuelta entera caminando hacia los dos lados, las 34 fotos sacadas
# desde donde se puede llegar a pie, sentarse, los casetes, el gato, la pausa, el album y la salida.
# Las fotos van a una carpeta propia: nunca se tocan las de quien juega.
var m
var fallas: Array[String] = []
var archivo := "user://prueba_x_%d.cfg" % OS.get_process_id()
var raiz := "user://prueba_%d/" % OS.get_process_id()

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

## La llegada desde el agua la prueba test_vuelta: aca se la saltea.
func saltear() -> void:
	await esperar(2.0)
	if m.origen == null: return ver(false, "la partida nueva empieza en el agua")
	m._saltear()
	await esperar(3.5)

func run() -> void:
	var Menu: GDScript = load("res://luna/menu.gd")
	Menu.archivo = archivo
	Partidas.raiz = raiz
	Partidas.papelera = false
	change_scene_to_file("res://explorar.tscn")
	await esperar(1.5)
	m = current_scene
	ver(m.en_titulo and m.menu.pagina == "titulo" and palabras() == ["Explore", "Saves", "Album", "Options", "Exit"], "arranca en el titulo: " + str(palabras()))
	ver(Mundo.radio > 0.0, "con el planetita ya puesto detras")
	horno()
	var antes := Time.get_ticks_msec()
	var escena: Node = m
	tocar("Explore")
	await process_frame
	ver(current_scene == escena and Time.get_ticks_msec() - antes < 300, "Explore no carga nada (%d ms)" % (Time.get_ticks_msec() - antes))
	await saltear()
	ver(not m.en_titulo and m.listo and m.mundo.de_madera(m.cam.position), "se empieza en el muelle")
	relieve()
	print("LA VUELTA AL MUNDO")
	# Por las sendas, hacia el fondo, y de vuelta por el puente.
	await camino([Vector2(0, 20), Vector2(0, 34), Vector2(1, 44), Vector2(-3.4, 51), Vector2(-3, 57), Vector2(-16, 68), Vector2(-34, 84), Vector2(-17, 91), Vector2(0, 97), Vector2(10, 114), Vector2(21, 128), Vector2(22, 131), Vector2(22, 148), Vector2(22, 165), Vector2(14, 176), Vector2(0, 180), Vector2(0, 169)], Vector2(0, 160), "hacia el fondo")
	# De costado: pergamino, el filo del mapa y la loma verde.
	await camino([Vector2(0, 194), Vector2(1, 204), Vector2(7, 210), Vector2(24, 206), Vector2(45, 200), Vector2(68, 196), Vector2(90, 196), Vector2(114, 200), Vector2(140, 205), Vector2(155, 208), Vector2(160, 194), Vector2(160, 169)], Vector2(160, 160), "de costado")
	await al_azar()
	await brujula()
	await guia()
	print("FOTOS")
	m._buscar_foto("dock")
	await todas()
	ver(m.guia == "" and m.brujula.busca == "" and m.menu.album.guiando == "", "sacada la que se buscaba, la brujula la suelta")
	await cintas()
	await gestos()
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
	await partidas()
	limpiar()
	print("RESULTADO: ", "TODO OK" if fallas.is_empty() else "FALLA " + str(fallas))
	quit(0 if fallas.is_empty() else 1)

func limpiar() -> void: # solo lo que hizo esta prueba
	Partidas._tirar(raiz.trim_suffix("/"))
	if FileAccess.file_exists(archivo): DirAccess.remove_absolute(ProjectSettings.globalize_path(archivo))

## Empezar otra, volver a la primera y borrar: ninguna toca a las demas.
func partidas() -> void:
	print("PARTIDAS")
	var de_antes: int = Fotos.rollo().size()
	var filas := func() -> Array: return botones().filter(func(b): return b is Piezas.Renglon and b.palabra.begins_with("Save ")).map(func(b): return [b.palabra, b.lado])
	var borrar := func(i: int) -> void:
		botones().filter(func(b): return b is Piezas.Pie and b.palabra == "Delete")[i].pressed.emit()
	tocar("Saves")
	await esperar(0.4)
	ver(filas.call() == [["Save 1", "%d photos, 5 tapes" % de_antes]] and de_antes > 30, "lo jugado es la primera: %s" % [filas.call()])
	tocar("New save")
	await esperar(1.5)
	m = current_scene
	await saltear()
	ver(m.listo and not m.en_titulo and Partidas.actual == 2 and Fotos.rollo().is_empty() and m._encontradas.is_empty(), "la nueva empieza sola y sin nada")
	ver(m.mundo.gestos.filter(func(g): return g.hace == "cinta").size() == 5 and Musica.casete == "", "con los cinco casetes en su lugar")
	Musica.encontrar("bones")
	m.salir()
	await esperar(1.5)
	m = current_scene
	ver(Partidas.actual == 2 and m.en_titulo and Musica.tiene("bones") and not Musica.tiene("tired"), "al titulo y sigue siendo la 2")
	tocar("Saves")
	await esperar(0.4)
	ver(filas.call() == [["Save 1", "%d photos, 5 tapes" % de_antes], ["Save 2", "0 photos, 1 tape"]], "estan las dos: %s" % [filas.call()])
	tocar("Save 1")
	await esperar(4.0)
	m = current_scene
	ver(m.listo and Partidas.actual == 1 and Fotos.rollo().size() == de_antes and m._encontradas.size() == Fotos.LISTA.size() and Musica.tiene("tired"), "cargar la 1 trae todo")
	m.salir()
	await esperar(1.5)
	m = current_scene
	tocar("Saves")
	await esperar(0.4)
	borrar.call(1)
	await esperar(0.4)
	ver(m.menu.pagina == "borrar" and root.gui_get_focus_owner().palabra == "Keep it", "borrar pregunta antes, con Keep it elegido")
	tocar("Keep it")
	await esperar(0.4)
	ver(filas.call().size() == 2, "y arrepentirse no borra")
	borrar.call(1)
	await esperar(0.4)
	tocar("Delete")
	await esperar(0.4)
	ver(m.menu.pagina == "partidas" and filas.call().size() == 1 and not DirAccess.dir_exists_absolute(raiz + "saves/2") and Fotos.rollo().size() == de_antes, "borra solo la 2")
	for i in 5: ver(Partidas.nueva() == i + 2, "nueva %d" % (i + 2))
	ver(Partidas.nueva() == 0 and Partidas.actual == 6, "mas de seis no entran")
	m.menu.ir("partidas")
	await esperar(0.4)
	var pantalla := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	ver("New save" not in palabras() and botones().all(func(b): return pantalla.encloses(b.get_global_rect())), "con seis, entra todo en la hoja")
	Partidas.elegir(1)
	m.menu.ir("partidas")
	await esperar(0.4)
	borrar.call(0) # la que esta puesta
	await esperar(0.4)
	tocar("Delete")
	await esperar(1.5)
	m = current_scene
	ver(m.menu.pagina == "partidas" and Partidas.actual == 2 and filas.call().size() == 5 and not DirAccess.dir_exists_absolute(raiz + "photos"), "borrar la puesta pasa a la que sigue")
	for n: int in Partidas.lista(): Partidas.borrar(n)
	ver(Partidas.lista() == [1] and Partidas.nueva() == 1, "sin nada guardado, la nueva es la 1")
	m.menu.atras()
	await esperar(0.3)
	ver(m.menu.pagina == "titulo", "y Back vuelve al titulo")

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

## La que falta se elige en el album, y la brujula lleva hasta donde de verdad esta.
func guia() -> void:
	print("LA QUE FALTA")
	var al: Album = m.menu.album
	var cam: Camera3D = m.cam
	m.set_process(false)
	var mal: Array[String] = []
	var llega := 0
	for f: Array in Fotos.LISTA:
		var id: String = f[0]
		var noche := id in ["moon", "fireflies"]
		m.hora = 0.82 if noche else 0.40
		m.mundo._borrar = 0.0
		m.mundo._lejos_t = 0.0
		m._buscar_foto(id)
		cam.position = m.mundo.en(0, 20, 1.45)
		m.mundo.acercar(cam.position)
		# Se camina hacia donde dice la brujula, a saltos, hasta tenerla a unos metros.
		var q: Vector3
		var d := Vector2.ZERO
		for paso in 80:
			q = m._adonde(id)
			d = Valle.corta(Vector2(q.x - cam.position.x, q.z - cam.position.z))
			if id == "moon" or d.length() < 7.0: break
			cam.position += Vector3(d.x, 0, d.y).limit_length(3.0)
			m.mundo.acercar(cam.position)
		cam.position.y = m.mundo.piso(cam.position) + 1.45
		m.mundo.acercar(cam.position)
		var yaw := atan2(-d.x, -d.y)
		m.brujula.hacia_la_foto(d, yaw, 1.0)
		var g := Brujula.girado(m.brujula._foto_va, yaw)
		var alto: float = (q if id == "moon" else m.mundo.visto(q)).y - cam.position.y
		cam.rotation = Vector3(atan2(alto, maxf(d.length(), 0.5)), yaw, 0)
		cam.fov = 64.0
		var s: Array = m.donde(id)
		var ve: bool = not s.is_empty() and (-cam.global_basis.z).dot(((s[0] as Vector3) - cam.position).normalized()) > 0.9
		m._buscar_cerca()
		var bien: bool = absf(g.x) < 0.01 and g.y > 0.0 and ve and m.visor.cerca.has(id) and m.brujula._foto_mira == 1.0
		if bien: llega += 1
		else: mal.append("%s (%.1f m, ve %s, marca %s)" % [id, d.length(), ve, m.visor.cerca.has(id)])
	ver(mal.is_empty(), "siguiendo la brujula se llega a las %d%s" % [llega, "" if mal.is_empty() else ": faltan " + ", ".join(mal)])
	m.hora = 0.40
	var a_la_colina: Vector3 = m._adonde("moon")
	ver(Valle.zona(Vector2(a_la_colina.x, a_la_colina.z)) == 5, "de dia, la de la luna espera en la colina")
	ver(Fotos.LISTA.all(func(f: Array) -> bool: return Fotos.cuando(f[0]) != ""), "todas dicen cuando")
	m._buscar_foto("")
	m.yaw = 0.0
	cam.position = m.mundo.en(0, 20, 1.45)
	m.set_process(true)
	await esperar(0.3)
	al._mirar("moon")
	ver(al.find_children("*", "Button", true, false).all(func(b) -> bool: return not (b is Piezas.Tocable) or b.palabra != "Take me there"), "sin estar jugando no ofrece llevarte")
	al.uno = ""
	var sabia: bool = m.menu.sabe_album
	m.sacar_album()
	await esperar(Album.ABRE + 0.6)
	al.par = 5
	al.mostrar()
	var lapiz: Array = al.find_children("*", "Button", true, false).filter(func(b) -> bool: return b is Cuaderno.Polaroid and b.id == "moon")
	ver(lapiz.size() == 1, "la que falta se puede tocar")
	if lapiz.size(): lapiz[0].pressed.emit()
	ver(al.uno == "moon" and "Take me there" in palabras(), "de cerca, dice que hace falta y ofrece llevarte: " + str(palabras()))
	tocar("Take me there")
	await esperar(0.7)
	ver(not paused and m.guia == "moon" and m.brujula.busca == Fotos.fila("moon")[1] and m.brujula._foto_ve == 1.0, "se cierra y la brujula la busca")
	m.sacar_album()
	await esperar(Album.ABRE + 0.6)
	al._mirar("moon")
	tocar("Stop looking")
	await esperar(2.2)
	ver(not paused and m.guia == "" and m.brujula.busca == "", "y se la puede soltar")
	m.menu.sabe_album = sabia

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
	for g: Dictionary in m.mundo.gestos.filter(func(x): return x.hace not in ["cinta", "dejar"]):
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

## Cada casete esta en su lugar, se puede levantar a pie, suena y queda guardado.
func ballena(cinta: Dictionary) -> void:
	var b: Ballena = m.mundo._ballena
	var g: Dictionary = m.mundo.gestos.filter(func(x): return x.hace == "ballena")[0]
	ver(b.abre == 0.0 and not cinta.en.is_visible_in_tree() and not await parar_ante(cinta), "la ballena duerme con la boca cerrada: el casete no se ve ni se agarra")
	ver(await parar_ante(g), "se le llega a la cabeza")
	await apretar(0.7)
	ver(await esperar_a(func(): return b.abre >= 1.0) and cinta.en.is_visible_in_tree(), "la tocan y abre la boca: ahi estan")
	var piso := INF
	for mi: MeshInstance3D in b.mandibula.find_children("*", "MeshInstance3D", true, false):
		var c: AABB = mi.global_transform * mi.get_aabb()
		piso = minf(piso, c.position.y)
	print("      la mandibula abierta baja hasta ", snappedf(piso - b.global_position.y, 0.01), " del centro de la ballena; el casete esta a ", snappedf(cinta.en.global_position.y - m.mundo.piso(cinta.en.global_position), 0.01), " del piso")
	ver(cinta.en.global_position.y > m.mundo.piso(cinta.en.global_position), "el casete queda arriba de la arena")
	var antes: Array = m.mundo.cuadro()
	b.abre = 0.0
	m.mundo.volver(0.0, m.cam.position, antes, antes, 0.0)
	ver(is_equal_approx(b.abre, 1.0), "y el Walkman, al rebobinar, se acuerda de la boca")
	m.mundo.volver(0.0, m.cam.position, antes.slice(0, 4), antes.slice(0, 4), 0.0)

func cintas() -> void:
	print("CASETES")
	var mu: Musica = m.musica
	var canal := func(nombre: String) -> bool: return mu._cancion.playing and mu._cancion.bus == nombre and mu.marcha == 1.0
	for f: Array in Musica.LISTA:
		ver(ResourceLoader.exists("res://luna/musica/%s.ogg" % f[0]) and ResourceLoader.exists("res://luna/musica/%s.webp" % f[0]), "%s tiene cancion y dibujo" % f[1])
	ver(AudioServer.get_bus_effect_count(AudioServer.get_bus_index("Walkman")) == 5 and AudioServer.get_bus_index("Vinilo") < 0, "el canal del Walkman tiene sus efectos")
	var lugar := {"stoneman": Valle.ORILLA, "olympus": Valle.PERGAMINO, "bones": Valle.MAREA, "eyes": Valle.GRIS, "tired": Valle.VERDE}
	var sueltos: Array = m.mundo.gestos.filter(func(x): return x.hace == "cinta")
	ver(sueltos.size() == 5 and sueltos.all(func(x):
		var p: Vector3 = Valle.doblez(x.en.global_position)
		return Valle.zona(Vector2(p.x, p.z)) == lugar[x.id]), "cada cancion esta en su lugar del mapa")
	var es: Estuche = m.menu.estuche
	var tecla := func() -> void: # como la F del teclado, por donde pasa de verdad
		var k := InputEventKey.new()
		k.physical_keycode = KEY_F
		k.pressed = true
		root.push_input(k)
		var k2 := k.duplicate()
		k2.pressed = false
		root.push_input(k2)
	Musica.sabe = false
	tecla.call()
	await esperar(0.6)
	ver(m.menu.pagina == "walkman" and es.visible and paused and es._botones.is_empty() and es._bocetos.size() == 5, "la F saca el Walkman vacio, y se ve lo que falta")
	tecla.call()
	await esperar(0.6)
	ver(m.menu.pagina == "" and not m.menu.visible and not paused, "la F lo guarda y se sigue jugando")
	Musica.sabe = false
	for g: Dictionary in m.mundo.gestos.filter(func(x): return x.hace == "cinta"):
		m.sentada = false
		m.vel = Vector3.ZERO
		if g.id == "bones": await ballena(g)
		if not await parar_ante(g):
			ver(false, "no se llega a: %s en %s" % [g.id, Valle.doblez(g.en.global_position)])
			continue
		await apretar(0.7)
		await process_frame
		if not Musica.tiene(g.id): print("      quedo: ", m._gesto.get("hace", "nada"), " ", m._con)
		ver(Musica.tiene(g.id) and not g.en.visible and not m.mundo.gestos.has(g), "se levanta %s en %s" % [g.id, Valle.doblez(m.cam.position)])
		ver(m.bolsillo.se_ve() and Musica.sonando == g.id, "y entra al Walkman")
		ver(await esperar_a(canal.bind("Walkman")), "suena en el canal del Walkman")
		ver(await esperar_a(func(): return not m.bolsillo.se_ve()), "y el Walkman se guarda solo")
	ver(Musica.LISTA.all(func(f): return Musica.tiene(f[0])), "estan los %d" % Musica.LISTA.size())
	# El Walkman en la mano: sus teclas y los casetes.
	tecla.call()
	await esperar(0.6)
	ver(es._botones.size() == 10 and es.walkman.tiene() == Musica.casete and Musica.sabe, "en la mano estan las 3 teclas, la perilla, el casete puesto y los 5 casetes")
	var puesta: Rect2 = es._botones[0].get_global_rect()
	var pantalla := Rect2(Vector2.ZERO, es.size)
	ver(es._botones.values().all(func(x): return not x.visible or pantalla.encloses(x.get_global_rect())) and puesta.size.x > 40.0, "todo entra en la pantalla")
	var visibles: Array = es._botones.values().filter(func(x): return x.visible)
	var pisan := 0
	for i in visibles.size():
		for j in i: pisan += int(visibles[i].get_global_rect().grow(-3.0).intersects(visibles[j].get_global_rect().grow(-3.0)))
	ver(pisan == 0 and visibles.size() == 9, "ninguno tapa a otro, y el que esta adentro no esta en la pila")
	# La perilla, con el mouse de verdad: rueda para bajar, arrastre para subir.
	var bus := AudioServer.get_bus_index("Walkman")
	var centro: Vector2 = es._botones[3].get_global_rect().get_center()
	var raton := func(boton: int, si: bool) -> void:
		var x := InputEventMouseButton.new()
		x.button_index = boton
		x.pressed = si
		x.button_mask = MOUSE_BUTTON_MASK_LEFT if si and boton == MOUSE_BUTTON_LEFT else 0
		x.position = centro
		x.global_position = centro
		root.push_input(x, true)
	for i in 20:
		raton.call(MOUSE_BUTTON_WHEEL_DOWN, true)
		raton.call(MOUSE_BUTTON_WHEEL_DOWN, false)
	ver(Musica.volumen == 0.0 and AudioServer.is_bus_mute(bus) and mu.auriculares() == 0.0 and es._cerca == 0.0, "la perilla abajo de todo lo deja mudo")
	raton.call(MOUSE_BUTTON_LEFT, true)
	var antes := 0.0
	var parejo := true
	for i in 13: # de a poco y saliendose de la perilla, como una mano
		var mueve := InputEventMouseMotion.new()
		mueve.position = centro + Vector2(0, -10 * (i + 1))
		mueve.global_position = mueve.position
		mueve.relative = Vector2(0, -10 * es.size.y / 720.0)
		mueve.button_mask = MOUSE_BUTTON_MASK_LEFT
		root.push_input(mueve, true)
		await process_frame
		parejo = parejo and Musica.volumen > antes
		antes = Musica.volumen
	ver(parejo, "sube parejo mientras se arrastra, aunque el mouse se salga de la perilla")
	raton.call(MOUSE_BUTTON_LEFT, false)
	await process_frame
	ver(absf(Musica.volumen - 0.5) < 0.02 and not AudioServer.is_bus_mute(bus) and absf(AudioServer.get_bus_volume_db(bus) + 12.0) < 0.8, "arrastrarla para arriba lo sube (%.2f)" % Musica.volumen)
	ver(es._giro.length() < 0.01 and absf(es.walkman.perilla.rotation.z) < 0.12, "gira la perilla y no el Walkman")
	Musica._leido = ""
	Musica.tiene("bones")
	ver(absf(Musica.volumen - 0.5) < 0.02, "el volumen queda guardado")
	es._botones[3].grab_focus()
	for q: Array in [[KEY_RIGHT, 0.56], [KEY_LEFT, 0.5]]: # y con las flechas
		for si: bool in [true, false]:
			var k := InputEventKey.new()
			k.keycode = q[0]
			k.physical_keycode = q[0]
			k.pressed = si
			root.push_input(k)
		ver(absf(Musica.volumen - q[1]) < 0.02 and es._botones[3].has_focus(), "las flechas lo mueven (%.2f)" % Musica.volumen)
	mu.poner_volumen(1.0)
	await lados(mu, es)
	es._botones[1].pressed.emit()
	ver(Musica.sonando == "" and await esperar_a(func(): return not mu._ruido.playing), "la tecla de parar lo para, y la cinta se frena")
	var quedo: float = mu._donde.get(Musica.casete, 0.0)
	es._botones[0].pressed.emit()
	ver(quedo > 0.0 and await esperar_a(canal.bind("Walkman")) and mu._cancion.get_playback_position() >= quedo, "la de tocar sigue por donde iba (%.1f s)" % quedo)
	await esperar(1.0)
	es._botones[2].pressed.emit()
	await esperar(0.3)
	ver(mu.carretes() < -1.0 and not mu._cancion.playing, "la de rebobinar hace girar los carretes para atras")
	ver(await esperar_a(canal.bind("Walkman")) and mu._cancion.get_playback_position() < 1.0, "y arranca desde el principio")
	for f: Array in Musica.LISTA.filter(func(x): return x[0] != Musica.casete):
		var salia: String = es.walkman.tiene()
		es._botones[f[0]].pressed.emit()
		ver(await esperar_a(canal.bind("Walkman")) and Musica.sonando == f[0] and Musica.casete == f[0], "se elige %s y suena" % f[1])
		ver(await esperar_a(func(): return es._t < 0.0) and es.walkman.tiene() == f[0] and es._cosas[salia].visible and not es._cosas[f[0]].visible and is_zero_approx(es.walkman.abre), "%s volvio a la pila y la tapa quedo cerrada" % salia)
	es._botones["stoneman"].pressed.emit() # dos seguidos, sin esperar
	await esperar(0.3)
	es._botones["bones"].pressed.emit()
	ver(await esperar_a(func(): return es._t < 0.0) and es.walkman.tiene() == "bones" and Musica.sonando == "bones", "elegir dos seguidos deja el ultimo")
	es._botones["stoneman"].pressed.emit()
	await esperar(0.2)
	es._girar(Vector2(PI, 0))
	await esperar(3.0)
	es._girar(Vector2(PI, 0))
	await esperar(0.1)
	ver(not es._botones[0].visible and es._botones.values().filter(func(x): return x.has_focus()).size() <= 1, "dado vuelta no hay teclas que apretar")
	var nace := Mundo.cosa(Color(0.123, 0.456, 0.789)) # algo creado en pausa
	ver(nace.get_shader_parameter("dia") == m._dia() and nace.next_pass.get_shader_parameter("tarde") == m._tarde(), "lo que nace en pausa tiene la luz de la hora")
	tecla.call()
	await esperar(0.6)
	ver(not paused and not m.menu.visible and Musica.sonando != "", "se guarda y sigue sonando")
	mu._donde.clear()
	m.cam.position = m.mundo.en(-50, 40, 1.45) # lejos del banco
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
	piezas[1].pressed.emit()
	ver(await esperar_a(canal.bind("Walkman")) and Musica.sonando == Musica.LISTA[1][0], "y desde ahi suena, en pausa")
	m.menu.album.par = 0
	m.seguir()
	await esperar(0.3)
	Musica._leido = "" # como al abrir el juego de nuevo
	ver(Musica.LISTA.all(func(f): return Musica.tiene(f[0])) and Musica.casete == Musica.LISTA[1][0], "queda guardado")
	mu.parar()
	await lectura(mu)

## Leyendo el album desde el juego, sin casete: suena la de fondo, tapada, y se va al cerrarlo.
func lectura(mu: Musica) -> void:
	await esperar(2.0)
	ver(not mu._titulo.playing, "jugando no hay musica de fondo")
	var sabia: bool = m.menu.sabe_album # abrirlo aca no tiene que ensenarle la tecla a las pruebas que siguen
	m.sacar_album()
	await esperar(3.0)
	ver(m.menu.pagina == "fotos" and mu._titulo.playing and mu._titulo.bus == "Cuarto" and mu.puerta == 1.0, "al leer el album suena tapada")
	ver(absf(mu._titulo.volume_db - Musica.FUERZA_TAPADA) < 0.1, "a %.1f dB" % mu._titulo.volume_db)
	m.menu.atras()
	await esperar(2.0)
	ver(m.menu.pagina == "" and not mu._titulo.playing and mu.puerta == 0.0, "al cerrarlo se va")
	m.menu.sabe_album = sabia
	m.menu.guardar()

## Lado A (8 bits) y lado B (la original): se da vuelta y sigue en el mismo segundo.
func lados(mu: Musica, es: Estuche) -> void:
	var id := Musica.casete
	var cual := func() -> String: return mu._cancion.stream.resource_path
	var largos := true
	for f: Array in Musica.LISTA:
		var a: float = load("res://luna/musica/%s.ogg" % f[0]).get_length()
		largos = largos and Musica.hay_b(f[0]) and load("res://luna/musica/original/%s.ogg" % f[0]).get_length() >= a - 0.05
	ver(largos, "los cinco tienen lado B, y ninguno es mas corto que el A")
	mu._cancion.play(60.0)
	await esperar(0.2)
	ver(not Musica.en_b(id) and not cual.call().contains("original"), "arranca del lado A")
	for vez in 2:
		var antes := mu._cancion.get_playback_position()
		es._botones[Estuche.CASETE].pressed.emit()
		var sigue := true
		var salto := 0.0
		var max_vuelta := 0.0
		var era: String = cual.call()
		var ultima := antes
		while es._v >= 0.0:
			await process_frame
			sigue = sigue and mu._cancion.playing
			var ahora := mu._cancion.get_playback_position()
			if cual.call() != era:
				salto = ahora - ultima
				era = cual.call()
			ultima = ahora
			max_vuelta = maxf(max_vuelta, absf(es.walkman.vuelta))
		ver(sigue and Musica.sonando == id and Musica.en_b(id) == (vez == 0) and cual.call().contains("original") == (vez == 0), "se da vuelta al lado %s sin cortar la musica" % ("B" if vez == 0 else "A"))
		ver(absf(salto) < 0.15 and mu._cancion.get_playback_position() >= antes - 0.05 and antes >= 60.0, "y sigue en el mismo segundo (%.2f s, salto %.3f)" % [antes, salto])
		ver(max_vuelta > 1.2 and is_zero_approx(es.walkman.vuelta) and is_zero_approx(es.walkman.abre) and es.walkman.mete == 1.0, "el casete sale, gira y queda cerrado")
	# Parado: queda guardado por donde iba, y el otro lado arranca de ahi.
	mu.dar_vuelta(id)
	Musica._leido = ""
	ver(Musica.en_b(id), "el lado queda guardado")
	es._botones[1].pressed.emit()
	await esperar_a(func(): return not mu._ruido.playing)
	var quedo: float = mu._donde.get(id, 0.0)
	es._botones[Estuche.CASETE].pressed.emit()
	await esperar_a(func(): return es._v < 0.0)
	es._botones[0].pressed.emit()
	ver(await esperar_a(func(): return mu._cancion.playing) and not cual.call().contains("original") and quedo > 60.0 and mu._cancion.get_playback_position() >= quedo - 0.05, "parado, el otro lado sigue por donde iba (%.1f s)" % quedo)
	es._botones[Estuche.CASETE].pressed.emit() # guardar el Walkman a mitad de la vuelta no la pierde
	es._acabar_vuelta()
	ver(Musica.en_b(id) and es._v < 0.0, "interrumpida, la vuelta igual se hace")
	mu.dar_vuelta(id)
	es.walkman.marcar()
	await esperar_a(func(): return mu.marcha == 1.0)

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
	ver(paused and palabras() == ["Resume game", "Album", "Walkman", "Settings", "Exit to main menu"], "perder la ventana pausa: " + str(palabras()))
	tocar("Album")
	var al: Album = m.menu.album
	await esperar(0.5)
	ver(al.visible and al._va == 1 and al._u > 0.1 and al._u < 0.5, "el album se va abriendo (%.2f)" % al._u)
	var tecla := InputEventKey.new()
	tecla.physical_keycode = KEY_ENTER
	tecla.keycode = KEY_ENTER
	tecla.pressed = true
	var iba := al._u
	root.push_input(tecla)
	await process_frame
	ver(al._u - iba < 0.03 and al.par == 0 and m.menu.pagina == "fotos", "una tecla lo apura sin saltos, y no aprieta nada")
	await esperar(1.1)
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
	await arrastrar_hojas(al)
	tocar("Back")
	await esperar(0.3)
	ver(m.menu.pagina == "pausa" and al.visible and al._va == -1 and botones().all(func(b): return not al.is_ancestor_of(b)), "y vuelve a la pausa mientras se cierra")
	await esperar(1.8)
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
	m.menu.sabe_album = false
	await apretar(0.8) # una foto: al lado aparece la tecla, hasta que se la usa
	await esperar(0.2) # sale en el cuadro siguiente
	ver(m.visor.letra == "Q", "con la foto se ve la tecla del album (%s)" % m.visor.letra)
	root.push_input(q)
	ver(m.menu.sabe_album, "y despues ya la sabe")
	await esperar(0.5)
	ver(paused and m.menu.pagina == "fotos" and al._en_mano and al._va == 1 and al._u > 0.1, "la tecla saca el album, animado")
	await esperar(Album.ABRE - 0.8)
	ver(al._va == 1, "sin apuro tarda lo suyo")
	await esperar(0.5)
	ver(al._va == 0 and al._mesa.modulate.a == 1.0 and "Back" in palabras(), "y queda abierto")
	root.push_input(q)
	await esperar(0.2)
	ver(not paused and m.menu.pagina == "" and al.visible and al._va == -1, "la misma tecla lo guarda, y ya se puede caminar")
	root.push_input(q)
	await esperar(0.1)
	ver(paused and al._va == 1 and al._u > 0.3, "si se arrepiente, se vuelve a abrir desde ahi (%.2f)" % al._u)
	m.menu.atras()
	await esperar(2.0)
	ver(not paused and not al.visible and not m.menu.visible, "guardado del todo")
	m.pausar()
	ver(m.menu.pagina == "pausa" and m.menu.visible, "y la pausa sigue andando")
	m.seguir()
	await esperar(0.2)
	ver(not paused and not m.menu.visible, "sigue")

## Las hojas del album, agarradas con el mouse.
func arrastrar_hojas(al: Album) -> void:
	al._pasa.acabar()
	al.par = 2
	al._armar()
	await process_frame
	var raton := func(p: Vector2, antes: Vector2, boton: int) -> void: # 1 = aprieta, 0 = mueve, -1 = suelta
		var e: InputEventMouse = InputEventMouseMotion.new() if boton == 0 else InputEventMouseButton.new()
		if boton == 0:
			e.relative = p - antes
			e.velocity = e.relative * 60.0
		else:
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = boton == 1
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if boton >= 0 else 0
		e.position = p
		e.global_position = p
		root.push_input(e, true)
	var llevar := func(a: Vector2, b: Vector2, pasos: int) -> float:
		raton.call(a, a, 0) # llega sin apretar
		raton.call(a, a, 1)
		var error := 0.0
		for i in pasos:
			var p := a.lerp(b, (i + 1.0) / pasos)
			raton.call(p, a.lerp(b, float(i) / pasos), 0)
			await process_frame
			if al._pasa.activa() and al._pasa.u > 0.02 and al._pasa.u < 0.98:
				error = maxf(error, absf(al.size.x * 0.5 + al._pasa._lado * al._pasa._forma(al._pasa.u, al._pasa._s)[-1].x - p.x - al._pasa._lado * al._pasa._corre))
		return error
	var t := al.size
	var der := Vector2(t.x * 0.93, t.y * 0.75)
	var izq := Vector2(t.x * 0.07, t.y * 0.75)
	var error: float = await llevar.call(der, izq, 40)
	ver(al._en_la_mano and al.par == 3 and al._pasa.u > 0.8 and error < 16.0, "la hoja sigue al mouse (%.1f px, %.2f)" % [error, al._pasa.u])
	raton.call(izq, izq, -1)
	await esperar(1.0)
	ver(al.par == 3 and not al._pasa.activa() and al._pasa._antes.get_child_count() == 0 and al._pasa._antes.render_target_update_mode == SubViewport.UPDATE_DISABLED, "de derecha a izquierda avanza, y despues no gasta nada")
	await llevar.call(izq, der, 40)
	raton.call(der, der, -1)
	await esperar(1.0)
	ver(al.par == 2 and not al._pasa.activa(), "de izquierda a derecha vuelve")
	var poco := Vector2(t.x * 0.80, der.y)
	await llevar.call(der, poco, 20)
	var iba: float = al._pasa.u
	for i in 30:
		raton.call(poco, poco, 0)
		await process_frame
	raton.call(poco, poco, -1)
	await esperar(1.0)
	ver(iba > 0.02 and iba < 0.42 and al.par == 2 and not al._pasa.activa() and al._pegado.get_child_count() > 2, "si se suelta antes, la hoja vuelve a su lugar (%.2f)" % iba)
	await llevar.call(der, Vector2(t.x * 0.70, der.y), 4)
	raton.call(poco, poco, -1)
	await esperar(1.0)
	ver(al.par == 3, "un tiron rapido alcanza para pasarla")
	al.par = 0
	al._armar()
	await process_frame
	await llevar.call(izq, der, 10)
	raton.call(der, der, -1)
	ver(al.par == 0 and not al._pasa.activa(), "antes de la primera no hay nada")
	raton.call(der, der, 1)
	raton.call(der + Vector2(-60, 0), der, 0)
	al._pasar(1) # apurado: todo junto
	al._pasar(1)
	raton.call(der, der, -1)
	await esperar(1.2)
	ver(al.par in [2, 3] and not al._pasa.activa() and not al._en_la_mano, "todo junto no lo rompe (hoja %d)" % al.par)
