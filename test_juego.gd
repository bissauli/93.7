extends SceneTree
# Juega dos veces de punta a punta, sin ventana: una seguida, tras la marca con WASD y mouse; otra solo con el boton,
# entrando a cada estrofa desde Chapters y recargandola. De paso revisa menus, guardado, pausa, idioma y volumen. Con "-- carpeta" saca fotos (eso si necesita ventana).
const TECHO := 0.1259 # -18 dBFS
var m
var dir := ""
var fotos := 0
var t := 0.0
var fallas: Array[String] = []
var textos := {}
var picos := {}
var peor := 0.0
var peor_que := ""
var probando_pausa := false
var sin_cabeza := false
var a_mano := false # la pausa la abrio la prueba
var como_llega := {} # estrofa -> estado en su primera marca, jugando de corrido
var archivo := "user://prueba_%d.cfg" % OS.get_process_id() # nunca el de quien juega

func _initialize() -> void: run()

func foto(n: String) -> void:
	if dir == "": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [dir, fotos, n])
	fotos += 1

func ver(bien: bool, que: String) -> void:
	print("   ", "ok     " if bien else "FALLA  ", que)
	if not bien: fallas.append(que)

func db(x: float) -> float: return linear_to_db(maxf(x, 0.00001))

func muestras(s: AudioStreamWAV) -> PackedFloat32Array:
	var x := PackedFloat32Array()
	for i in s.data.size() / 2: x.append(s.data.decode_s16(i * 2) / 32768.0)
	return x

func medir() -> void:
	var s = m.sonido
	for n: String in ["rio", "viento", "aire", "agua", "paso", "pip"]:
		var p := 0.0
		var e := 0.0
		var x := muestras(s.get(n).stream)
		for v in x:
			p = maxf(p, absf(v))
			e += v * v
		picos[n] = p
		print("   %-7s pico %.1f dBFS, rms %.1f dBFS, sin volumen" % [n, db(p), db(sqrt(e / x.size()))])
		if p > 0.97: fallas.append("recorta " + n)
	# Las notas se superponen: se mezcla la melodia entera como suena.
	var c := muestras(s.cuerdas[0].stream)
	var mezcla := PackedFloat32Array()
	mezcla.resize(Sonido.RITMO * 13)
	var cuando := 0.0
	for k in 16:
		var paso := pow(2.0, Sonido.NOTAS[k % 8] / 12.0)
		var desde := int(cuando * Sonido.RITMO)
		var i := 0
		while i * paso < c.size() - 1 and desde + i < mezcla.size():
			mezcla[desde + i] += c[int(i * paso)]
			i += 1
		cuando += [0.75, 0.75, 1.5, 0.75, 0.75, 1.5, 0.75, 2.25][k % 8]
	picos.cuerdas = 0.0
	for v in mezcla: picos.cuerdas = maxf(picos.cuerdas, absf(v))
	print("   cuerdas pico %.1f dBFS con la melodia superpuesta, sin volumen" % db(picos.cuerdas))

# Suma de picos: mas alto que cualquier mezcla real.
func escuchar() -> void:
	var suma := 0.0
	var que := ""
	for n: String in ["rio", "viento", "aire", "agua", "paso", "pip"]:
		var p: AudioStreamPlayer = m.sonido.get(n)
		if p.playing:
			var v: float = picos[n] * db_to_linear(p.volume_db)
			suma += v
			if v > 0.001: que += "%s %.1f  " % [n, db(v)]
	var c := 0.0
	for p: AudioStreamPlayer in m.sonido.cuerdas:
		if p.playing: c = maxf(c, db_to_linear(p.volume_db))
	suma += c * picos.cuerdas
	if c > 0.0: que += "cuerdas %.1f" % db(c * picos.cuerdas)
	if suma > peor:
		peor = suma
		peor_que = que

func cuadro() -> void:
	await process_frame
	t += 1.0 / 60
	if dir != "": # con ventana: que no agarre el mouse de quien esta trabajando ni se pause al perder el foco
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if paused and vivo() and not probando_pausa and not a_mano:
			m.menu.ir("")
			paused = false
	if vivo():
		cabeza()
		escuchar()
		for x: String in [m.ui._voz.text, m.ui._verso.text, m.ui.marca]: textos[x] = true

