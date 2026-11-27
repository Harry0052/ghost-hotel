extends Node
## Boot: load content and the save file, configure the UI kit, start the flow.

const HOW_TO_PLAY := "Friendly ghosts check in at the lobby desk, each with one unfinished story.\n\nTap a guest to read who they are and what they need. Every room shows its features as little signs with an icon and a word: Quiet, Books, Music, Warm, and so on. Drag the guest onto the room that has everything they need and nothing they can't stand. A room that doesn't suit them is explained, and nothing is lost: the guest just waits for you to try again.\n\nTap a guest in their room to help with their memory: put four old photos in the right order, or find the one object their story asks for and place it. When you get it right, the guest glows, moves on, and leaves a keepsake for your journal.\n\nOnce every guest on a floor has moved on, spend the gratitude they left to restore the next floor - and with what's left, furniture for the lobby and new paint for the elevator.\n\nTap anywhere to skip any animation. With Reduce motion on, they are skipped for you."


func _ready() -> void:
	GameData.load_all()
	Save.setup(Progress.DEFAULTS, Progress.SAVE_VERSION, Callable(), Progress.sanitize)
	var body: FontFile = load("res://assets/fonts/Nunito-Variable.ttf")
	var display: FontFile = load("res://assets/fonts/Fredoka-Variable.ttf")
	UI.configure(Pal.ui(), UI.weight(body, 600), UI.weight(body, 800), UI.weight(display, 600), 18.0)
	UI.text_scale = 1.15 if bool(Save.setting("large_text", false)) else 1.0
	App.start(self, {
		"screens": {
			"home": load("res://scenes/home.tscn"),
			"hotel": load("res://scenes/hotel.tscn"),
			"puzzle": load("res://scenes/puzzle.tscn"),
			"journal": load("res://scenes/journal.tscn"),
			"renovate": load("res://scenes/renovate.tscn"),
		},
		"first": "home",
		"bg": Pal.PLUM,
		"pause_modal": _pause_modal,
		"how_to_play": _how_to_play,
		"version": "Ghost Hotel %s" % str(ProjectSettings.get_setting("application/config/version", "1.0.0")),
		"credits": "Ghost Hotel\nGame design, stories, code, art and sound are original to this project.\n\nFonts: Nunito and Fredoka, used under the SIL Open Font License 1.1.",
	})


func _how_to_play() -> void:
	App.push_modal(Panels.text_modal("How to play", HOW_TO_PLAY))


func _pause_modal() -> KitModal:
	var m := KitModal.new("Paused", true, 340.0)
	var l := UI.label("The hotel holds its breath. Every guest stays exactly where they are.", 15, Pal.INK_SOFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m.add(l)
	m.add_button("Resume", "primary", "resume", Callable(), "play")
	m.add_action("Settings", "secondary", func() -> void: Panels.open_settings(), "gear")
	m.add_action("Save & go home", "ghost", func() -> void:
		if App.current != null and App.current.has_method("leave_to_home"):
			App.current.call("leave_to_home")
		else:
			App.go("home", {}), "home", "PauseHome")
	return m
