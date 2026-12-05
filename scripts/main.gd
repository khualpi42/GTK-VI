extends Control

# GTK-VI phone prototype. All friend lists and messages stay on this device;
# this demo does not connect to the internet or send personal information.

var page: VBoxContainer
var room_code := ""
var friend_names: Array[String] = ["AlexDemo", "SamDemo"]
var chat_lines: Array[String] = ["Demo chat: messages are only saved while this game is running."]
var story_step := 0
var story_score := 0
var story_questions: Array[Dictionary] = [
	{"prompt": "The school garden is dry. What should the team do?", "choices": ["Use the rain barrel", "Waste all the drinking water", "Leave the plants forever"], "answer": 0},
	{"prompt": "A new player wants to join your club. What is the kind choice?", "choices": ["Welcome them and explain the game", "Hide the rules", "Make fun of them"], "answer": 0},
	{"prompt": "You find a lost notebook. What should you do?", "choices": ["Give it to a teacher", "Post its private pages online", "Keep it"], "answer": 0}
]

func _ready() -> void:
	_build_shell()
	show_tab("Home")

func _build_shell() -> void:
	var background := ColorRect.new()
	background.color = Color("#101522")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var phone := PanelContainer.new()
	phone.custom_minimum_size = Vector2(390, 650)
	center.add_child(phone)

	var shell := VBoxContainer.new()
	shell.add_theme_constant_override("separation", 12)
	phone.add_child(shell)

	var heading := Label.new()
	heading.text = "GTK-VI  •  FRIEND PHONE"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 22)
	shell.add_child(heading)

	var subtitle := Label.new()
	subtitle.text = "School stories, safe play, good friends"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shell.add_child(subtitle)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 5)
	shell.add_child(tabs)
	for tab_name in ["Home", "Friends", "Host", "Story", "Texts"]:
		var button := Button.new()
		button.text = tab_name
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(show_tab.bind(tab_name))
		tabs.add_child(button)

	var divider := HSeparator.new()
	shell.add_child(divider)

	page = VBoxContainer.new()
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 10)
	shell.add_child(page)

func _clear_page() -> void:
	for child in page.get_children():
		child.queue_free()

func _add_label(text: String, prominent := false) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if prominent:
		label.add_theme_font_size_override("font_size", 20)
	page.add_child(label)
	return label

func _add_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 42
	button.pressed.connect(action)
	page.add_child(button)
	return button

func show_tab(tab_name: String) -> void:
	_clear_page()
	match tab_name:
		"Home": _show_home()
		"Friends": _show_friends()
		"Host": _show_host()
		"Story": _show_story()
		"Texts": _show_texts()

func _show_home() -> void:
	_add_label("Your in-game phone", true)
	_add_label("Pick an app below. This is an offline prototype: it does not contact real friends yet.")
	_add_label("Safety tip: use a nickname. Never share your real name, address, school, phone number, password, or live location in a game.")
	_add_button("Friends list", func(): show_tab("Friends"))
	_add_button("Host a story room", func(): show_tab("Host"))
	_add_button("Play story mode", func(): show_tab("Story"))
	_add_button("Open text app", func(): show_tab("Texts"))

func _show_friends() -> void:
	_add_label("Friends", true)
	_add_label("For this demo, friends are nicknames stored only until you close the game. Add people you know in real life, with a grown-up's permission.")
	for friend in friend_names:
		_add_label("• " + friend)
	var name_input := LineEdit.new()
	name_input.placeholder_text = "Friend nickname (no personal details)"
	page.add_child(name_input)
	_add_button("Add nickname", func():
		var nickname := name_input.text.strip_edges()
		if nickname.is_empty():
			_add_label("Type a nickname first.")
		elif nickname.length() > 20:
			_add_label("Please use a nickname of 20 characters or fewer.")
		elif friend_names.has(nickname):
			_add_label("That nickname is already in your list.")
		else:
			friend_names.append(nickname)
			_show_friends()
	)

func _show_host() -> void:
	_add_label("Host a story room", true)
	_add_label("Like a classroom game lobby: make a room code and invite friends to join. Room codes are only a preview here; there is no online multiplayer server yet.")
	if room_code.is_empty():
		_add_button("Create room code", func():
			room_code = str(randi_range(100000, 999999))
			_show_host()
		)
	else:
		_add_label("Your demo room code: " + room_code, true)
		_add_label("Share a real invite only with people you know, and ask a parent or guardian before using online chat.")
		_add_button("Start story mode", func(): show_tab("Story"))
		_add_button("Make a new code", func():
			room_code = ""
			_show_host()
		)

func _show_story() -> void:
	_add_label("Story mode: The Helpful Club", true)
	if story_step >= story_questions.size():
		_add_label("Story complete! You got %d out of %d team points." % [story_score, story_questions.size()])
		_add_label("The club finished its kind-and-helpful mission together.")
		_add_button("Play again", func():
			story_step = 0
			story_score = 0
			_show_story()
		)
		return
	var question: Dictionary = story_questions[story_step]
	_add_label("Scene %d of %d" % [story_step + 1, story_questions.size()])
	_add_label(str(question["prompt"]))
	for i in range(question["choices"].size()):
		var choice_index := i
		_add_button(str(question["choices"][i]), func(): _answer_story(choice_index))
	_add_label("Team points: %d" % story_score)

func _answer_story(choice_index: int) -> void:
	var question: Dictionary = story_questions[story_step]
	if choice_index == int(question["answer"]):
		story_score += 1
	story_step += 1
	_show_story()

func _show_texts() -> void:
	_add_label("Texts (offline demo)", true)
	_add_label("These pretend messages stay on this device and disappear when you close the game. They are not delivered to anyone.")
	for line in chat_lines:
		_add_label(line)
	var message_input := LineEdit.new()
	message_input.placeholder_text = "Write a kind demo message"
	page.add_child(message_input)
	_add_button("Add to local demo chat", func():
		var message := message_input.text.strip_edges()
		if message.is_empty():
			_add_label("Write a message first.")
		elif message.length() > 120:
			_add_label("Keep demo messages under 120 characters.")
		else:
			chat_lines.append("You: " + message)
			_show_texts()
	)