## Vista de afuera, Louise siempre tiene cabeza.
func cabeza() -> void:
	if not m.louise.visible or sin_cabeza: return
	var e: Skeleton3D = m.louise.ella.esqueleto
	var entera: bool = e.get_bone_pose_scale(e.find_bone("Neck")).x > 0.9 and ["Cara", "Pelo"].all(func(n): return m.louise.ella.find_child(n, true, false).visible)
	if not entera and m.cam.position.distance_to(m._ojos()) > 0.25:
		sin_cabeza = true
		ver(false, "Louise sin cabeza vista de afuera, estrofa %d, camara a %.2f m de sus ojos" % [m.parte, m.cam.position.distance_to(m._ojos())])

func esperar(s: float) -> void:
	for i in int(s * 60): await cuadro()

func vivo() -> bool: return is_instance_valid(m) and current_scene == m

func apretar(si: bool) -> void:
	if si and not Input.is_action_pressed("sostener"): Input.action_press("sostener")
	elif not si and Input.is_action_pressed("sostener"): Input.action_release("sostener")

func run() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size(): dir = a[0]
	var Menu: GDScript = load("res://luna/menu.gd")
	Menu.archivo = archivo
	borrar()
	m = load("res://juego.tscn").instantiate()
	root.add_child(m)
	current_scene = m
	await process_frame
	await process_frame
	print("VOLUMEN")
	medir()
	print("MENU")
	await titulo()
	ver(palabras() == ["Story", "Explore", "Photos", "Options", "Exit"], "titulo: " + str(palabras()))
	await foto("titulo")
	await opciones()
	await teclas()
	await historia()
	ver(palabras() == ["New game", "Memories", "Back"], "sin nada guardado: " + str(palabras()))
	await galeria(0)
	tocar("New game")
	await vuelta(false, 5)
	print("CAPITULOS, solo con el boton, apretado siempre salvo para soltar")
	for n in range(1, 5):
		await titulo()
		await historia()
		if n == 1:
			ver(palabras() == ["New game", "Chapters", "Memories", "Back"], "terminado: sin Continue y con Chapters")
			await foto("titulo_completo")
			await galeria(10)
		tocar("Chapters")
		await esperar(0.5)
		if n == 1:
			ver(palabras() == m.Menu.CAPITULOS + ["Back"], "estan las cuatro estrofas")
			await foto("capitulos")
		tocar(m.Menu.CAPITULOS[n - 1])
		await comparar(n, "desde Chapters")
		var vieja = m
		a_mano = true
		m.pausar()
		await esperar(0.5)
		if n == 2: await foto("pausa_en_%d" % n)
		tocar("Reload last checkpoint")
		await esperar(0.2)
		a_mano = false
		m = current_scene
		ver(m != vieja and not paused, "recarga la estrofa %d" % n)
		await comparar(n, "recargada")
		await vuelta(true, n + 1)
		if n < 4:
			a_mano = true
			m.pausar()
			await esperar(0.3)
			tocar("Exit to main menu")
			a_mano = false
			await esperar(0.3)
			m = current_scene
			await titulo()
			await historia()
			ver(palabras()[0] == "Continue" and m.menu.en == n + 1, "al salir, Continue queda en la estrofa %d" % (n + 1))
			tocar("Back")
	await titulo()
	await bordes()
	borrar()
	print("TEXTOS")
	var raro := RegEx.create_from_string("[^\\n\\x20-\\x7E…’]")
	for x: String in textos:
		if raro.search(x): ver(false, "no parece ingles: " + x)
	ver(not sin_cabeza, "Louise nunca se ve sin cabeza")
	ver(textos.size() > 60, "%d textos vistos, ninguno con letras del castellano" % textos.size())
	ver(peor < TECHO, "suma de picos %.1f dBFS como maximo (%s)" % [db(peor), peor_que.strip_edges()])
	print("RESULTADO: ", "TODO OK" if fallas.is_empty() else "FALLA " + str(fallas))
	quit(0 if fallas.is_empty() else 1)

func borrar() -> void:
	if FileAccess.file_exists(archivo): DirAccess.remove_absolute(ProjectSettings.globalize_path(archivo))

func botones() -> Array:
	return m.menu.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree() and b.focus_mode != 0)

func palabras() -> Array: return botones().map(func(b): return b.palabra)

func tocar(palabra: String) -> void:
	for b in botones():
		if b.palabra == palabra:
			b.pressed.emit()
			return
	ver(false, "no esta '%s' en %s" % [palabra, palabras()])

