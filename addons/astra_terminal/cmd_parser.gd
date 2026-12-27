@tool
class_name AstraTermParser
extends RefCounted


static func split_pipes(raw: String) -> PackedStringArray:
	var result := PackedStringArray()
	var current := ""
	var in_quotes := false
	var quote_char := ""
	for i in range(raw.length()):
		var ch := raw[i]
		if (ch == "\"" or ch == "'") and (i == 0 or raw[i - 1] != "\\"):
			if not in_quotes:
				in_quotes = true
				quote_char = ch
			elif ch == quote_char:
				in_quotes = false
		if ch == "|" and not in_quotes:
			var trimmed := current.strip_edges().trim_suffix(";")
			if not trimmed.is_empty():
				result.append(trimmed)
			current = ""
		else:
			current += ch
	var last := current.strip_edges().trim_suffix(";")
	if not last.is_empty():
		result.append(last)
	return result


static func arg(txt: String, key: String) -> String:
	var m := RegEx.create_from_string("(?:^|\\s|,)-?" + key + "\\s*=\\s*(?:\"([^\"]*)\"|'([^']*)'|([^\\s,;]+))").search(txt)
	if m:
		for i in range(1, 4):
			if not m.get_string(i).is_empty():
				return m.get_string(i)
	return ""


static func path(p: String) -> String:
	return p if p.begins_with("res://") else "res://" + p.trim_prefix("/")


static func resolve_align(keyword: String, parent_sz: Vector2, node_sz: Vector2) -> Vector2:
	var k := keyword.to_lower().replace("_", " ").strip_edges()
	var x := 0.0
	var y := 0.0
	if "right" in k:
		x = parent_sz.x - node_sz.x
	elif "left" in k:
		x = 0.0
	elif "center" in k or "middle" in k:
		x = (parent_sz.x - node_sz.x) * 0.5

	if "bottom" in k:
		y = parent_sz.y - node_sz.y
	elif "top" in k:
		y = 0.0
	elif "center" in k or "middle" in k:
		y = (parent_sz.y - node_sz.y) * 0.5
	return Vector2(x, y)
