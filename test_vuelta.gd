extends SceneTree
# La vuelta entera sin ventana: del titulo a la celula, el muelle, lo que se recuerda, quedarse o dejar todo, los creditos y el que sigue.
# Son tres partes que no dependen una de otra: `-- llegar`, `-- dejar` y `-- truco` (la version de prueba); sin decir cual, van todas.
# Todo pasa en una carpeta propia: nunca se tocan las partidas de quien juega.
var m
var fallas: Array[String] = []
var archivo := "user://prueba_v_%d.cfg" % OS.get_process_id()
var raiz := "user://prueba_v_%d/" % OS.get_process_id()

func _initialize() -> void: run()

func _process(_dt: float) -> bool: # si algo se corta por un error, no queda colgada
	if Time.get_ticks_msec() > 100000:
		print("RESULTADO: FALLA (se quedo sin tiempo) ", fallas)
		quit(1)
	return false

func ver(bien: bool, que: String) -> void:
	print("   ", "ok     " if bien else "FALLA  ", que)
	if not bien: fallas.append(que)

func esperar(s: float) -> void:
	for i in int(s * 60): await process_frame

func esperar_a(que: Callable, tope := 20.0) -> bool:
	for i in int(tope * 60):
		if que.call(): return true
		await process_frame
	return false

func botones() -> Array:
	return m.menu.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree() and b.focus_mode != 0)
func palabras() -> Array: return botones().map(func(b): return b.palabra)
func tocar(palabra: String) -> void:
	for b in botones():
		if b.palabra == palabra:
			b.pressed.emit()
			return
	ver(false, "no esta '%s' en %s" % [palabra, palabras()])

func apurar(que: Object, hasta: Callable, tope := 400.0) -> float: # vive de a treinta avos, sin esperar los cuadros
	var t := 0.0
	while not hasta.call() and t < tope:
		for i in 30: if not hasta.call(): que.vivir(1.0 / 30.0)
		t += 1.0
		await process_frame
	return t

func run() -> void:
	(load("res://luna/menu.gd") as GDScript).archivo = archivo
	Partidas.raiz = raiz
	Partidas.papelera = false
	var cual := OS.get_cmdline_user_args()
	if cual.is_empty() or "llegar" in cual:
		await llegar()
		Partidas._tirar(raiz.trim_suffix("/"))
	if cual.is_empty() or "dejar" in cual:
		await dejar()
		Partidas._tirar(raiz.trim_suffix("/"))
	if cual.is_empty() or "truco" in cual: await truco()
	Partidas._tirar(raiz.trim_suffix("/"))
	if FileAccess.file_exists(archivo): DirAccess.remove_absolute(ProjectSettings.globalize_path(archivo))
	print("RESULTADO: ", "TODO OK" if fallas.is_empty() else "FALLA " + str(fallas))
	quit(0 if fallas.is_empty() else 1)

func truco() -> void:
	print("LA VERSION DE PRUEBA")
	Partidas.leer()
	change_scene_to_file("res://explorar.tscn")
	await esperar(1.0)
	m = current_scene
	ver(not Partidas.truco and "Unlock all photos" not in palabras(), "en el juego de verdad el boton no esta")
	m.menu.todas.emit()
	ver(Fotos.cuantas() == 0, "y aunque lo llamen no hace nada")
	Partidas.truco = true
	Fotos.guardar(Image.create(20, 20, false, Image.FORMAT_RGB8), "cat")
	var mia := FileAccess.get_md5(Fotos.archivo("cat"))
	m.menu.ir("titulo")
	await esperar(0.1)
	var t0 := Time.get_ticks_msec()
	tocar("Unlock all photos")
	print("   tardo %d ms" % (Time.get_ticks_msec() - t0))
	ver(Fotos.cuantas() == Fotos.LISTA.size() and m._encontradas.size() == Fotos.LISTA.size(), "un clic y estan las %d" % Fotos.cuantas())
	ver(Fotos.rollo().size() == Fotos.LISTA.size() and Fotos.LISTA.all(func(f): return f[0] == "cat" or Image.load_from_file(Fotos.archivo(f[0])).get_width() > 100), "y todas se pueden abrir")
	ver(FileAccess.get_md5(Fotos.archivo("cat")) == mia, "la que ya estaba queda como estaba")
	ver(m.menu.pagina == "fotos", "se abre el album")
	await esperar(1.0)
	m.menu.atras()
	await esperar(0.6)
	ver(m.menu.pagina == "titulo" and "Unlock all photos" not in palabras(), "al volver el boton ya no hace falta")
	tocar("Explore")
	ver(await esperar_a(func(): return m.listo, 6.0) and m.origen == null, "Explore va derecho al valle")
	ver(m.mundo.gestos.any(func(g): return g.hace == "dejar"), "en el muelle ya se puede dejar todo")
	m.pausar()
	await esperar(0.3)
	ver("Resume game" in palabras() and "Unlock all photos" not in palabras(), "en la pausa tampoco, si no falta ninguna")
	ver(Mirada.cual == 4 and "Look, daydream" in palabras(), "el juego se ve como un sueno, y aca se puede cambiar")
	tocar("Look, daydream")
	await esperar(0.1)
	ver(Mirada.cual == 0 and "Look, as it is" in palabras(), "un clic y cambia")
	Mirada.cual = 4
	DirAccess.remove_absolute(Fotos.archivo("moon"))
	m._encontradas.erase("moon")
	m.menu.ir("pausa")
	await esperar(0.1)
	tocar("Unlock all photos")
	ver(Fotos.tiene("moon") and m._encontradas.has("moon") and m.menu.pagina == "fotos", "desde la pausa tambien")
	Partidas.truco = false
	paused = false

