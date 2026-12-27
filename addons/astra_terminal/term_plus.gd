@tool
class_name AstraTermPlus
extends PanelContainer

var code_edit: CodeEdit
var log_box: RichTextLabel
var ctx_menu: PopupMenu
var file_dialog: FileDialog
var run_callback: Callable

func _init(on_run: Callable) -> void:
	run_callback = on_run
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	var st := StyleBoxFlat.new()
	st.bg_color = Color("#101E26")
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 10
	st.content_margin_bottom = 10
	add_theme_stylebox_override("panel", st)

	var main_vbox := VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 8)
	add_child(main_vbox)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 8)
	main_vbox.add_child(top_bar)

	var title := Label.new()
	title.text = "ASTRA TERMINAL++"
	title.add_theme_color_override("font_color", Color("#00E5B0"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(title)

	var btn_save := Button.new()
	btn_save.text = "💾 Сохранить скрипт"
	btn_save.pressed.connect(_save_astra_script)
	top_bar.add_child(btn_save)

	var btn_load := Button.new()
	btn_load.text = "📂 Загрузить .astra"
	btn_load.pressed.connect(_open_load_dialog)
	top_bar.add_child(btn_load)

	var btn_clear := Button.new()
	btn_clear.text = "Очистить вывод"
	btn_clear.pressed.connect(func(): log_box.clear())
	top_bar.add_child(btn_clear)

	var btn_run := Button.new()
	btn_run.text = "▶ Run (Alt + Enter)"
	var btn_st := StyleBoxFlat.new()
	btn_st.bg_color = Color("#00E5B0")
	btn_st.set_corner_radius_all(4)
	btn_st.content_margin_left = 14
	btn_st.content_margin_right = 14
	btn_run.add_theme_stylebox_override("normal", btn_st)
	btn_run.add_theme_color_override("font_color", Color("#101E26"))
	btn_run.pressed.connect(_execute_script)
	top_bar.add_child(btn_run)

	var split := HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vbox.add_child(split)

	code_edit = CodeEdit.new()
	code_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_edit.gutters_draw_line_numbers = true
	code_edit.placeholder_text = "write file=\"scripts/test.gd\"\n@\"\nextends Node\n\"@"
	var ed_st := StyleBoxFlat.new()
	ed_st.bg_color = Color("#0A1318")
	ed_st.border_color = Color("#00E5B0")
	ed_st.set_border_width_all(1)
	ed_st.content_margin_left = 8
	ed_st.content_margin_top = 8
	code_edit.add_theme_stylebox_override("normal", ed_st)
	code_edit.gui_input.connect(_on_code_input)
	split.add_child(code_edit)

	log_box = RichTextLabel.new()
	log_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_box.bbcode_enabled = true
	log_box.scroll_following = true
	log_box.selection_enabled = true
	log_box.gui_input.connect(_on_log_gui_input)
	split.add_child(log_box)

	ctx_menu = PopupMenu.new()
	ctx_menu.add_item("Скопировать выделенное", 0)
	ctx_menu.add_item("Скопировать всё", 1)
	ctx_menu.add_item("Выделить всё", 2)
	ctx_menu.add_separator()
	ctx_menu.add_item("Очистить", 3)
	ctx_menu.id_pressed.connect(_on_ctx_pressed)
	add_child(ctx_menu)

	file_dialog = FileDialog.new()
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	file_dialog.access = FileDialog.ACCESS_RESOURCES
	file_dialog.filters = PackedStringArray(["*.astra ; Astra Scripts"])
	file_dialog.file_selected.connect(_on_astra_file_selected)
	add_child(file_dialog)

	say("[color=#00E5B0]Terminal++ готов.[/color] Поддерживает блоки [b]@\" ... \"@[/b], сохранение в [b]command/[/b] и [b]cat[/b].")

func say(t: String) -> void:
	log_box.append_text(t + "\n")

func clear_log() -> void:
	log_box.clear()

func _save_astra_script() -> void:
	var dir_path := "res://command"
	DirAccess.make_dir_recursive_absolute(dir_path)
	var idx := 1
	while FileAccess.file_exists(dir_path.path_join("command" + str(idx) + ".astra")):
		idx += 1
	var save_path := dir_path.path_join("command" + str(idx) + ".astra")
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f:
		f.store_string(code_edit.text)
		f.close()
		EditorInterface.get_resource_filesystem().scan()
		say("[color=#00E5B0]Скрипт сохранён:[/color] " + save_path)

func _open_load_dialog() -> void:
	DirAccess.make_dir_recursive_absolute("res://command")
	file_dialog.current_dir = "res://command"
	file_dialog.popup_centered(Vector2i(650, 420))

func _on_astra_file_selected(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	if f:
		code_edit.text = f.get_as_text()
		f.close()
		say("[color=#FFD700]Загружен скрипт:[/color] " + path)

func _on_code_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and ev.alt_pressed and (ev.keycode == KEY_ENTER or ev.keycode == KEY_KP_ENTER):
		_execute_script()
		get_viewport().set_input_as_handled()

func _execute_script() -> void:
	var lines := code_edit.text.split("\n")
	var commands: Array[String] = []
	var current_block := ""
	var in_here_string := false

	for raw_line in lines:
		var trimmed := raw_line.strip_edges()
		if in_here_string:
			current_block += "\n" + raw_line
			if trimmed == "\"@":
				in_here_string = false
				commands.append(current_block)
				current_block = ""
		else:
			if trimmed.is_empty() or trimmed.begins_with("#"):
				continue
			if trimmed == "@\"":
				in_here_string = true
				current_block = "@\"" if commands.is_empty() else commands.pop_back() + "\n@\""
			else:
				commands.append(trimmed)

	if not current_block.is_empty():
		commands.append(current_block)

	if commands.is_empty():
		return
	say("[color=#00E5B0]=== Запуск сценария ===[/color]")
	for cmd in commands:
		var preview := cmd.split("\n")[0]
		say("[color=#7F8C8D]> " + preview + (" [блок кода]" if "\n" in cmd else "") + "[/color]")
		run_callback.call(cmd)

func _on_log_gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
		ctx_menu.set_item_disabled(0, log_box.get_selected_text().is_empty())
		ctx_menu.position = Vector2i(DisplayServer.mouse_get_position())
		ctx_menu.popup()

func _on_ctx_pressed(id: int) -> void:
	match id:
		0: DisplayServer.clipboard_set(log_box.get_selected_text())
		1: DisplayServer.clipboard_set(log_box.get_parsed_text())
		2: log_box.select_all()
		3: log_box.clear()
