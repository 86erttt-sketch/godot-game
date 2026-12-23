extends SceneTree

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var scene := load("res://scenes/main.tscn") as PackedScene
    if scene == null:
        printerr("SMOKE FAIL: main scene not loadable")
        quit(1)
        return
    var instance := scene.instantiate()
    root.add_child(instance)
    await process_frame
    if not is_instance_valid(instance) or instance.get_node_or_null("Center/Status") == null:
        printerr("SMOKE FAIL: scene contract")
        quit(1)
        return
    instance.queue_free()
    await process_frame
    print("GUDK_SMOKE_PASS")
    quit(0)
