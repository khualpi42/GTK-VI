extends Node3D

# GTK-VI: a small, offline Godot 4 school-adventure prototype.
# Friend names, room codes, and demo messages are never sent online.

var player: CharacterBody3D
var camera: Camera3D
var cart: Node3D
var riding_cart := false
var cart_speed := 0.0
var phone_open := false
var room_code := ""
var friend_names: Array[String] = ["AlexDemo", "SamDemo"]
var chat_lines: Array[String] = ["Demo chat: only visible on this device during this session."]
var story_step := 0
var story_score := 0
var story_questions: Array[Dictionary] = [
	{"prompt": "The school garden is dry. What should the team do?", "choices": ["Use the rain barrel", "Waste all the drinking water", "Leave the plants forever"], "answer": 0},
	{"prompt": "A new player wants to join your club. What is the kind choice?", "choices": ["Welcome them and explain the game", "Hide the rules", "Make fun of them"], "answer": 0},
	{"prompt": "You find a lost notebook. What should you do?", "choices": ["Give it to a teacher", "Post its private pages online", "Keep it"], "answer": 0}
]
var phone_panel: PanelContainer
var phone_page: VBoxContainer
var phone_status: Label

func _ready() -> void:
	_build_world()
	_build_player()
	_build_phone()
	_show_phone_page("Home")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB or event.keycode == KEY_P:
			phone_open = not phone_open
			phone_panel.visible = phone_open
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_E and not phone_open:
			_toggle_cart()

func _physics_process(delta: float) -> void:
	if riding_cart:
		_drive_cart(delta)
	else:
		_walk_player(delta)
	_update_camera(delta)

func _walk_player(delta: float) -> void:
	var input := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	# Also support WASD explicitly for desktop keyboards.
	if Input.is_key_pressed(KEY_A): input.x -= 1.0
	if Input.is_key_pressed(KEY_D): input.x += 1.0
	if Input.is_key_pressed(KEY_W): input.y -= 1.0
	if Input.is_key_pressed(KEY_S): input.y += 1.0
	input = input.limit_length(1.0)
	var direction := Vector3(input.x, 0.0, input.y)
	player.velocity.x = direction.x * 6.0
	player.velocity.z = direction.z * 6.0
	if not player.is_on_floor():
		player.velocity.y -= 24.0 * delta
	else:
		player.velocity.y = -0.5
	if Input.is_key_pressed(KEY_SPACE) and player.is_on_floor():
		player.velocity.y = 8.0
	player.move_and_slide()

func _drive_cart(delta: float) -> void:
	var throttle := 0.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): throttle += 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): throttle -= 1.0
	cart_speed = move_toward(cart_speed, throttle * 11.0, 10.0 * delta)
	var steer := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): steer += 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): steer -= 1.0
	cart.rotate_y(steer * delta * clamp(absf(cart_speed) / 5.0, 0.0, 1.0) * 1.5)
	cart.position += -cart.global_basis.z * cart_speed * delta
	cart.position.x = clampf(cart.position.x, -42.0, 42.0)
	cart.position.z = clampf(cart.position.z, -42.0, 42.0)

func _update_camera(delta: float) -> void:
	var target := cart.global_position if riding_cart else player.global_position
	var desired := target + Vector3(0, 11, 13)
	camera.global_position = camera.global_position.lerp(desired, minf(delta * 4.0, 1.0))
	camera.look_at(target + Vector3(0, 1.0, 0), Vector3.UP)

