extends Node3D
# 93.7 - la radio decide que version del motel existe.

const STATION := 93.7
const BEAT := 60.0 / 78.0 # tempo aproximado, no medido
const SURFACE := -0.3
const WATER: Array[AABB] = [
	AABB(Vector3(-5, -3.5, -8), Vector3(10, 3.5, 10)),
	AABB(Vector3(-1.5, -3.5, -18), Vector3(3, 3.5, 3)),
]

var freq := 98.0
var tuned := false
var signal_level := 0.0
var playing := false
var ending := ""
var stage := 0 # en cual de los tres lugares esta ella
var reached := false
var end_time := 0.0
var fade := 0.0
var clock := 0.0
var js_timer := 0.0
var yaw := 0.0
var pitch := 0.0

var player: CharacterBody3D
var cam: Camera3D
var worlds := {} # true = 93.7, false = estatica
var solids := {true: [], false: []}
var women: Array[Node3D] = []
var dancers: Array[Node3D] = []
var beat_lights: Array[OmniLight3D] = []
var env: Environment
var sign_mat: StandardMaterial3D
var sign_light: OmniLight3D
var noise: AudioStreamPlayer
var post: ShaderMaterial
var dial: Control
var title: Control

func _ready() -> void:
	setup_input()
	for k in [true, false]:
		worlds[k] = Node3D.new()
		add_child(worlds[k])
	setup_sky()
	build_ground()
	build_motel()
	build_desert()
	build_player()
	build_ui()
	setup_noise()
	set_world(false)

func setup_input() -> void:
	var keys := {"fwd": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN], "left": [KEY_A], "right": [KEY_D],
		"dial_down": [KEY_Q, KEY_LEFT], "dial_up": [KEY_E, KEY_RIGHT]}
	for a in keys:
		if InputMap.has_action(a):
			continue
		InputMap.add_action(a)
		for k in keys[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)

# ---------- construccion ----------
func mat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.95
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m

# Caja por esquinas. where: null = siempre, true/false = solo en ese mundo.
func box(a: Vector3, b: Vector3, m: Material, where = null, solid := true) -> MeshInstance3D:
	var parent: Node3D = self if where == null else worlds[where]
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = b - a
	bm.material = m
	mi.mesh = bm
	mi.position = (a + b) * 0.5
	parent.add_child(mi)
	if solid:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = b - a
		cs.shape = s
		body.add_child(cs)
		mi.add_child(body)
		if where != null:
			solids[where].append({"box": AABB(a, b - a), "shape": cs})
	return mi

func lamp(p: Vector3, c: Color, energy: float, reach: float, where = null) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = c
	l.light_energy = energy
	l.omni_range = reach
	(self if where == null else worlds[where]).add_child(l)
	return l