func titulo() -> void:
	for i in 600:
		if is_instance_valid(current_scene) and current_scene.get("menu") and current_scene.parte == 0 and current_scene.menu.pagina == "titulo": break
		await process_frame
	m = current_scene
	await esperar(1.0)
	for x in palabras(): textos[x] = true
	ver(m.parte == 0 and m.menu.pagina == "titulo", "titulo")

func historia() -> void:
	tocar("Story")
	await esperar(0.4)
	for x in palabras(): textos[x] = true
	ver(m.menu.pagina == "historia", "Story abre la historia")

func opciones() -> void:
	var tecla := InputEventAction.new()
	tecla.pressed = true
	tocar("Options")
	await esperar(0.5)
	await foto("opciones")
	for x in palabras(): textos[x] = true
	tecla.action = "ui_left"
	for i in 4:
		Input.parse_input_event(tecla.duplicate())
		await esperar(0.05)
	ver(absf(m.menu.volumen - 0.8) < 0.01 and AudioServer.get_bus_volume_db(0) < -3.0, "la flecha baja el volumen (%.2f)" % m.menu.volumen)
	m.menu.mouse = 0.5
	tecla.action = "ui_cancel"
	Input.parse_input_event(tecla.duplicate())
	await esperar(0.5)
	ver(m.menu.pagina == "titulo", "Esc vuelve de las opciones")
	m.menu.volumen = 0.3
	m.menu.mouse = 2.0
	m.menu.leer()
	ver(absf(m.menu.volumen - 0.8) < 0.01 and m.menu.mouse == 0.5, "las opciones quedan guardadas")
	var f := FileAccess.open(archivo, FileAccess.WRITE)
	f.store_string("[story]\nat=\"x\"\nreached=99\n[options]\nvolume=-7\nmouse=[]\n")
	f.close()
	m.menu.leer()
	ver(m.menu.en == 0 and m.menu.alcanzada == 4 and m.menu.volumen == 0.0 and m.menu.mouse == 1.0, "un archivo roto no rompe nada")
	borrar()
	m.menu.leer()
	ver(m.menu.volumen == 1.0 and m.menu.alcanzada == 0, "sin archivo, valores de fabrica")
	m.menu.ir("titulo")
	await esperar(0.5)

func apretar_tecla(k: Key) -> void:
	for si in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = si
		Input.parse_input_event(e)
		await esperar(0.05)

func casilla(n: String) -> Button: return m.menu.find_child(n, true, false)

func teclas() -> void:
	tocar("Options")
	await esperar(0.4)
	tocar("Keybinding")
	await esperar(0.4)
	await foto("teclas")
	for l in m.menu.find_children("*", "Label", true, false): textos[l.text] = true
	casilla("adelante_0").pressed.emit()
	await apretar_tecla(KEY_I)
	ver(m.menu.teclas.adelante == [KEY_I, KEY_UP] and m.menu.pagina == "teclas", "I pasa a ser adelante")
	var e := InputEventKey.new()
	e.physical_keycode = KEY_I
	ver(InputMap.event_is_action(e, "adelante"), "y el juego la usa")
	casilla("atras_0").pressed.emit()
	await apretar_tecla(KEY_I)
	ver(m.menu.teclas.atras[0] == KEY_I and m.menu.teclas.adelante[0] == KEY_S, "una tecla repetida se cambia de lugar")
	casilla("derecha_1").pressed.emit()
	await apretar_tecla(KEY_ESCAPE)
	ver(m.menu.teclas.derecha == [KEY_D, KEY_RIGHT] and m.menu.pagina == "teclas", "Esc se arrepiente y no sale")
	m.menu.teclas = {}
	m.menu.leer()
	ver(m.menu.teclas.atras[0] == KEY_I, "las teclas quedan guardadas")
	tocar("Reset changes")
	await esperar(0.3)
	ver(m.menu.teclas.adelante == [KEY_W, KEY_UP] and m.menu.teclas.sostener == [-MOUSE_BUTTON_LEFT, KEY_SPACE], "Reset changes")
	e.physical_keycode = KEY_W
	ver(InputMap.event_is_action(e, "adelante"), "W vuelve a andar")
	await apretar_tecla(KEY_ESCAPE)
	ver(m.menu.pagina == "opciones", "Esc vuelve a las opciones")
	await apretar_tecla(KEY_ESCAPE)
	ver(m.menu.pagina == "titulo", "y al titulo")

