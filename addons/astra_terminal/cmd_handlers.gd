@tool
class_name AstraTermHandlers
extends RefCounted

static func execute(cmd: String, say: Callable, clear_log: Callable) -> void:
    var is_readonly := false
    if cmd == "help":
        is_readonly = true
        say.call("[b]sv[/b] | [b]copy project path=\"...\"[/b] | [b]list fs/node[/b] | [b]new nd/node/file/folder[/b] | [b]inspector[/b] | [b]attach script/node[/b] | [b]rename[/b] | [b]del[/b] | [b]write[/b] | [b]append[/b] | [b]cat[/b] | [b]clear[/b]")
    elif cmd == "clear":
        is_readonly = true
        clear_log.call()
    elif cmd == "sv":
        is_readonly = true
        AstraTermFS.save_all_project(say)
    elif cmd.begins_with("copy project"):
        is_readonly = true
        AstraTermFS.copy_project(cmd, say)
    elif cmd == "list fs":
        is_readonly = true
        AstraTermFS.scan_fs("res://", 0, say)
    elif cmd.begins_with("list node"):
        is_readonly = true
        AstraTermNodes.list_nodes(AstraTermParser.arg(cmd, "scene"), say)
    elif cmd.begins_with("new node"):
        AstraTermNodes.add_nodes(AstraTermParser.arg(cmd, "scene"), [AstraTermParser.arg(cmd, "type")], say)
    elif cmd.begins_with("new nd"):
        var m := RegEx.create_from_string("all\\s*=\\s*\\((.*)\\)").search(cmd)
        if m:
            AstraTermNodes.add_nodes(AstraTermParser.arg(cmd, "scene"), m.get_string(1).split(";", false), say)
    elif cmd.begins_with("new file"):
        AstraTermFS.make_file(AstraTermParser.arg(cmd, "name"), AstraTermParser.arg(cmd, "type"), say)
    elif cmd.begins_with("new folder"):
        DirAccess.make_dir_recursive_absolute(AstraTermParser.path(AstraTermParser.arg(cmd, "name")))
        EditorInterface.get_resource_filesystem().scan()
        say.call("[color=#FFD700]Папка создана.[/color]")
    elif cmd.begins_with("inspector"):
        AstraTermProps.set_inspector(AstraTermParser.arg(cmd, "scene"), AstraTermParser.arg(cmd, "node"), AstraTermParser.arg(cmd, "set"), say)
    elif cmd.begins_with("attach"):
        AstraTermNodes.attach_item(cmd, say)
    elif cmd.begins_with("rename"):
        AstraTermFS.rename_item(cmd, say)
    elif cmd.begins_with("del"):
        AstraTermFS.del_item(cmd, say)
    elif cmd.begins_with("write"):
        AstraTermFS.write_file(cmd, say)
    elif cmd.begins_with("append"):
        AstraTermAppend.append_file(cmd, say)
    elif cmd.begins_with("cat"):
        is_readonly = true
        AstraTermFS.cat_file(cmd, say)
    else:
        is_readonly = true
        say.call("[color=#FF5555]Неизвестная команда.[/color]")

    if not is_readonly:
        EditorInterface.save_all_scenes()