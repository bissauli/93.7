extends SceneTree
# Sortea las plantas del valle una vez y las guarda. Hay que correrlo si cambia el mapa:
# godot --headless --path . -s luna/hornear.gd

func _initialize() -> void:
	var v := Valle.new()
	var r := Resource.new()
	r.set_meta("pasto", v.sortear_pasto())
	var e := ResourceSaver.save(r, Valle.HORNO, ResourceSaver.FLAG_COMPRESS)
	v.free()
	print("HORNO ", error_string(e))
	quit(0 if e == OK else 1)
