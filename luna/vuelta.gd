class_name Vuelta
## Cuantos pasaron por el planeta en esta partida, y lo que dejo el ultimo. Todo es estatico y local: no hay red.
## Al irse, las fotos no se borran: quedan en before/N, y de ahi salen los lapices del que sigue.

static var dir := "user://"
static var visto := false # ya salio del agua en esta vuelta
static var fecha := "" # cuando se fue el de antes
static var dejada := "" # id de la foto que dejo

static func archivo() -> String: return dir + "loop.cfg"
static func momentos() -> String: return dir + "moments"
static func gastada() -> String: return dir + "left.webp"
static func de(k: int) -> String: return "%sbefore/%d" % [dir, k]

## Cuantos se fueron ya. Las carpetas mandan: si algo se corto a la mitad, igual da bien.
static func van() -> int:
	var k := 0
	while DirAccess.dir_exists_absolute(de(k + 1) + "/photos"): k += 1
	return k

static func leer(donde: String) -> void:
	dir = donde
	var c := ConfigFile.new()
	c.load(archivo()) # si no esta o esta roto, es la primera vez
	var k := van()
	var es_de: Variant = c.get_value("now", "loop", 0)
	var v: Variant = c.get_value("now", "arrived", false)
	visto = v is bool and v and es_de is int and es_de == k
	var f: Variant = c.get_value("before", "date", "")
	fecha = f if f is String else ""
	var q: Variant = c.get_value("before", "photo", "")
	dejada = q if q is String and Fotos.fila(q).size() else ""
	if k == 0 and fecha == "": # alguien estuvo aca hace unas noches
		dejada = PRIMERA
		fecha = escrita(Time.get_unix_time_from_system() + Time.get_time_zone_from_system().bias * 60 - 3 * 86400 - 5 * 3600 - 1260)

const PRIMERA := "bench"

## "24 dec, 3:12 am"
static func escrita(cuando: float) -> String:
	var t := Time.get_datetime_dict_from_unix_time(int(cuando))
	var h: int = t.hour % 12
	return "%d %s, %d:%02d %s" % [t.day, ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"][t.month - 1], 12 if h == 0 else h, t.minute, "am" if t.hour < 12 else "pm"]

static func guardar() -> Error:
	var c := ConfigFile.new()
	c.set_value("now", "loop", van())
	c.set_value("now", "arrived", visto)
	c.set_value("before", "date", fecha)
	c.set_value("before", "photo", dejada)
	DirAccess.make_dir_recursive_absolute(dir)
	return c.save(archivo())

static func llegar() -> void:
	visto = true
	var e := guardar()
	if e != OK: push_warning("could not save the loop: " + error_string(e))

## La foto que dejo el de antes: la propia, si ya se paso por aca.
static func foto() -> Texture2D:
	return Fotos.textura(gastada()) if FileAccess.file_exists(gastada()) else load("res://luna/primera.webp")

## Lo ultimo que alguien le escribio al que sigue. El que se esta yendo ya es before/van(), y lo suyo todavia no esta.
static func mensaje() -> String:
	for k in range(van() - 1, 0, -1):
		var m := FileAccess.get_file_as_string(de(k) + "/note.txt").strip_edges() if FileAccess.file_exists(de(k) + "/note.txt") else ""
		if m != "": return m
	return ""

static func escribir(que: String) -> void:
	if que.strip_edges() == "" or van() == 0: return # sin nada escrito, sigue de mano en mano lo de antes
	var f := FileAccess.open(de(van()) + "/note.txt", FileAccess.WRITE)
	if f == null or not f.store_string(que): push_warning("could not save the note")

## La foto que saco el de antes de esa misma cosa, o "".
static func remanente(id: String) -> String:
	var p := "%s/photos/%s.webp" % [de(van()), id]
	return p if FileAccess.file_exists(p) else ""

## Se deja todo. Lo que cuenta es mover la carpeta de fotos: antes de eso no cambio nada, y despues ya es del que sigue.
static func dejar(id: String) -> Error:
	if not Fotos.tiene(id): return ERR_DOES_NOT_EXIST
	var k := de(van() + 1)
	var e := DirAccess.make_dir_recursive_absolute(k)
	if e != OK and not DirAccess.dir_exists_absolute(k): return e
	e = DirAccess.copy_absolute(Fotos.archivo(id), gastada())
	if e != OK: return e
	e = DirAccess.rename_absolute(Fotos.carpeta, k + "/photos")
	if e != OK: return e
	if DirAccess.dir_exists_absolute(momentos()): DirAccess.rename_absolute(momentos(), k + "/moments")
	if FileAccess.file_exists(Musica.archivo): DirAccess.copy_absolute(Musica.archivo, k + "/music.cfg")
	Musica.olvidar()
	Fotos._vistas.clear()
	visto = false
	dejada = id
	fecha = escrita(Time.get_unix_time_from_system() + Time.get_time_zone_from_system().bias * 60)
	return guardar()