func galeria(cuantos: int) -> void:
	tocar("Memories")
	await esperar(0.5)
	var c = m.menu.cuaderno
	var fotos_ := c.find_children("*", "Button", true, false).filter(func(b): return b is Cuaderno.Polaroid) as Array
	ver(c.is_visible_in_tree() and fotos_.size() == 5 and c.vistos.size() == cuantos and fotos_.all(func(p): return p.vivida == (cuantos == 10)), "cuaderno con %d recuerdos" % cuantos)
	fotos_[0].pressed.emit()
	await esperar(0.3)
	ver((c.uno == "river") == (cuantos > 0), "con candado no se abre" if cuantos == 0 else "se mira de cerca")
	if cuantos:
		var pasados := [c.uno]
		for i in 20:
			if "Next" not in palabras(): break
			for l in c.find_children("*", "Label", true, false): textos[l.text] = true
			tocar("Next")
			await esperar(0.05)
			pasados.append(c.uno)
		ver(pasados == Recuerdos.ids(), "Next los recorre en orden")
		await apretar_tecla(KEY_ESCAPE)
		ver(c.uno == "" and c.is_visible_in_tree(), "Esc vuelve a las hojas")
	await foto("recuerdos")
	for x in palabras(): textos[x] = true
	tocar("Back")
	await esperar(0.3)
	ver(m.menu.pagina == "historia", "y vuelve al menu")

func estado() -> Dictionary:
	return {"modo": m.modo, "camara": m.cam.position, "louise": m.louise.position, "se ve louise": m.louise.visible, "animo": m.louise.animo,
		"lagrimas": m.louise.lagrimas, "ofrece": m.louise.ofrece, "canasta": m.canasta.global_position, "se ve canasta": m.canasta.visible,
		"fruta": m.fruta.global_position if m.fruta.visible else Vector3.ZERO, "se ve fruta": m.fruta.visible, "se ve cama": m.cama.visible, "maquina": m.maquina_fuerza,
		"respira": m.cama.respira if m.parte < 4 else 0.0, "dia": m.dia, "musica": m.musica, "recuerdo": m.recuerdo, "sora": m.sora.visible, "sopla": m.puede_soplar,
		"mitad": m.mitades[0].visible, "hoja": m.hoja.visible, "yaw": wrapf(m.yaw, -PI, PI)}

func comparar(n: int, como: String) -> void:
	for i in 1500:
		await cuadro()
		if m.parte == n and m.ui.marca != "": break
	var ahora := estado()
	var mal := []
	for k: String in ahora:
		var a = ahora[k]
		var b = como_llega.get(n, {}).get(k)
		var igual: bool = false if b == null else a.distance_to(b) < 0.3 if a is Vector3 else absf(a - b) < 0.12 if a is float else a == b
		if not igual: mal.append("%s %s, deberia %s" % [k, a, b])
	ver(m.parte == n and mal.is_empty(), "estrofa %d %s, igual que de corrido %s" % [n, como, mal if mal.size() else ""])
	ver(m.menu.en == n, "queda guardada")

