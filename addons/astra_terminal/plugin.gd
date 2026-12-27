@tool
extends EditorPlugin

var panel: PanelContainer
var log_box: RichTextLabel
var ctx_menu: PopupMenu
var input: LineEdit
var history: Array[String] = []
var h_idx := -1

var main_term: AstraTermPlus

func _enter_tree() -> void:
	# 1. Нижний мини-терминал
	panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(0, 220)
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#101E26")
	st.border_color = Color("#00E5B0")
	st.border_width_top = 2
	panel.add_theme_stylebox_override("panel", st)

	var vbox := VBoxContainer.new()
	panel.add_child(vbox)

	log_box = RichTextLabel.new()
	log_box.bbcode_enabled = true
	log_box.scroll_following = true
	log_box.selection_enabled = true
	log_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_box.gui_input.connect(_on_log_gui_input)
	vbox.add_child(log_box)

	ctx_menu = PopupMenu.new()
	ctx_menu.add_item("Скопировать выделенное", 0)
	ctx_menu.add_item("Скопировать всё", 1)
	ctx_menu.add_item("Выделить всё", 2)
	ctx_menu.add_separator()
	ctx_menu.add_item("Очистить", 3)
	ctx_menu.id_pressed.connect(_on_ctx_menu_pressed)
	panel.add_child(ctx_menu)

	input = LineEdit.new()
	input.placeholder_text = "Введи команду (можно несколько через | )..."
	input.text_submitted.connect(_on_submit)
	input.gui_input.connect(_on_key)
	vbox.add_child(input)

	add_control_to_bottom_panel(panel, "Терминал")
	_say("[color=#00E5B0]Astra Terminal готов.[/color]")

	# 2. Полноэкранная вкладка Terminal++ в главном окне редактора
	main_term = AstraTermPlus.new(_run_from_plus)
	EditorInterface.get_editor_main_screen().add_child(main_term)
	_make_visible(false)

func _exit_tree() -> void:
	if panel:
		remove_control_from_bottom_panel(panel)
		panel.queue_free()
	if main_term:
		main_term.queue_free()

func _has_main_screen() -> bool:
	return true

func _make_visible(visible: bool) -> void:
	if main_term:
		main_term.visible = visible

func _get_plugin_name() -> String:
	return "Terminal++"

func _get_plugin_icon() -> Texture2D:
	return EditorInterface.get_editor_theme().get_icon("Terminal", "EditorIcons")

func _run_from_plus(line: String) -> void:
	if line.begins_with("write"):
		AstraTermHandlers.execute(line, main_term.say, main_term.clear_log)
		return
	for cmd in AstraTermParser.split_pipes(line):
		AstraTermHandlers.execute(cmd, main_term.say, main_term.clear_log)
		
func _on_log_gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
		ctx_menu.set_item_disabled(0, log_box.get_selected_text().is_empty())
		ctx_menu.position = Vector2i(DisplayServer.mouse_get_position())
		ctx_menu.popup()

func _on_ctx_menu_pressed(id: int) -> void:
	match id:
		0: DisplayServer.clipboard_set(log_box.get_selected_text())
		1: DisplayServer.clipboard_set(log_box.get_parsed_text())
		2: log_box.select_all()
		3: log_box.clear()

func _say(t: String) -> void:
	log_box.append_text(t + "\n")

func _on_key(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and history.size() > 0:
		if ev.keycode == KEY_UP:
			h_idx = clamp(h_idx - 1, 0, history.size() - 1)
			input.text = history[h_idx]
			input.caret_column = input.text.length()
		elif ev.keycode == KEY_DOWN:
			h_idx = clamp(h_idx + 1, 0, history.size())
			input.text = "" if h_idx == history.size() else history[h_idx]
			input.caret_column = input.text.length()

func _on_submit(raw: String) -> void:
	var full_line := raw.strip_edges()
	input.clear()
	if full_line.is_empty():
		return
	history.append(full_line)
	h_idx = history.size()
	_say("[color=#7F8C8D]> " + full_line + "[/color]")

	for cmd in AstraTermParser.split_pipes(full_line):
		AstraTermHandlers.execute(cmd, _say, log_box.clear)