func llegar() -> void:
	change_scene_to_file("res://explorar.tscn")
	await esperar(1.0)
	m = current_scene
	print("LLEGAR")
	ver(not Vuelta.visto and Vuelta.van() == 0 and Vuelta.fecha != "" and Vuelta.dejada == "bench", "alguien estuvo antes: %s" % Vuelta.fecha)
	tocar("Explore")
	ver(await esperar_a(func(): return m.origen != null, 4.0) and m.origen._comer != null and not m.listo, "Explore empieza en el agua")
	var o: Origen = m.origen
	var c: Comer = o._comer
	await esperar(0.5)
	m.pausar()
	await esperar(0.4)
	ver(paused and palabras() == ["Resume", "Skip", "Settings", "Exit to main menu"], "se puede frenar y saltear: %s" % [palabras()])
	var quieto := c.t
	await esperar(0.5)
	ver(c.t == quieto, "en la pausa no pasa nada")
	tocar("Resume")
	await esperar(0.3)
	ver(not paused and c.t > quieto and m.menu.pagina == "", "y sigue")
	c.set_process(false)
	o.set_process(false)
	var radio_al_empezar := c.alcance()
	ver(radio_al_empezar < 140.0 and c._tapa_agua.cutoff_hz < 500.0 and c._eco.wet > 0.4, "al empezar casi no se ve (%.0f px) y la cancion llega tapada (%.0f Hz)" % [radio_al_empezar, c._tapa_agua.cutoff_hz])
	await apurar(c, func(): return c.t >= 60.0)
	ver(c.yo.forma == 0.0 and c.g > 0.1, "al minuto es una celula mas grande (%.2f)" % c.g)
	var antes := c.g
	c._morder({"p": c.lugar + Vector2(1, 0), "v": Vector2.ZERO})
	ver(c.g < antes and c._susto > 0.0, "algo mas grande la achica, y no hay perder")
	var esta := func() -> Array: return range(4).map(func(i): return c.rio._copias[i][0].position.y)
	c.rio.mover(Vector2(0, 9999))
	c._ver(0.0, INF)
	var abajo: Array = esta.call()
	var sube: Vector2 = c.rio.mover(Vector2(0, -400))
	c._ver(0.0, INF)
	var arriba: Array = esta.call()
	var baja := range(4).map(func(i): return (arriba[i] - abajo[i]) / c._e())
	ver(sube.y == -400.0 and baja[0] > 30.0 and baja[0] < baja[1] and baja[1] < baja[2] and baja[2] < baja[3] and baja[3] < 400.0, "al subir, las plantas quedan abajo, y las de cerca mas rapido: %s" % [baja.map(func(x): return roundi(x))])
	ver(c.rio.mover(Vector2(0, -9999)).y > -9999.0 and is_equal_approx(c.rio.subido(), 1.0) and c._adentro(c.lugar - Vector2(0, 1e6), c.radio()).y > c.lugar.y - 1e6, "arriba esta la superficie, y no se pasa")
	await apurar(c, func(): return c.t >= 140.0)
	ver(c._caleido == 0.0 and Comer.CALEIDO.x > 190.0 and Comer.CALEIDO.y - Comer.CALEIDO.x <= 25.0, "el caleidoscopio espera al final")
	ver(c.yo.forma == 1.0 and c.alcance() > radio_al_empezar * 2.0 and c._tapa_agua.cutoff_hz > 1000.0, "despues es un pez, se ve mas lejos (%.0f px) y se oye mejor (%.0f Hz)" % [c.alcance(), c._tapa_agua.cutoff_hz])
	await apurar(c, func(): return c.t >= Comer.DURA)
	ver(absf(c.t - Comer.DURA) < 0.1 and c.g > 0.999 and o._paso == "aguada", "crece del todo justo cuando termina la cancion (%.2f, %.3f)" % [c.t, c.g])
	ver(c._claro == 1.0 and not c._oscuro.visible and not AudioServer.is_bus_effect_enabled(c._canal, 0), "y termina todo claro, sin nada que tape la cancion")
	if ResourceLoader.exists(Comer.CANCION): ver(absf(load(Comer.CANCION).get_length() - Comer.DURA) < 7.0, "la cancion dura %.1f s y su ultima nota %.0f" % [load(Comer.CANCION).get_length(), Comer.DURA])
	var visto := {}
	var peor := 0.0
	var s := 0.0
	while o._paso != "fin" and s < 60.0:
		o.vivir(1.0 / 60.0)
		s += 1.0 / 60.0
		visto[o._paso] = true
		if o._paso in ["patas", "sale", "camina"]: peor = maxf(peor, absf(o._yo.position.y - Origen.suelo(o._yo.position.x)))
	ver(o._paso == "fin" and visto.keys() == ["aguada", "nada", "patas", "sale", "camina", "mira", "levanta", "foto", "ojo", "fin"], "sube del agua y encuentra las cosas en %.1f s: %s" % [s, visto.keys()])
	ver(peor < 0.01 and o._yo.lleva == "todo", "siempre sobre el suelo (%.3f)" % peor)
	await esperar(2.5)
	var p: Vector3 = m.cam.position
	ver(m.listo and m.origen == null and Vuelta.visto and absf(p.x) < 1.1 and p.z > -2.4 and p.z < 3.0 and m.mundo.de_madera(p), "y se empieza en el muelle: %s" % p)
	ver(not root.disable_3d and m.visor.visible and m.ui.fundido < 0.05, "con el valle a la vista")

	print("LO QUE SE HACE QUEDA")
	Input.action_press("adelante")
	m.yaw = PI
	await esperar(1.5)
	Input.action_release("adelante")
	await esperar(1.0)
	Input.action_press("rebobinar")
	await esperar(2.0)
	Input.action_release("rebobinar")
	await esperar(7.0)
	ver(FileAccess.file_exists(raiz + "moments/steps.mem") and FileAccess.file_exists(raiz + "moments/rewind.mem"), "los pasos y la primera vuelta atras: %s" % [DirAccess.get_files_at(raiz + "moments")])
	var van := Momentos.leer("rewind")
	ver(van.size() > 50 and van.any(func(q): return q[7] > 0.9) and van[0][7] == 0.0, "se ve cuando empieza a volver (%.1f s, %d KB)" % [Momentos.dura(van), FileAccess.get_file_as_bytes(raiz + "moments/rewind.mem").size() / 1024])
	var q: Array = van[van.size() / 2]
	m._actuar(q, q, 0.0)
	ver(m.cam.position.distance_to(Vector3(q[1][0], q[1][1], q[1][2])) < 0.001 and absf(m.mundo._reloj - q[6][0]) < 0.001 and absf(m.peces._t - q[6][2]) < 0.001 and m.mariposas.lugar[3].distance_to(m.mundo.cerca(q[4][0][3])) < 0.001, "el valle vuelve justo a ese momento")
	ver(m.mundo.gestos.all(func(g): return g.hace != "dejar"), "todavia no se puede dejar nada")
	m.salir()
	await esperar(1.0)
	m = current_scene
	tocar("Explore")
	await esperar(2.5)
	ver(m.listo and m.origen == null, "la segunda vez ya no se pasa por el agua")

