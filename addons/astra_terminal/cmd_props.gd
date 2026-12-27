@tool
class_name AstraTermProps
extends RefCounted

static func set_inspector(sc: String, node_name: String, set_str: String, say: Callable) -> void:
	var p := AstraTermParser.path(sc)
	if not FileAccess.file_exists(p):
		return say.call("[color=#FF5555]Сцена не найдена.[/color]")
	var root: Node = load(p).instantiate()
	var target: Node = root if (node_name == "" or root.name == node_name) else root.find_child(node_name, true, false)
	var kv := set_str.split("->")[-1].split(":", true, 1)
	if not target or kv.size() < 2:
		root.free()
		return say.call("[color=#FF5555]Неверная нода или параметр.[/color]")

	var prop := kv[0].strip_edges().to_lower().replace(" ", "_")
	prop = {"custom_minimum": "custom_minimum_size", "custom_minimu": "custom_minimum_size"}.get(prop, prop)
	if not (prop in target):
		root.free()
		return say.call("[color=#FF5555]Нет свойства:[/color] " + prop)

	var val = _parse_val(kv[1], typeof(target.get(prop)))
	if target.get(prop) != val:
		target.set(prop, val)
		AstraTermNodes.save_scene(p, root)
		say.call("[color=#00E5B0]Обновлено:[/color] " + node_name + " -> " + prop + " = " + str(val))
	else:
		root.free()

static func _parse_val(val_str: String, t: int):
	var c := val_str.replace("px", "").strip_edges()
	if c.to_lower() in ["true", "вкл"]:
		return true
	if c.to_lower() in ["false", "выкл"]:
		return false
	if t == TYPE_VECTOR2:
		var n := c.split(",", false)
		return Vector2(n[0].to_float(), n[1].to_float() if n.size() > 1 else n[0].to_float())
	if t == TYPE_COLOR:
		return Color(c)
	if t == TYPE_INT:
		return c.to_int()
	if t == TYPE_FLOAT:
		return c.to_float()
	if t == TYPE_OBJECT and c.ends_with(".gd"):
		return load(AstraTermParser.path(c))
	return c.trim_prefix("\"").trim_suffix("\"")
