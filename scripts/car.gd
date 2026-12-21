extends CharacterBody3D
var speed := 0.0
var occupied := false
var drive_input := Vector2.ZERO

func _ready() -> void:
    add_to_group("cars")
    var visual := _load_vehicle_model("sedan")
    if visual != null:
        visual.position.y = 0.0
        add_child(visual)
    else:
        push_error("CC0 sedan model missing; refusing primitive car placeholder.")
    var col := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(2.0, 1.5, 4.4)
    col.shape = shape
    col.position.y = 0.75
    add_child(col)

func _load_vehicle_model(model_name: String) -> Node3D:
    var path := "res://assets/vehicles/" + model_name + ".glb"
    if not ResourceLoader.exists(path):
        return null
    var packed := load(path) as PackedScene
    if packed == null:
        return null
    return packed.instantiate() as Node3D

func _physics_process(delta: float) -> void:
    if occupied:
        var throttle := -drive_input.y
        var steer := drive_input.x
        throttle += float(Input.is_key_pressed(KEY_W)) - float(Input.is_key_pressed(KEY_S))
        steer += float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A))
        speed = move_toward(speed, clamp(throttle, -1.0, 1.0) * 22.0, 18.0 * delta)
        rotate_y(-clamp(steer, -1.0, 1.0) * delta * clamp(abs(speed) / 8.0, 0.0, 1.0))
        velocity = -global_transform.basis.z * speed
    else:
        speed = 3.5
        velocity = -global_transform.basis.z * speed
    move_and_slide()
