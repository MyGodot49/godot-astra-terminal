@tool
class_name AstraTermAppend
extends RefCounted

static func append_file(cmd: String, say: Callable) -> void:
	var file_arg := AstraTermParser.arg(cmd, "file")
	var start_idx := cmd.find("@\"")
	var end_idx := cmd.rfind("\"@")
	if file_arg.is_empty() or start_idx == -1 or end_idx <= start_idx:
		return say.call("[color=#FF5555]Формат: append file=\"путь\" @\" код \"@[/color]")
	var content := cmd.substr(start_idx + 2, end_idx - (start_idx + 2))
	if content.begins_with("\n"):
		content = content.substr(1)
	if content.ends_with("\n"):
		content = content.left(content.length() - 1)
	var p := AstraTermParser.path(file_arg)
	var old_text := ""
	if FileAccess.file_exists(p):
		var rf := FileAccess.open(p, FileAccess.READ)
		old_text = rf.get_as_text()
		rf.close()
	var wf := FileAccess.open(p, FileAccess.WRITE)
	wf.store_string(old_text + content + "\n")
	wf.close()
	EditorInterface.get_resource_filesystem().scan()
	say.call("[color=#00E5B0]Дописано в файл:[/color] " + p)