func setup_sky() -> void:
	var sh := Shader.new()
	sh.code = """shader_type sky;
float h(vec3 p){return fract(sin(dot(p,vec3(12.98,78.23,37.71)))*43758.54);}
void sky(){
	vec3 g=floor(EYEDIR*170.0);
	float s=step(0.9975,h(g))*h(g+3.0)*smoothstep(0.03,0.35,EYEDIR.y);
	vec3 base=mix(vec3(0.05,0.055,0.11),vec3(0.008,0.01,0.03),clamp(EYEDIR.y*2.0,0.0,1.0));
	COLOR=base+vec3(s);
}"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	var sky := Sky.new()
	sky.sky_material = sm
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.42, 0.65)
	env.ambient_light_energy = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.055, 0.11)
	env.fog_density = 0.018
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.glow_intensity = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-42, 35, 0)
	moon.light_color = Color(0.55, 0.65, 1.0)
	moon.light_energy = 0.8
	add_child(moon)

func build_ground() -> void:
	var sand := mat(Color(0.36, 0.29, 0.25))
	var y := -4.5
	box(Vector3(-40, y, 2), Vector3(40, 0, 60), sand)
	box(Vector3(-40, y, -8), Vector3(-5, 0, 2), sand)
	box(Vector3(5, y, -8), Vector3(40, 0, 2), sand)
	box(Vector3(-40, y, -15), Vector3(-1, 0, -8), sand)
	box(Vector3(1, y, -15), Vector3(40, 0, -8), sand)
	box(Vector3(-1, -1.1, -15), Vector3(1, 0, -8), sand)
	box(Vector3(-40, y, -18), Vector3(-1.5, 0, -15), sand)
	box(Vector3(1.5, y, -18), Vector3(40, 0, -15), sand)
	box(Vector3(-40, y, -70), Vector3(40, 0, -18), sand)
	box(Vector3(-6, y, -19), Vector3(6, -3.5, 3), mat(Color(0.3, 0.42, 0.45)))
	# borde de la pileta
	var rim := mat(Color(0.55, 0.58, 0.6))
	box(Vector3(-5.5, 0, 2), Vector3(5.5, 0.04, 2.5), rim, null, false)
	box(Vector3(-5.5, 0, -8.5), Vector3(5.5, 0.04, -8), rim, null, false)
	box(Vector3(-5.5, 0, -8), Vector3(-5, 0.04, 2), rim, null, false)
	box(Vector3(5, 0, -8), Vector3(5.5, 0.04, 2), rim, null, false)
	# agua y reja: solo en 93.7
	var w := mat(Color(0.1, 0.65, 0.8, 0.55), 0.5)
	w.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	w.cull_mode = BaseMaterial3D.CULL_DISABLED
	box(Vector3(-5, SURFACE - 0.02, -8), Vector3(5, SURFACE, 2), w, true, false)
	box(Vector3(-1.5, SURFACE - 0.02, -18), Vector3(1.5, SURFACE, -15), w, true, false)
	box(Vector3(-1, -3.5, -8.2), Vector3(1, -1.1, -8), mat(Color(0.3, 0.6, 0.65)), true)
	lamp(Vector3(0, -2, -3), Color(0.2, 0.8, 1), 3, 9, true)
	# lampara roja olvidada en el tunel: solo en estatica
	box(Vector3(-0.1, -1.3, -10.1), Vector3(0.1, -1.1, -9.9), mat(Color(1, 0.2, 0.1), 3), false, false)
	lamp(Vector3(0, -1.6, -10), Color(1, 0.25, 0.12), 3, 8, false)
	lamp(Vector3(0, -2.2, -16.5), Color(1, 0.25, 0.12), 1.5, 5, false)
	# ruta y auto roto
	box(Vector3(-40, 0, 24), Vector3(40, 0.02, 31), mat(Color(0.07, 0.07, 0.09)), null, false)
	for i in 14:
		box(Vector3(-39 + i * 6, 0.02, 27.4), Vector3(-36.5 + i * 6, 0.03, 27.6), mat(Color(0.6, 0.55, 0.3)), null, false)
	car(Vector3(5, 0, 25), Color(0.2, 0.24, 0.3), null)
	# limites
	for b in [[Vector3(-41, -5, -70), Vector3(-40, 12, 60)], [Vector3(40, -5, -70), Vector3(41, 12, 60)],
			[Vector3(-40, -5, 36), Vector3(40, 12, 37)], [Vector3(-40, -5, -51), Vector3(40, 12, -50)]]:
		box(b[0], b[1], mat(Color.BLACK)).mesh = null

func car(p: Vector3, c: Color, where) -> void:
	var m := mat(c)
	box(p + Vector3(-1, 0.35, -2.2), p + Vector3(1, 0.95, 2.2), m, where)
	box(p + Vector3(-0.85, 0.95, -1), p + Vector3(0.85, 1.5, 1.3), mat(Color(0.05, 0.06, 0.09)), where)
	for x in [-1.0, 0.8]:
		for z in [-1.6, 1.0]:
			box(p + Vector3(x, 0, z), p + Vector3(x + 0.2, 0.62, z + 0.62), mat(Color(0.02, 0.02, 0.02)), where, false)

func build_motel() -> void:
	var plaster := mat(Color(0.42, 0.36, 0.4))
	var dark := mat(Color(0.06, 0.06, 0.08))
	# muro del frente; el porton cambia con el dial
	box(Vector3(-40, 0, 9.8), Vector3(-2, 3, 10.2), plaster)
	box(Vector3(2, 0, 9.8), Vector3(40, 3, 10.2), plaster)
	for i in 6:
		box(Vector3(-2, i * 0.5, 9.9), Vector3(2, i * 0.5 + 0.46, 10.1), mat(Color(0.2, 0.15, 0.12)), false)
	# patio y edificio
	for x in [-20.0, 19.7]:
		box(Vector3(x, 0, -20), Vector3(x + 0.3, 3.5, 10), plaster)
	box(Vector3(-20, 0, -12.2), Vector3(20, 3.5, -12), plaster)
	box(Vector3(-20, 0, -20.2), Vector3(-2, 3.5, -20), plaster)
	box(Vector3(2, 0, -20.2), Vector3(20, 3.5, -20), plaster)
	box(Vector3(-2, 0, -20.2), Vector3(2, 3.5, -20), plaster, true) # pared entera solo en 93.7
	box(Vector3(-6.2, 0, -20), Vector3(-6, 3.5, -12), plaster)
	box(Vector3(6, 0, -20), Vector3(6.2, 3.5, -12), plaster)
	box(Vector3(-20.5, 3.5, -20.5), Vector3(20.5, 3.8, -10.5), dark)
	for i in 4:
		box(Vector3(-2.4 + i * 1.3, 0, -21 - (i % 2) * 0.6), Vector3(-1.9 + i * 1.3, 0.3, -20.5 - (i % 2) * 0.6), plaster, false, false)
	for x in [-17.0, -12.0, -7.5, 6.5, 11.0, 16.0]:
		box(Vector3(x, 0, -12), Vector3(x + 1, 2.2, -11.95), mat(Color(0.22, 0.12, 0.12)), null, false)
		box(Vector3(x + 1.4, 0.9, -12), Vector3(x + 2.9, 2, -11.95), mat(Color(1, 0.6, 0.25), 1.6), true, false)
		box(Vector3(x + 1.4, 0.9, -12), Vector3(x + 2.9, 2, -11.95), dark, false, false)
	for x in [-14.0, 0.0, 14.0]:
		beat_lights.append(lamp(Vector3(x, 2.8, -10), Color(1, 0.55, 0.3), 2, 10, true))
	# cartel
	box(Vector3(6, 0, 11), Vector3(6.25, 6.5, 11.25), dark)
	sign_mat = mat(Color(1, 0.18, 0.4), 0.01)
	box(Vector3(3.6, 5, 11.2), Vector3(8.6, 6.6, 11.3), dark, null, false)
	var t := Label3D.new()
	t.text = "MOTEL"
	t.font_size = 220
	t.pixel_size = 0.006
	t.outline_size = 0
	t.position = Vector3(6.1, 5.8, 11.36)
	t.modulate = Color(1, 0.3, 0.5)
	t.name = "Sign"
	add_child(t)
	box(Vector3(3.6, 4.85, 11.2), Vector3(8.6, 4.95, 11.4), sign_mat, null, false)
	sign_light = lamp(Vector3(6.1, 5.4, 13), Color(1, 0.2, 0.45), 0, 16)
	# salon: rocola y gente
	box(Vector3(-5.6, 0, -14.2), Vector3(-4.4, 1.7, -13.4), mat(Color(0.12, 0.08, 0.08)))
	box(Vector3(-5.4, 0.8, -14.25), Vector3(-4.6, 1.5, -14.2), mat(Color(1, 0.65, 0.2), 3), true, false)
	beat_lights.append(lamp(Vector3(-4, 1.8, -15), Color(1, 0.6, 0.25), 3, 9, true))
	beat_lights.append(lamp(Vector3(4, 2.6, -17), Color(0.9, 0.2, 0.6), 2, 7, true))
	for p in [Vector3(3.4, 0, -14), Vector3(4.3, 0, -14.4), Vector3(-3.6, 0, -18.6), Vector3(-4.5, 0, -18.2), Vector3(4.4, 0, -18.8)]:
		var d := person(Color(0.1, 0.07, 0.12), false)
		d.position = p
		worlds[true].add_child(d)
		dancers.append(d)
	# ella: siempre un poco mas adelante
	for p in [Vector3(0, 0, -10.3), Vector3(-3.2, 0, -14), Vector3(2.2, 0, -37)]:
		var w := person(Color(0.75, 0.32, 0.2), true)
		w.position = p
		worlds[true].add_child(w)
		women.append(w)

func person(c: Color, dress: bool) -> Node3D:
	var n := Node3D.new()
	var m := mat(c, 0.25 if dress else 0.0)
	var hair := mat(Color(0.05, 0.03, 0.03))
	var parts := [ # radio arriba, radio abajo, alto, centro y, material
		[0.14, 0.34 if dress else 0.17, 0.95, 0.5, m],
		[0.2, 0.14, 0.5, 1.2, m],
		[0.05, 0.06, 0.12, 1.5, mat(Color(0.5, 0.36, 0.3))]]
	for a in parts:
		var mi := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = a[0]
		cy.bottom_radius = a[1]
		cy.height = a[2]
		cy.material = a[4]
		mi.mesh = cy
		mi.position.y = a[3]
		n.add_child(mi)
	for s in ([[0.13, 1.64, 0.0], [0.14, 1.5, 0.05]] if dress else [[0.13, 1.64, 0.0]]):
		var h := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = s[0]
		sp.height = s[0] * (2.0 if s[1] > 1.6 else 3.2)
		sp.material = hair
		h.mesh = sp
		h.position = Vector3(0, s[1], s[2])
		n.add_child(h)
	return n

func build_desert() -> void:
	var rock := mat(Color(0.16, 0.12, 0.13))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1993
	for i in 26:
		var x := rng.randf_range(-38, 38)
		var z := rng.randf_range(-49, -26) if i % 2 else rng.randf_range(13, 22)
		if absf(x) < 8:
			continue
		var h := rng.randf_range(1.2, 2.8)
		box(Vector3(x - 0.15, 0, z - 0.15), Vector3(x + 0.15, h, z + 0.15), mat(Color(0.12, 0.2, 0.16)))
		box(Vector3(x, h * 0.5, z - 0.1), Vector3(x + 0.6, h * 0.5 + 0.2, z + 0.1), mat(Color(0.12, 0.2, 0.16)), null, false)
	for i in 9:
		var x := -60.0 + i * 15
		box(Vector3(x, 0, -85), Vector3(x + rng.randf_range(9, 16), rng.randf_range(5, 13), -75), rock, null, false)
	# el auto de ella
	car(Vector3(4, 0, -39), Color(0.35, 0.08, 0.08), true)
	for x in [3.1, 4.5]:
		box(Vector3(x, 0.6, -36.8), Vector3(x + 0.4, 0.8, -36.75), mat(Color(1, 0.08, 0.05), 4), true, false)
	lamp(Vector3(4, 0.8, -36), Color(1, 0.12, 0.08), 4, 12, true)
	lamp(Vector3(4, 1, -44), Color(1, 0.85, 0.6), 4, 14, true)

func build_player() -> void:
	player = CharacterBody3D.new()
	player.position = Vector3(0, 0.05, 23)
	var cs := CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.35
	c.height = 1.7
	cs.shape = c
	cs.position.y = 0.85
	player.add_child(cs)
	cam = Camera3D.new()
	cam.position.y = 1.55
	cam.fov = 72
	cam.far = 200
	player.add_child(cam)
	add_child(player)

func build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, filter_linear;
uniform float sig=0.0; uniform float fade=0.0; uniform vec3 fade_col : source_color=vec3(1.0,0.6,0.4);
float h(vec2 p){return fract(sin(dot(p,vec2(12.98,78.23)))*43758.54);}
void fragment(){
	vec2 uv=SCREEN_UV;
	float weak=1.0-abs(sig*2.0-1.0);
	uv.x+=(h(vec2(floor(uv.y*180.0),floor(TIME*20.0)))-0.5)*0.03*weak;
	vec3 c=texture(scr,uv).rgb;
	float l=dot(c,vec3(0.3,0.59,0.11));
	c=mix(mix(vec3(l),c,0.45)*vec3(0.85,0.95,1.15),c*vec3(1.1,1.0,0.95),sig);
	c+=(h(floor(FRAGCOORD.xy*0.5)+fract(TIME)*91.0)-0.5)*(0.05+0.2*weak);
	c*=1.0-0.55*pow(length(SCREEN_UV-0.5)*1.35,2.5);
	COLOR=vec4(mix(c,fade_col,fade),1.0);
}"""
	post = ShaderMaterial.new()
	post.shader = sh
	r.material = post
	layer.add_child(r)
	dial = Control.new()
	dial.set_anchors_preset(Control.PRESET_FULL_RECT)
	dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dial.draw.connect(draw_dial)
	dial.visible = false
	layer.add_child(dial)
	title = CenterContainer.new()
	title.set_anchors_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 30)
	title.add_child(v)
	var t := Label.new()
	t.text = "93.7"
	t.add_theme_font_size_override("font_size", 130)
	t.add_theme_color_override("font_color", Color(1, 0.62, 0.42))
	v.add_child(t)
	var b := Button.new()
	b.text = "Encender"
	b.flat = true
	b.add_theme_font_size_override("font_size", 30)
	b.pressed.connect(start)
	v.add_child(b)
	layer.add_child(title)