func _build_world() -> void:
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#a9c8ee")
	env.ambient_light_energy = 0.7
	environment.environment = env
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -28, 0)
	sun.light_energy = 1.2
	add_child(sun)

	_add_box("Campus lawn", Vector3(0, -0.35, 0), Vector3(100, 0.5, 100), Color("#79ae69"), true)
	_add_box("Main school", Vector3(0, 2.2, -15), Vector3(24, 5, 12), Color("#e9d7b4"), true)
	_add_box("School roof", Vector3(0, 5.1, -15), Vector3(25, 0.7, 13), Color("#c66d58"), false)
	_add_box("Front doors", Vector3(0, 1.1, -8.85), Vector3(2.2, 2.5, 0.2), Color("#49677b"), false)
	_add_box("Sign", Vector3(0, 4.05, -8.7), Vector3(8, 0.8, 0.25), Color("#f4c95d"), false)
	_add_box("Play court", Vector3(-20, 0.02, 4), Vector3(17, 0.08, 14), Color("#709bd0"), false)
	_add_box("Court stripe", Vector3(-20, 0.08, 4), Vector3(0.15, 0.03, 14), Color.WHITE, false)
	_add_box("Garden", Vector3(20, 0.04, -9), Vector3(13, 0.1, 10), Color("#8dbe72"), false)
	_add_box("Garden bed 1", Vector3(17, 0.25, -9), Vector3(3, 0.45, 5), Color("#644a37"), false)
	_add_box("Garden bed 2", Vector3(23, 0.25, -9), Vector3(3, 0.45, 5), Color("#644a37"), false)
	_add_box("Path", Vector3(0, 0.015, 5), Vector3(5, 0.06, 65), Color("#cbbda3"), false)
	_add_box("Path to school", Vector3(0, 0.02, -6), Vector3(5, 0.07, 15), Color("#cbbda3"), false)
	_add_box("Clubhouse", Vector3(28, 1.5, 16), Vector3(9, 3.5, 8), Color("#edbd73"), true)
	_add_box("Clubhouse roof", Vector3(28, 3.5, 16), Vector3(10, 0.5, 9), Color("#5b8394"), false)
	for i in range(12):
		var x := float((i % 4) * 22 - 33)
		var z := float(int(i / 4) * 20 - 25)
		_add_tree(Vector3(x, 0, z))
	_add_box("Welcome board", Vector3(0, 2.3, 6), Vector3(6, 2.3, 0.3), Color("#70a7ac"), false)
	_add_box("Cart parking", Vector3(8, 0.03, 3), Vector3(7, 0.08, 5), Color("#b9b4a9"), false)
	_add_box("Cart", Vector3(8, 0.8, 3), Vector3(2.5, 1, 1.5), Color("#f2bd48"), false)
	cart = get_node("Cart")
	_add_box("Cart canopy", Vector3(8, 1.55, 3), Vector3(2.2, 0.15, 1.4), Color("#4d8992"), false)

func _add_tree(at: Vector3) -> void:
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.22
	trunk_mesh.bottom_radius = 0.35
	trunk_mesh.height = 2.2
	trunk.mesh = trunk_mesh
	trunk.position = at + Vector3(0, 1.1, 0)
	trunk.material_override = _material(Color("#79523a"))
	add_child(trunk)
	var crown := MeshInstance3D.new()
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 1.35
	crown_mesh.height = 2.7
	crown.mesh = crown_mesh
	crown.position = at + Vector3(0, 2.7, 0)
	crown.material_override = _material(Color("#48885a"))
	add_child(crown)

func _add_box(node_name: String, at: Vector3, size: Vector3, color: Color, solid: bool) -> void:
	var box := MeshInstance3D.new()
	box.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	box.mesh = mesh
	box.material_override = _material(color)
	box.position = at
	if solid:
		var body := StaticBody3D.new()
		body.name = node_name + "Body"
		body.position = at
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		body.add_child(collision)
		add_child(body)
	add_child(box)

func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0, 1.2, 14)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.8
	collision.shape = capsule
	player.add_child(collision)
	var body := MeshInstance3D.new()
	var capsule_mesh := CapsuleMesh.new()
	capsule_mesh.radius = 0.42
	capsule_mesh.height = 1.8
	body.mesh = capsule_mesh
	body.material_override = _material(Color("#5279d1"))
	player.add_child(body)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.28
	head_mesh.height = 0.56
	head.mesh = head_mesh
	head.position = Vector3(0, 0.9, 0)
	head.material_override = _material(Color("#f0c39b"))
	player.add_child(head)
	add_child(player)
	camera = Camera3D.new()
	camera.position = Vector3(0, 11, 27)
	camera.current = true
	add_child(camera)

func _toggle_cart() -> void:
	if not riding_cart and player.global_position.distance_to(cart.global_position) < 4.0:
		riding_cart = true
		player.visible = false
		cart_speed = 0.0
		phone_status.text = "Driving the school cart — E to hop out."
	elif riding_cart:
		riding_cart = false
		player.global_position = cart.global_position + Vector3(2.5, 0.5, 0)
		player.velocity = Vector3.ZERO
		player.visible = true
		phone_status.text = "On foot — walk to the yellow cart and press E."

func _build_phone() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var hud := Label.new()
	hud.text = "WASD / arrows: move or drive   •   Space: jump   •   E: use cart   •   Tab/P: phone"
	hud.position = Vector2(18, 14)
	hud.add_theme_font_size_override("font_size", 17)
	hud.add_theme_color_override("font_color", Color.WHITE)
	layer.add_child(hud)
	phone_panel = PanelContainer.new()
	phone_panel.position = Vector2(18, 52)
	phone_panel.custom_minimum_size = Vector2(360, 590)
	phone_panel.size = Vector2(360, 590)
	phone_panel.visible = false
	layer.add_child(phone_panel)
	var shell := VBoxContainer.new()
	shell.add_theme_constant_override("separation", 8)
	phone_panel.add_child(shell)
	var title := Label.new()
	title.text = "GTK-VI  •  FRIEND PHONE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 21)
	shell.add_child(title)
	var tabs := HBoxContainer.new()
	shell.add_child(tabs)
	for tab_name in ["Home", "Friends", "Host", "Story", "Texts"]:
		var button := Button.new()
		button.text = tab_name
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_show_phone_page.bind(tab_name))
		tabs.add_child(button)
	phone_status = Label.new()
	phone_status.text = "On foot — walk to the yellow cart and press E."
	phone_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shell.add_child(phone_status)
	var divider := HSeparator.new()
	shell.add_child(divider)
	phone_page = VBoxContainer.new()
	phone_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	phone_page.add_theme_constant_override("separation", 8)
	shell.add_child(phone_page)

