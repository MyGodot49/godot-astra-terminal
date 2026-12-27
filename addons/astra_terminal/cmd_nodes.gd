@tool
class_name AstraTermNodes
extends RefCounted

static func list_nodes(sc: String, say: Callable) -> void:
	var p := AstraTermParser.path(sc)
	if not FileAccess.file_exists(p):
		return say.call("[color=#FF5555]Сцена не найдена.[/color]")
	var root: Node = load(p).instantiate()
	_print_tree(root, 0, say)
	root.free()

static func _print_tree(n: Node, tab: int, say: Callable) -> void:
	say.call("  ".repeat(tab) + "└─ [b]" + n.name + "[/b] (" + n.get_class() + ")")
	for c in n.get_children():
		_print_tree(c, tab + 1, say)

static func add_nodes(sc: String, items: PackedStringArray, say: Callable) -> void:
	var p := AstraTermParser.path(sc)
	DirAccess.make_dir_recursive_absolute(p.get_base_dir())
	var root: Node = load(p).instantiate() if FileAccess.file_exists(p) else Control.new()
	if not FileAccess.file_exists(p):
		root.name = p.get_file().get_basename()
	var psz: Vector2 = (root as Control).size if (root is Control and (root as Control).size.x > 0) else Vector2(1280, 720)

	for raw in items:
		var t := raw.strip_edges().split(",", false)
		if t.is_empty():
			continue
		var spec := t[0].strip_edges().trim_prefix("\"").trim_suffix("\"").trim_suffix(".nd").split(":", true, 1)
		var cls := spec[0].strip_edges()
		var nd_name := spec[1].strip_edges() if spec.size() > 1 else cls
		if not (ClassDB.class_exists(cls) and ClassDB.can_instantiate(cls)):
			continue

		var old := root.find_child(nd_name, true, false)
		if old:
			old.get_parent().remove_child(old)
			old.free()

		var nd: Node = ClassDB.instantiate(cls)
		nd.name = nd_name
		var p1 := t[1].strip_edges().trim_prefix("\"").trim_suffix("\"") if t.size() > 1 else ""
		var sz := Vector2(t[2].to_float(), t[3].to_float()) if (not p1.is_empty() and not p1.is_valid_float() and t.size() > 3) else Vector2(t[3].to_float() if t.size() > 3 else 0.0, t[4].to_float() if t.size() > 4 else 0.0)
		var pos := Vector2.ZERO

		if p1.to_lower() == "full rect":
			sz = psz
		elif not p1.is_empty() and not p1.is_valid_float() and t.size() <= 4:
			pos = AstraTermParser.resolve_align(p1, psz, sz)
		else:
			var p2 := t[2].strip_edges().trim_prefix("\"").trim_suffix("\"") if t.size() > 2 else "0"
			pos.x = p1.to_float() if p1.is_valid_float() else AstraTermParser.resolve_align(p1, psz, sz).x
			pos.y = p2.to_float() if p2.is_valid_float() else AstraTermParser.resolve_align(p2, psz, sz).y

		if nd is Control or nd is Node2D:
			nd.position = pos
		if nd is Control and sz != Vector2.ZERO:
			nd.size = sz
		root.add_child(nd, true)
		nd.owner = root

	save_scene(p, root)
	say.call("[color=#00E5B0]Сцена обновлена:[/color] " + p)

static func attach_item(cmd: String, say: Callable) -> void:
	var p := AstraTermParser.path(AstraTermParser.arg(cmd, "scene"))
	if not FileAccess.file_exists(p):
		return say.call("[color=#FF5555]Сцена не найдена.[/color]")
	var root: Node = load(p).instantiate()

	var scr := AstraTermParser.arg(cmd, "script")
	if scr != "":
		var nd_name := AstraTermParser.arg(cmd, "node")
		var target: Node = root if (nd_name == "" or root.name == nd_name) else root.find_child(nd_name, true, false)
		if not target:
			root.free()
			return say.call("[color=#FF5555]Нода не найдена.[/color]")
		var sp := AstraTermParser.path(scr)
		if not FileAccess.file_exists(sp):
			DirAccess.make_dir_recursive_absolute(sp.get_base_dir())
			var f := FileAccess.open(sp, FileAccess.WRITE)
			f.store_string("extends " + target.get_class() + "\n")
			f.close()
			EditorInterface.get_resource_filesystem().scan()
		target.set_script(load(sp))
		save_scene(p, root)
		return say.call("[color=#00E5B0]Скрипт прикреплён:[/color] " + sp)

	var n1 := root.find_child(AstraTermParser.arg(cmd, "node1"), true, false)
	var n2_name := AstraTermParser.arg(cmd, "node2")
	var n2: Node = root if (n2_name == "" or root.name == n2_name) else root.find_child(n2_name, true, false)
	if not n1 or not n2 or n1 == n2 or n1.is_ancestor_of(n2):
		root.free()
		return say.call("[color=#FF5555]Неверные ноды для вложения.[/color]")

	n1.get_parent().remove_child(n1)
	n2.add_child(n1, true)
	_set_owner_rec(n1, root)
	save_scene(p, root)
	say.call("[color=#00E5B0]Вложено:[/color] " + n1.name + " -> " + n2.name)

static func _set_owner_rec(n: Node, owner_node: Node) -> void:
	n.owner = owner_node
	for c in n.get_children():
		_set_owner_rec(c, owner_node)

static func save_scene(p: String, root: Node) -> void:
	var pk := PackedScene.new()
	pk.pack(root)
	ResourceSaver.save(pk, p)
	root.free()
	EditorInterface.get_resource_filesystem().scan()
	if EditorInterface.get_open_scenes().has(p):
		EditorInterface.reload_scene_from_path(p)
