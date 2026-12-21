extends CharacterBody3D
var speed := 0.0
var occupied := false
var drive_input := Vector2.ZERO

func _ready() -> void:
    add_to_group("cars")
    var body := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(2.2, 1.0, 4.2)
    body.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.18, 0.32, 0.62)
    body.material_override = mat
    body.position.y = 0.65
    add_child(body)
    var col := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(2.2, 1.4, 4.2)
    col.shape = shape
    col.position.y = 0.7
    add_child(col)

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
