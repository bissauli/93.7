extends SceneTree
# Recorre el juego entero con el jugador real, sin teletransportes.
var m
var failed := false
func _initialize() -> void:
	run()
func wait(t: float) -> void:
	for i in int(t * 60): await physics_frame
func check(ok: bool, what: String) -> void:
	print("OK   " if ok else "FALLA ", what, "  pos=", m.player.position)
	if not ok: failed = true
func go(x: float, z: float, limit := 12.0) -> bool:
	Input.action_press("fwd")
	for i in int(limit * 60):
		var d := Vector2(x - m.player.position.x, z - m.player.position.z)
		if d.length() < 0.3:
			Input.action_release("fwd"); return true
		m.yaw = atan2(-d.x, -d.y)
		await physics_frame
		if m.ending != "": break
	Input.action_release("fwd"); return false
func run() -> void:
	for e in ["con_ella", "silencio"]:
		m = load("res://main.tscn").instantiate()
		root.add_child(m)
		await wait(0.2)
		m.start()
		check(not await go(0, 6, 7), "porton cerrado en estatica")
		m.freq = 93.7; await wait(0.2)
		check(await go(0, 4), "porton abierto en 93.7")
		await go(0, -3, 8); await wait(1)
		check(m.player.position.y > -2, "flota en la pileta")
		m.freq = 101; await wait(2)
		check(m.player.position.y < -3.3, "cae a la pileta vacia")
		check(await go(0, -16.5), "cruza el tunel")
		m.freq = 93.7; await wait(3)
		check(m.player.position.y > -2, "el agua lo sube")
		check(await go(-3, -16.5, 6) and m.player.position.y > -0.1, "sale al salon")
		check(not m.women[0].visible, "ella ya se fue del patio")
		await go(-2.8, -18.7)
		check(not await go(0, -22, 3), "pared entera en 93.7")
		m.freq = 101; await wait(0.3)
		check(await go(0, -19) and await go(0, -24), "sale por la pared rota")
		m.freq = 93.7; await wait(0.2)
		check(await go(1.5, -34.5), "llega hasta ella")
		if e == "silencio": m.freq = 101
		await wait(9)
		check(m.ending == e, "final " + e)
		m.queue_free(); await wait(0.2)
	print("RESULTADO: ", "FALLA" if failed else "TODO OK")
	quit(1 if failed else 0)