func draw_dial() -> void:
	var w := 420.0
	var o := Vector2(dial.size.x * 0.5 - w * 0.5, dial.size.y - 46)
	var c := Color(1, 0.7, 0.45, 0.35 + 0.5 * signal_level)
	for i in 41:
		var x := o.x + w * i / 40.0
		dial.draw_line(Vector2(x, o.y), Vector2(x, o.y - (14 if i % 4 == 0 else 7)), c, 1.0)
	var nx := o.x + w * (freq - 88.0) / 20.0
	dial.draw_line(Vector2(nx, o.y + 6), Vector2(nx, o.y - 22), Color(1, 0.25, 0.2), 2.0)
	dial.draw_string(ThemeDB.fallback_font, Vector2(o.x, o.y - 30), "%.1f" % freq, HORIZONTAL_ALIGNMENT_CENTER, w, 20, c)

func setup_noise() -> void:
	var data := PackedByteArray()
	data.resize(44100)
	var low := 0.0
	for i in 22050:
		low = lerpf(low, randf_range(-1, 1), 0.45)
		data.encode_s16(i * 2, int(low * 15000))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = 22050
	s.data = data
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = 22050
	noise = AudioStreamPlayer.new()
	noise.stream = s
	noise.volume_db = -60
	add_child(noise)

