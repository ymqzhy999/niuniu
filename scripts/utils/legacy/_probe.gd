extends SceneTree
func _init():
    var w = Window.new()
    print("start_drag=", w.has_method("start_drag"))
    quit()
