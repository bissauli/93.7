class_name Fotos
extends RefCounted
## Lo que se puede encontrar en el valle, y las fotos guardadas en el disco. Todo es estatico.
## Una foto de algo de la lista se guarda dos veces: en el rollo, y con el nombre de esa cosa para el album.

const HOJAS := ["The river", "The clearing", "The parchment hills", "The dry tide", "The grey wood", "The bright hill", "The sky"]
const LISTA := [ # id, titulo, hoja, lo que se lee al encontrarlo
	["dock", "The end of the dock", 0, "The water is very quiet out here."],
	["appletree", "The apple tree", 0, "It came from just one seed."],
	["rowboat", "Somebody's rowboat", 0, "Nobody has untied it yet."],
	["curls", "The tall curls", 0, "I used to think they were waves."],
	["fly0", "River butterfly", 0, "Hold still. Thank you."],
	["lights", "Paper lights", 1, "They come on by themselves."],
	["cat", "Nobody's cat", 1, "He was here before the blanket."],
	["mugs", "Two mugs", 1, "Still a little warm."],
	["fly1", "Peach butterfly", 1, "The colour of the inside of a shell."],
	["twosuns", "The two suns", 2, "They look back, if you wait."],
	["orchard", "The arms-up orchard", 2, "Everyone here is saying hello."],
	["door", "A door", 2, "No house. It opens anyway."],
	["pinwheels", "Pinwheels", 2, "So that's where the wind goes."],
	["fly2", "Honey butterfly", 2, "It smells like toast up here."],
	["whale", "The sleeping whale", 3, "Shh. It's dreaming of water."],
	["coral", "Dry coral", 3, "There was a sea here once."],
	["rays", "Folded light", 3, "Somebody ironed the sun."],
	["paperboat", "A paper boat", 3, "It hasn't sunk yet."],
	["fly3", "Tide butterfly", 3, "It sounds like the sea, up close."],
	["deer", "The white deer", 4, "It was there. I have proof."],
	["note", "A yellow note", 4, "That isn't my handwriting."],
	["swing", "The swing", 4, "It never quite stops."],
	["mushrooms", "A ring of mushrooms", 4, "I didn't step inside. Just in case."],
	["fly4", "Ghost butterfly", 4, "Almost not there."],
	["bench", "The bench on the hill", 5, "There's room for two."],
	["kite", "The kite", 5, "Nobody is holding it."],
	["fireflies", "Fireflies", 5, "Like the sky came down to look."],
	["moon", "The tangerine moon", 5, "It looks good enough to peel."],
	["fly5", "Clover butterfly", 5, "It landed on my shoe first."],
	["fish0", "The wavy one", 6, "It swims like it's humming."],
	["fish1", "The one with suns", 6, "It has a whole summer on its side."],
	["fish2", "The one with sails", 6, "It turns when the wind turns."],
	["fish3", "The one with scales", 6, "I counted. I lost count."],
	["school", "All of them at once", 6, "Nobody is going to believe me."],
]

## Lo que tiene que pasar para que salga. Lo que no esta aca esta siempre en su lugar.
const CUANDO := {
	"moon": "Only at night.\nSit down and the day goes by faster.",
	"fireflies": "Only at night.\nSit down and the day goes by faster.",
	"school": "Six fish or more\nin the same photo.",
	"deer": "Stay a few steps away.\nIf it fades, it's already\nsomewhere else in the wood.",
	"kite": "Look up.",
	"rays": "Look up.",
	"fly": "Running scares them.\nThey land if you wait.",
	"fish": "It never stops.\nIt always comes around again.",
}

static var carpeta := "user://photos"
static var _vistas := {} # archivo -> textura

static func fila(id: String) -> Array:
	for f: Array in LISTA:
		if f[0] == id: return f
	return []

static func cuando(id: String) -> String:
	return CUANDO.get(id, CUANDO.get(id.rstrip("0123456789"), "It's always there."))

static func de_hoja(h: int) -> Array[String]:
	var r: Array[String] = []
	for f: Array in LISTA:
		if f[2] == h: r.append(f[0])
	return r

static func archivo(id: String) -> String:
	return "%s/%s.webp" % [carpeta, id]

static func tiene(id: String) -> bool:
	return FileAccess.file_exists(archivo(id))

static func cuantas() -> int:
	return LISTA.filter(func(f: Array) -> bool: return tiene(f[0])).size()

## Todas las fotos sacadas, de la mas nueva a la mas vieja.
static func rollo() -> PackedStringArray:
	var r := PackedStringArray()
	for f in DirAccess.get_files_at(carpeta) if DirAccess.dir_exists_absolute(carpeta) else PackedStringArray():
		if f.begins_with("photo_") and f.ends_with(".webp"): r.append(carpeta + "/" + f)
	r.sort()
	r.reverse()
	return r

## Devuelve OK o el error del disco.
static func guardar(foto: Image, id := "") -> Error:
	var e := DirAccess.make_dir_recursive_absolute(carpeta)
	if e != OK and not DirAccess.dir_exists_absolute(carpeta):
		return e
	var ya := rollo()
	var n := ya[0].get_file().trim_prefix("photo_").to_int() + 1 if ya.size() else 1
	e = foto.save_webp("%s/photo_%05d.webp" % [carpeta, n], true, 0.92)
	if e == OK and id != "":
		e = foto.save_webp(archivo(id), true, 0.92)
		_vistas.erase(archivo(id))
	return e

static func textura(donde: String) -> Texture2D:
	if not _vistas.has(donde):
		var im := Image.load_from_file(donde) if FileAccess.file_exists(donde) else null
		if im == null or im.is_empty(): # borrada o rota: un papel en blanco
			im = Image.create(8, 8, false, Image.FORMAT_RGB8)
			im.fill(Color(0.93, 0.92, 0.90))
		im.generate_mipmaps()
		if _vistas.size() > 80: _vistas.clear()
		_vistas[donde] = ImageTexture.create_from_image(im)
	return _vistas[donde]

## El dibujo de lo que falta encontrar: lo que quedo de la foto del de antes.
static func vista(id: String) -> Texture2D:
	var r := Vuelta.remanente(id)
	if r != "": return textura(r)
	var p := "res://luna/vistas/%s.webp" % id
	return load(p) if ResourceLoader.exists(p) else load("res://luna/papel.png")