func _clear_phone_page() -> void:
	for child in phone_page.get_children():
		child.queue_free()

func _phone_label(text: String, prominent := false) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if prominent: label.add_theme_font_size_override("font_size", 19)
	phone_page.add_child(label)
	return label

func _phone_button(text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 38
	button.pressed.connect(action)
	phone_page.add_child(button)

func _show_phone_page(tab_name: String) -> void:
	if phone_page == null: return
	_clear_phone_page()
	match tab_name:
		"Home":
			_phone_label("Your in-game phone", true)
			_phone_label("Explore the school campus, visit the garden and clubhouse, or take the little yellow cart for a drive.")
			_phone_label("This is an offline prototype. No real friends, online rooms, or messages connect to the game.")
			_phone_label("Safety: don't share your real name, address, school, phone number, password, or live location in games.")
		"Friends": _show_friends_page()
		"Host": _show_host_page()
		"Story": _show_story_page()
		"Texts": _show_texts_page()

func _show_friends_page() -> void:
	_phone_label("Friends (nickname demo)", true)
	_phone_label("These nicknames stay in memory only while the game is open. Ask a parent or guardian before using any online friend feature.")
	for friend in friend_names:
		_phone_label("• " + friend)
	var name_input := LineEdit.new()
	name_input.placeholder_text = "Nickname only — no personal details"
	phone_page.add_child(name_input)
	_phone_button("Add nickname", func():
		var nickname := name_input.text.strip_edges()
		if nickname.is_empty():
			phone_status.text = "Type a nickname first."
		elif nickname.length() > 20:
			phone_status.text = "Nicknames must be 20 characters or fewer."
		elif friend_names.has(nickname):
			phone_status.text = "That nickname is already listed."
		else:
			friend_names.append(nickname)
			phone_status.text = "Added local demo nickname."
			_show_phone_page("Friends")
	)

func _show_host_page() -> void:
	_phone_label("Host a story room", true)
	_phone_label("Create a pretend room code like a classroom quiz lobby. It is not an online room and other players cannot join yet.")
	if room_code.is_empty():
		_phone_button("Create demo room code", func():
			room_code = str(randi_range(100000, 999999))
			_show_phone_page("Host")
		)
	else:
		_phone_label("Demo room code: " + room_code, true)
		_phone_button("Start story mode", func(): _show_phone_page("Story"))
		_phone_button("Clear code", func():
			room_code = ""
			_show_phone_page("Host")
		)

func _show_story_page() -> void:
	_phone_label("The Helpful Club", true)
	if story_step >= story_questions.size():
		_phone_label("Story complete! Team points: %d / %d" % [story_score, story_questions.size()])
		_phone_label("You helped the club make kind and thoughtful choices.")
		_phone_button("Play again", func():
			story_step = 0
			story_score = 0
			_show_phone_page("Story")
		)
		return
	var question: Dictionary = story_questions[story_step]
	_phone_label("Scene %d of %d" % [story_step + 1, story_questions.size()])
	_phone_label(str(question["prompt"]))
	for i in range(question["choices"].size()):
		var choice_index := i
		_phone_button(str(question["choices"][i]), func(): _answer_story(choice_index))
	_phone_label("Team points: %d" % story_score)

func _answer_story(choice_index: int) -> void:
	var question: Dictionary = story_questions[story_step]
	if choice_index == int(question["answer"]): story_score += 1
	story_step += 1
	_show_phone_page("Story")

func _show_texts_page() -> void:
	_phone_label("Texts (offline demo)", true)
	_phone_label("Pretend messages are stored only in this running game and are not delivered to anyone.")
	for line in chat_lines:
		_phone_label(line)
	var message_input := LineEdit.new()
	message_input.placeholder_text = "Write a kind demo message"
	phone_page.add_child(message_input)
	_phone_button("Add to local demo chat", func():
		var message := message_input.text.strip_edges()
		if message.is_empty():
			phone_status.text = "Write a message first."
		elif message.length() > 120:
			phone_status.text = "Keep demo messages under 120 characters."
		else:
			chat_lines.append("You: " + message)
			phone_status.text = "Added to local demo chat only."
			_show_phone_page("Texts")
	)