# ---------- juego ----------
func js(code: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval(code, true)

func start() -> void:
	title.visible = false
	dial.visible = true
	playing = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	noise.play()
	js("radio.start()")

func _unhandled_input(e: InputEvent) -> void:
	if not playing:
		if ending != "" and fade >= 1.0 and e is InputEventMouseButton and e.pressed:
			get_tree().reload_current_scene()
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= e.relative.x * 0.0022
		pitch = clampf(pitch - e.relative.y * 0.0022, -1.4, 1.4)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			turn_dial(0.3)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			turn_dial(-0.3)
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func turn_dial(d: float) -> void:
	freq = clampf(freq + d, 88.0, 108.0)

func set_world(v: bool) -> void:
	tuned = v
	for k in worlds:
		worlds[k].visible = k == v
		for s in solids[k]:
			s.shape.set_deferred("disabled", k != v)

# No materializar una pared encima del jugador: espera a que salga.
func blocked(v: bool) -> bool:
	var me := AABB(player.position + Vector3(-0.4, 0.05, -0.4), Vector3(0.8, 1.65, 0.8))
	for s in solids[v]:
		if s.box.intersects(me):
			return true
	return false

func _physics_process(dt: float) -> void:
	if not playing:
		return
	turn_dial(Input.get_axis("dial_down", "dial_up") * 5.0 * dt)
	var want := absf(freq - STATION) < 0.6
	if want != tuned and not blocked(want):
		set_world(want)
	player.rotation.y = yaw
	cam.rotation.x = pitch
	var i := Input.get_vector("left", "right", "fwd", "back")
	var dir := player.basis * Vector3(i.x, 0, i.y)
	var v := player.velocity
	var depth := water_depth()
	var speed := 3.6 if depth <= 0.0 else 2.4
	v.x = move_toward(v.x, dir.x * speed, 25 * dt)
	v.z = move_toward(v.z, dir.z * speed, 25 * dt)
	if depth > 0.0:
		v.y = move_toward(v.y, clampf((depth - 1.2) * 4.0, -1.5, 2.6), 14 * dt)
		if depth < 1.5 and player.is_on_wall() and dir.length() > 0.1:
			v.y = 6.0 # trepar el borde
	else:
		v.y -= 12.0 * dt
	player.velocity = v
	player.move_and_slide()
	update_story(dt)

func water_depth() -> float:
	if not tuned:
		return 0.0
	for w in WATER:
		if w.grow(0.01).has_point(player.position):
			return maxf(SURFACE - player.position.y, 0.0)
	return 0.0

func update_story(dt: float) -> void:
	var p := player.position
	# ella nunca esta en dos lugares: si la pasaste de largo, ya se fue
	stage = maxi(stage, 2 if p.z < -21.0 else (1 if p.z < -12.0 else 0))
	for n in 3:
		women[n].visible = n == stage
	if tuned:
		if stage < 2:
			var w := women[stage]
			if p.distance_to(w.position) < [5.0, 2.6][stage]:
				stage += 1 # queda solo el cigarrillo
				box(w.position + Vector3(0, 0.02, 0), w.position + Vector3(0.07, 0.04, 0.02), mat(Color(1, 0.4, 0.1), 5), true, false)
		if p.distance_to(women[2].position) < 3.2:
			reached = true
			end_time += dt
			if end_time > 7.0:
				finish("con_ella")
		else:
			end_time = 0.0
	elif reached:
		end_time = minf(end_time, 0.0) - dt
		if end_time < -6.0:
			finish("silencio")

func finish(e: String) -> void:
	ending = e
	playing = false
	dial.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	post.set_shader_parameter("fade_col", Color(1, 0.72, 0.52) if e == "con_ella" else Color(0.005, 0.007, 0.02))
	if e == "silencio":
		js("radio.stop()")

func _process(dt: float) -> void:
	clock += dt
	var target := clampf(1.0 - (absf(freq - STATION) - 0.4) / 2.6, 0.0, 1.0)
	signal_level = lerpf(signal_level, target, 1.0 - exp(-8.0 * dt))
	if ending != "":
		fade = minf(fade + dt / 5.0, 1.0)
	post.set_shader_parameter("sig", signal_level if ending != "silencio" else 0.0)
	post.set_shader_parameter("fade", fade)
	# vals: el primer tiempo pesa mas
	var b := clock / BEAT
	var pulse := exp(-3.0 * fposmod(b, 1.0)) * (1.0 if int(b) % 3 == 0 else 0.4)
	for l in beat_lights:
		l.light_energy = 1.6 + 1.8 * pulse
	for k in dancers.size():
		dancers[k].rotation.z = sin(b * TAU / 6.0 + k * 0.4) * 0.09
		dancers[k].rotation.y = b * TAU / 24.0 + k * 2.0
	women[1].rotation.z = sin(b * TAU / 6.0) * 0.06
	var flick := signal_level * (1.0 if tuned else 0.35 + 0.65 * randf())
	sign_mat.emission_energy_multiplier = 3.0 * flick
	sign_light.light_energy = 4.0 * flick
	get_node("Sign").modulate = Color(0.16, 0.12, 0.15).lerp(Color(1.4, 0.4, 0.65), flick)
	env.ambient_light_color = Color(0.35, 0.42, 0.65).lerp(Color(0.62, 0.42, 0.5), signal_level)
	noise.volume_db = linear_to_db(maxf((1.0 - signal_level) * 0.12 * (1.0 - fade), 0.0001))
	dial.queue_redraw()
	js_timer -= dt
	if js_timer <= 0.0:
		js_timer = 0.1
		if playing or ending == "con_ella":
			js("radio.vol(%d)" % int(signal_level * signal_level * 100.0 * (1.0 - fade * 0.6)))
