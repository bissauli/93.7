class_name Partidas
## Las partidas: cada una tiene sus fotos y sus casetes. Las opciones y las teclas son de todas. Todo es estatico.
## La 1 usa los archivos de siempre (photos y music.cfg), asi lo que ya estaba guardado no se toca; las demas van en saves/N.

const TOPE := 6

static var raiz := "user://"
## La version de prueba: el boton que da todas las fotos, y sus propias partidas. La tienen "Windows debug" y la web.
static var truco := OS.has_feature("truco")
static var papelera := true # lo borrado va a la papelera, si el sistema tiene
static var actual := 1
static var despues := "" # que hacer cuando el mundo se vuelve a armar: "jugar", "partidas" o nada

static func _dir(n: int) -> String: return raiz if n == 1 else "%ssaves/%d/" % [raiz, n]
static func fotos_de(n: int) -> String: return _dir(n) + "photos"
static func musica_de(n: int) -> String: return _dir(n) + "music.cfg"

static func hay(n: int) -> bool:
	if n == actual: return true
	return FileAccess.file_exists(musica_de(1)) or DirAccess.dir_exists_absolute(fotos_de(1)) or DirAccess.dir_exists_absolute(raiz + "before") if n == 1 else DirAccess.dir_exists_absolute(_dir(n))

static func lista() -> Array:
	return range(1, TOPE + 1).filter(hay)

## La de prueba guarda todo aparte (user://debug): nunca toca las fotos ni las opciones del juego de verdad.
## La web es una sola: ahi se sigue con las partidas que ya habia.
static func apartar() -> void:
	if not truco or raiz != "user://" or OS.has_feature("web"): return
	raiz = "user://debug/"
	DirAccess.make_dir_recursive_absolute(raiz)
	var menu := load("res://luna/menu.gd") as GDScript
	var antes: String = menu.archivo
	var ahora := raiz + antes.get_file()
	menu.archivo = ahora
	if FileAccess.file_exists(antes) and not FileAccess.file_exists(ahora): DirAccess.copy_absolute(antes, ahora) # las teclas y el volumen de siempre

## Cual estaba puesta. Va antes de armar el mundo.
static func leer() -> void:
	var c := ConfigFile.new()
	c.load(raiz + "saves.cfg") # si no esta o esta roto, la primera
	var n: Variant = c.get_value("now", "save", 1)
	actual = 0
	var todas := lista()
	usar(n if n is int and n in todas else todas[0] if todas.size() else 1)

static func usar(n: int) -> void:
	actual = n
	Fotos.carpeta = fotos_de(n)
	Fotos._vistas.clear()
	Musica.archivo = musica_de(n)
	Musica._leido = ""
	Vuelta.leer(_dir(n))

static func elegir(n: int) -> Error:
	usar(n)
	var c := ConfigFile.new()
	c.set_value("now", "save", n)
	DirAccess.make_dir_recursive_absolute(raiz)
	return c.save(raiz + "saves.cfg")

## Una partida vacia. Devuelve su numero, o 0 si no hay lugar o no se pudo.
static func nueva() -> int:
	var antes := actual
	actual = 0 # si en la puesta no hay nada guardado, se usa ese lugar
	for n: int in range(1, TOPE + 1):
		if hay(n): continue
		if DirAccess.make_dir_recursive_absolute(_dir(n)) != OK: return 0
		usar(n)
		Musica.tiene("") # lee que no hay nada
		Musica.guardar() # y deja la marca de que existe
		return n if elegir(n) == OK else 0
	actual = antes
	return 0

## Solo sus archivos. Devuelve si no quedo nada.
static func borrar(n: int) -> bool:
	if n == 1:
		_tirar(musica_de(1))
		_tirar(fotos_de(1))
		for q: String in ["before", "moments", "left.webp", "loop.cfg"]: _tirar(raiz + q)
	else: _tirar(_dir(n).trim_suffix("/"))
	var fue := not FileAccess.file_exists(musica_de(n)) and not DirAccess.dir_exists_absolute(fotos_de(n)) and (n == 1 or not DirAccess.dir_exists_absolute(_dir(n)))
	if fue and n == actual:
		actual = 0
		var quedan := lista()
		elegir(quedan[0] if quedan.size() else 1)
	return fue

static func _tirar(que: String) -> void:
	var es_dir := DirAccess.dir_exists_absolute(que)
	if not es_dir and not FileAccess.file_exists(que): return
	if papelera and not OS.has_feature("web") and OS.move_to_trash(ProjectSettings.globalize_path(que)) == OK: return
	if es_dir:
		for d in DirAccess.get_directories_at(que): _tirar(que + "/" + d)
		for f in DirAccess.get_files_at(que): DirAccess.remove_absolute(que + "/" + f)
	DirAccess.remove_absolute(que)

## "12 photos, 3 tapes"
static func cuenta(n: int) -> String:
	var f := 0
	if DirAccess.dir_exists_absolute(fotos_de(n)):
		for a in DirAccess.get_files_at(fotos_de(n)): f += int(a.begins_with("photo_") and a.ends_with(".webp"))
	var c := ConfigFile.new()
	c.load(musica_de(n))
	var k := Musica.LISTA.filter(func(x: Array) -> bool: return c.get_value("found", x[0], false) is bool and c.get_value("found", x[0], false)).size()
	if f + k == 0: return "nothing yet"
	return "%d photo%s, %d tape%s" % [f, "" if f == 1 else "s", k, "" if k == 1 else "s"]
