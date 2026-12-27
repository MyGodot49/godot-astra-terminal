@tool
class_name AstraTermFS
extends RefCounted

static func scan_fs(dir_path: String, tab: int, say: Callable) -> void:
    var d := DirAccess.open(dir_path)
    if not d:
        return
    for dir_name in d.get_directories():
        if not dir_name.begins_with("."):
            say.call("  ".repeat(tab) + "📁 " + dir_name + "/")
            scan_fs(dir_path.path_join(dir_name), tab + 1, say)
    for file_name in d.get_files():
        if not file_name.begins_with("."):
            say.call("  ".repeat(tab) + "📄 " + file_name)

static func make_file(n: String, ext: String, say: Callable) -> void:
    ext = "." + ext.trim_prefix(".") if ext != "" else ""
    var p := AstraTermParser.path(n + ext)
    DirAccess.make_dir_recursive_absolute(p.get_base_dir())
    var f := FileAccess.open(p, FileAccess.WRITE)
    if f:
        if ext == ".gd":
            f.store_string("extends Node\n")
        f.close()
        EditorInterface.get_resource_filesystem().scan()
        say.call("[color=#00E5B0]Создан:[/color] " + p)

static func write_file(cmd: String, say: Callable) -> void:
    var file_arg := AstraTermParser.arg(cmd, "file")
    if file_arg.is_empty():
        return say.call("[color=#FF5555]Укажи файл: write file=\"путь\"[/color]")
    var start_idx := cmd.find("@\"")
    var end_idx := cmd.rfind("\"@")
    if start_idx == -1 or end_idx <= start_idx:
        return say.call("[color=#FF5555]Не найден блок @\" ... \"@[/color]")

    var content := cmd.substr(start_idx + 2, end_idx - (start_idx + 2))
    if content.begins_with("\n"):
        content = content.substr(1)
    if content.ends_with("\n"):
        content = content.left(content.length() - 1)

    var p := AstraTermParser.path(file_arg)
    DirAccess.make_dir_recursive_absolute(p.get_base_dir())
    var f := FileAccess.open(p, FileAccess.WRITE)
    if not f:
        return say.call("[color=#FF5555]Не удалось открыть файл:[/color] " + p)
    f.store_string(content + "\n")
    f.close()
    EditorInterface.get_resource_filesystem().scan()
    say.call("[color=#00E5B0]Записано в файл:[/color] " + p + " (" + str(content.split("\n").size()) + " строк)")

static func cat_file(cmd: String, say: Callable) -> void:
    var file_arg := AstraTermParser.arg(cmd, "file")
    if file_arg.is_empty():
        return say.call("[color=#FF5555]Укажи файл: cat file=\"путь\", all[/color]")
    var p := AstraTermParser.path(file_arg)
    if not FileAccess.file_exists(p):
        return say.call("[color=#FF5555]Файл не найден:[/color] " + p)

    var f := FileAccess.open(p, FileAccess.READ)
    var lines := f.get_as_text().split("\n")
    f.close()
    if lines.size() > 0 and lines[lines.size() - 1] == "":
        lines.remove_at(lines.size() - 1)

    var limit := lines.size()
    var parts := cmd.split(",", false)
    if parts.size() > 1:
        var mode := parts[1].strip_edges().to_lower()
        if mode != "all" and mode.is_valid_int():
            limit = mini(mode.to_int(), lines.size())

    say.call("[color=#00E5B0]--- " + p + " (показано " + str(limit) + " из " + str(lines.size()) + " строк) ---[/color]")
    for i in range(limit):
        say.call("[color=#7F8C8D]" + str(i + 1) + " |[/color] " + lines[i].replace("[", "[lb]"))

static func rename_item(cmd: String, say: Callable) -> void:
    var nd := AstraTermParser.arg(cmd, "node")
    var nd1 := AstraTermParser.arg(cmd, "node1")
    var sc := AstraTermParser.arg(cmd, "scene")
    if nd != "" and nd1 != "" and sc != "":
        var p := AstraTermParser.path(sc)
        var root: Node = load(p).instantiate()
        var target := root.find_child(nd, true, false)
        if target:
            target.name = nd1
            AstraTermNodes.save_scene(p, root)
            return say.call("[color=#00E5B0]Нода переименована:[/color] " + nd + " -> " + nd1)
        root.free()

    for key in ["scene", "file", "folder", "script"]:
        var old_v := AstraTermParser.arg(cmd, key)
        var new_v := AstraTermParser.arg(cmd, key + "1")
        if old_v != "" and new_v != "":
            var p_old := AstraTermParser.path(old_v)
            var p_new := AstraTermParser.path(new_v)
            DirAccess.make_dir_recursive_absolute(p_new.get_base_dir())
            if DirAccess.rename_absolute(p_old, p_new) == OK:
                if FileAccess.file_exists(p_old + ".import"):
                    DirAccess.rename_absolute(p_old + ".import", p_new + ".import")
                EditorInterface.get_resource_filesystem().scan()
                return say.call("[color=#00E5B0]Переименовано:[/color] " + old_v + " -> " + new_v)
    say.call("[color=#FF5555]Не удалось переименовать.[/color]")

static func del_item(cmd: String, say: Callable) -> void:
    var nd := AstraTermParser.arg(cmd, "node")
    var sc := AstraTermParser.arg(cmd, "scene")
    if nd != "" and sc != "":
        var p := AstraTermParser.path(sc)
        var root: Node = load(p).instantiate()
        var target := root.find_child(nd, true, false)
        if target:
            target.get_parent().remove_child(target)
            target.free()
            AstraTermNodes.save_scene(p, root)
            return say.call("[color=#FF5555]Нода удалена:[/color] " + nd)
        root.free()

    for key in ["scene", "file", "folder", "script"]:
        var val := AstraTermParser.arg(cmd, key)
        if val != "":
            OS.move_to_trash(ProjectSettings.globalize_path(AstraTermParser.path(val)))
            EditorInterface.get_resource_filesystem().scan()
            return say.call("[color=#FF5555]Удалено:[/color] " + val)

static func save_all_project(say: Callable) -> void:
    EditorInterface.save_all_scenes()
    EditorInterface.get_resource_filesystem().scan()
    say.call("[color=#00E5B0]Проект и все открытые сцены сохранены.[/color]")

static func copy_project(cmd: String, say: Callable) -> void:
    var dest := AstraTermParser.arg(cmd, "path").strip_edges()
    if dest.is_empty():
        return say.call("[color=#FF5555]Укажи путь: copy project path=\"C:/Backups/project\"[/color]")
    var src := ProjectSettings.globalize_path("res://")
    if dest.begins_with("res://"):
        dest = ProjectSettings.globalize_path(dest)
    if dest.replace("\\", "/").begins_with(src.replace("\\", "/")):
        return say.call("[color=#FF5555]Нельзя копировать проект внутрь самого себя![/color]")
    var count := _copy_dir_rec(src, dest)
    say.call("[color=#00E5B0]Копия проекта создана:[/color] " + dest + " (файлов: " + str(count) + ")")

static func _copy_dir_rec(src_dir: String, dst_dir: String) -> int:
    DirAccess.make_dir_recursive_absolute(dst_dir)
    var d := DirAccess.open(src_dir)
    if not d:
        return 0
    var total := 0
    for sub in d.get_directories():
        if sub == ".godot" or sub == ".git":
            continue
        total += _copy_dir_rec(src_dir.path_join(sub), dst_dir.path_join(sub))
    for f in d.get_files():
        if DirAccess.copy_absolute(src_dir.path_join(f), dst_dir.path_join(f)) == OK:
            total += 1
    return total