func dejar() -> void:
	Partidas.leer()
	Vuelta.llegar()
	# Una foto de cada cosa. Donde se paran lo prueba test_explorar.
	for f: Array in Fotos.LISTA:
		var im := Image.create(64, 64, false, Image.FORMAT_RGB8)
		im.fill(Color.from_hsv(randf(), 0.4, 0.9))
		Fotos.guardar(im, f[0])
	Musica.encontrar("bones")
	change_scene_to_file("res://explorar.tscn")
	await esperar(1.0)
	m = current_scene
	tocar("Explore")
	await esperar(2.5)
	Input.action_press("rebobinar") # algo para recordar
	await esperar(2.0)
	Input.action_release("rebobinar")
	await esperar(7.0)

	print("QUEDARSE O DEJAR TODO")
	var g: Dictionary = m.mundo.gestos.filter(func(x): return x.hace == "dejar")[0]
	m.cam.position = m.mundo.en(0.3, 1.9, 0.0)
	m.cam.position.y = m.mundo.piso(m.cam.position) + 1.45
	m.yaw = 0.0
	m.pitch = -0.7
	await esperar(0.8)
	ver(m._gesto == g and m.visor.cerca.has("dejar"), "en el muelle, donde estaban las cosas")
	Input.action_press("sostener")
	await esperar(0.7)
	Input.action_release("sostener")
	await esperar(0.5)
	ver(m.menu.pagina == "dejar" and palabras() == ["Stay", "Leave it all for whoever comes next"], "se elige: %s" % [palabras()])
	tocar("Stay")
	await esperar(0.5)
	ver(not paused and m.listo and Fotos.cuantas() == 34 and Vuelta.van() == 0, "quedarse no cambia nada")
	m._hacer(g)
	await esperar(0.3)
	tocar("Leave it all for whoever comes next")
	await esperar(5.0)
	ver(m.menu.album.visible and m.menu.album.elige and "Leave this one" not in palabras(), "se abre el album para elegir una")
	m.menu.album._mirar("cat")
	await esperar(0.2)
	ver("Leave this one" in palabras(), "la que se mira se puede dejar")
	m.menu.atras()
	m.menu.atras()
	await esperar(2.5)
	ver(m.menu.pagina == "dejar", "y todavia se puede arrepentir")
	tocar("Leave it all for whoever comes next")
	await esperar(5.0)
	m.menu.album._mirar("cat")
	await esperar(0.2)
	tocar("Leave this one")
	ver(await esperar_a(func(): return m.origen != null, 4.0) and m.origen.irse, "camina hasta el agua")
	var o: Origen = m.origen
	o.set_process(false)
	var visto := {}
	var s := 0.0
	while o._paso != "fin" and s < 60.0:
		o.vivir(1.0 / 60.0)
		s += 1.0 / 60.0
		visto[o._paso] = true
	ver(o._paso == "fin" and o._yo.lleva == "" and visto.keys() == ["camina", "deja", "baja", "fin"], "deja las cosas y se va en %.1f s" % s)
	await esperar(0.2)
	print("CREDITOS")
	var cr: Creditos = m.creditos
	ver(cr != null and Fotos.cuantas() == 34 and Vuelta.van() == 0, "empiezan, y todavia no se movio nada")
	if ResourceLoader.exists(Creditos.CANCION): ver(absf(load(Creditos.CANCION).get_length() - Creditos.DURA) < 0.5 and Creditos.FINAL + 28.0 < Creditos.DURA, "duran lo que la cancion (%.1f s)" % load(Creditos.CANCION).get_length())
	cr.set_process(false)
	ver(cr._paneles.size() == 16 and cr._paneles.all(func(x): return x[0].size() or x[1]), "cada cuadro tiene algo tuyo: %s" % [cr._paneles.map(func(x): return x[3] + ("*" if x[0].size() else ""))])
	ver(cr._paneles.any(func(x): return x[3] == "rewind") and not cr._paneles.any(func(x): return x[3] == "tape"), "lo que no se hizo no aparece")
	visto = {}
	while cr.t < Creditos.FINAL + 23.0:
		cr.vivir(1.0 / 30.0)
		if cr._texto.visible: visto[cr._texto.text] = true
		if int(cr.t * 30) % 60 == 0: await process_frame
	ver(visto.size() == 18, "se leen los 16 motivos y las dos del final (%d)" % visto.size())
	ver(Fotos.cuantas() == 34 and Vuelta.van() == 0, "hasta el final no se movio nada")
	await apurar(cr, func(): return cr._boton.visible)
	await esperar(0.1)
	ver(Vuelta.van() == 1 and Fotos.cuantas() == 0 and DirAccess.get_files_at(raiz + "before/1/photos").size() == 68, "End: las 68 fotos pasan enteras al que sigue")
	ver(FileAccess.file_exists(raiz + "before/1/moments/rewind.mem") and not Musica.tiene("bones") and not Vuelta.visto and Vuelta.dejada == "cat", "con sus recuerdos, y los casetes vuelven a su lugar")
	cr._boton.pressed.emit()
	ver(m.arrugado != null and not cr._todo.visible, "& start again: la pantalla se hace un bollo")
	var hoja: Arrugado = m.arrugado
	ver(await esperar_a(func(): return hoja._label.visible_characters == hoja._texto.length() and hoja._texto.length() > 10, 20.0), "se abre y se escribe entera")
	ver(await esperar_a(func(): return hoja._escribiendo and hoja._boton.visible, 8.0), "y queda la pluma esperando")
	await esperar(3.0)
	ver(current_scene == m and hoja._escribe_hasta > 1e8, "sin apuro: no sigue sola")
	var teclea := func(s: String) -> void:
		for c in s:
			var k := InputEventKey.new()
			k.unicode = c.unicode_at(0)
			k.pressed = true
			root.push_input(k)
	var suelta := func(cual: Key) -> void:
		var k := InputEventKey.new()
		k.keycode = cual
		k.physical_keycode = cual
		k.pressed = true
		root.push_input(k)
	teclea.call("Qué frío, qf")
	suelta.call(KEY_BACKSPACE)
	ver(hoja._suyo.text == "Qué frío, q" and m.menu.pagina == "" and not m.menu.visible, "se escribe con acentos, se borra, y la F y la Q son letras: %s" % hoja._suyo.text)
	teclea.call(" " + "palabra ".repeat(40))
	ver(hoja._mio.size() == 3 and Array(hoja._mio).all(func(l): return Arrugado._mide(l) <= Arrugado.ANCHO), "si no entra baja de renglon, y no se sale de la hoja: %s" % [hoja._mio])
	for i in 200: suelta.call(KEY_BACKSPACE)
	ver(hoja._suyo.text == "", "se puede borrar todo")
	teclea.call("Feed the cat.")
	suelta.call(KEY_ENTER)
	teclea.call("She likes the dock.")
	hoja._boton.pressed.emit()
	ver(FileAccess.get_file_as_string(raiz + "before/1/note.txt") == "Feed the cat.\nShe likes the dock.", "queda guardado para el que sigue")
	ver(Vuelta.mensaje() == "", "y el no lo lee: es para el otro")
	DirAccess.make_dir_recursive_absolute(raiz + "before/2/photos")
	var otra := Arrugado.new()
	ver(Vuelta.mensaje() == "Feed the cat.\nShe likes the dock." and otra._texto == Vuelta.mensaje(), "al final de la vuelta siguiente, eso es lo que se lee")
	Vuelta.escribir("")
	DirAccess.make_dir_recursive_absolute(raiz + "before/3/photos")
	ver(Vuelta.mensaje().begins_with("Feed"), "si alguien no escribe nada, pasa lo de antes")
	otra.free()
	for k: int in [3, 2]:
		DirAccess.remove_absolute(raiz + "before/%d/photos" % k)
		DirAccess.remove_absolute(raiz + "before/%d" % k)
	ver(await esperar_a(func(): return current_scene != null and current_scene != m and current_scene.get("origen") != null, 14.0) and not current_scene.en_titulo, "y del punto final sale otra vez el agua, sin pasar por el titulo")
	m = current_scene
	ver(m.origen._yo.tono == 2 and m.origen._otro.tono == 1, "el que se va ahora es uno")
	m.pausar()
	await esperar(0.3)
	tocar("Skip")
	ver(await esperar_a(func(): return m.listo, 5.0) and Vuelta.visto, "saltear lleva al muelle")
	ver(Vuelta.remanente("cat") != "" and Fotos.vista("door") == Fotos.textura(raiz + "before/1/photos/door.webp"), "los lapices del album salen de sus fotos")
	m.sacar_album()
	await esperar(4.5)
	m.menu.album.par = 1
	m.menu.album._armar()
	ver(m.menu.album._pegado.get_children().any(func(x): return x is Origen.Gastada), "y la que dejo esta gastada en su lugar")
	m.menu.atras()
	await esperar(2.2)
	m.salir()
	await esperar(1.0)
	m = current_scene
	ver(m.en_titulo and Partidas.lista() == [1] and Partidas.borrar(1) and not DirAccess.dir_exists_absolute(raiz + "before"), "borrar la partida borra tambien lo de antes")