func vuelta(solo_boton: bool, hasta: int) -> void:
	if not solo_boton: print("DE CORRIDO, siguiendo la marca")
	t = 0.0
	var parte := -1
	var orden: Array[int] = []
	var marca := ""
	var texto := ""
	var sin_cambio := 0.0
	var pausado := false
	var resbalo := false
	var antes_recuerdo := Vector3.INF
	var recordaba := false
	while t < 420.0:
		await cuadro()
		sin_cambio += 1.0 / 60
		if not vivo(): break
		if m.parte != parte:
			parte = m.parte
			orden.append(parte)
			print("%.0f s  estrofa %d" % [t, parte])
			if parte == hasta: break
		if m.ui._voz.text + m.ui._verso.text != texto:
			texto = m.ui._voz.text + m.ui._verso.text
			sin_cambio = 0.0
			if dir != "" and not solo_boton:
				await esperar(1.6)
				if vivo(): await foto("texto")
			continue
		if m.ui.marca != marca:
			marca = m.ui.marca
			sin_cambio = 0.0
			if marca != "":
				print("%.0f s    [%s]" % [t, marca])
				if not solo_boton and not como_llega.has(parte): como_llega[parte] = estado()
				if dir != "" and not solo_boton: await foto(marca.replace(" ", "_"))
		# Volver de un recuerdo deja la camara donde estaba.
		if parte == 3 and m.recuerdo == 0.0 and m.modo == 3:
			if recordaba: ver(m.cam.position.distance_to(antes_recuerdo) < 0.35, "despues del recuerdo la camara vuelve a su lugar")
			antes_recuerdo = m.cam.position
			recordaba = false
		elif m.recuerdo > 0.0: recordaba = true
		if sin_cambio > 45.0:
			ver(false, "trabado en estrofa %d, marca '%s', camara %s" % [parte, marca, m.cam.position])
			break
		if solo_boton:
			apretar(marca != "let go")
			continue
		if not pausado and parte == 2 and m._junta and marca == "" and sin_cambio > 2.0:
			pausado = true
			await pausa_en_la_cama()
			continue
		if not resbalo and parte == 2 and marca == "let go":
			resbalo = true
			await esperar(1.5)
			apretar(false)
			await esperar(0.2)
			apretar(true)
			await esperar(0.6)
			ver(m.ui.marca == "let go" and m._junta, "un dedo que se resbala no suelta la mano")
			continue
		if marca == "let go":
			apretar(false)
		elif marca != "":
			var d: Vector3 = m.ui.marca_en - m.cam.position
			if m.modo != 0:
				var dy := clampf(angle_difference(m.yaw, atan2(-d.x, -d.z)), -0.04, 0.04)
				var dp: float = clampf(asin(d.normalized().y) - m.pitch, -0.03, 0.03)
				m.girar(Vector2(-dy, -dp) / 0.0021)
			var lejos: bool = marca in ["sit down", "hold her hand", "touch her hair"] and d.length() > 1.4 and m.modo != 0
			if lejos: Input.action_press("adelante")
			else: Input.action_release("adelante")
			apretar(true)
		else:
			Input.action_release("adelante")
			# En la cama y en el final se sigue sosteniendo; en el resto se suelta.
			if not (m.modo == 0 and m.parte in [2, 4]) and not (m.parte == 1 and m._en_mano):
				apretar(false)
	Input.action_release("adelante")
	apretar(false)
	if solo_boton: ver(orden == [hasta - 1, hasta] or orden == [hasta - 1] and hasta == 5 and not vivo(), "la estrofa %d se termina  %s" % [hasta - 1, orden])
	else: ver(orden == [0, 1, 2, 3, 4] or orden == [0, 1, 2, 3, 4, 5], "las cuatro estrofas en %.0f s  %s" % [t, orden])

## Perder la ventana con la mano agarrada: el sistema suelta el boton, pero ella no.
func pausa_en_la_cama() -> void:
	probando_pausa = true
	apretar(false)
	m.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	for x in palabras(): textos[x] = true
	var fase: float = m.cama.fase
	var voz: String = m.ui._voz.text
	await esperar(8.0)
	await foto("pausa")
	ver(palabras() == ["Resume game", "Memories", "Settings", "Reload last checkpoint", "Exit to main menu"], str(palabras()))
	ver(paused and m.menu.visible and m.cama.fase == fase and m.ui._voz.text == voz, "perder la ventana detiene todo")
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	Input.parse_input_event(esc)
	await esperar(1.0)
	ver(not paused and not m.menu.visible and m.cama.fase > fase, "Esc en la pausa vuelve")
	ver(m.sostiene() and m.ui.marca == "", "al volver sigue de la mano")
	apretar(true)
	await esperar(0.2)
	ver(not m._latente and m.sostiene(), "y el boton vuelve a mandar")
	probando_pausa = false

func bordes() -> void:
	print("BORDES")
	await historia()
	tocar("New game")
	await esperar(4.0)
	ver(m.parte == 1, "empieza")
	m.yaw = 40.0 # dio muchas vueltas y camina contra el costado
	Input.action_press("derecha")
	var salto := 0.0
	for i in 600:
		var p: Vector3 = m.cam.position
		await cuadro()
		salto = maxf(salto, m.cam.position.distance_to(p))
		if i == 60: m.yaw = 0.0
		if i == 200: Input.action_press("adelante")
	Input.action_release("derecha")
	Input.action_release("adelante")
	ver(salto > 0.01 and salto < 0.08, "contra los bordes la camara no salta (%.3f m por cuadro como maximo)" % salto)
