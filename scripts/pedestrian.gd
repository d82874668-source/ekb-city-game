extends CharacterBody3D

var speed := 1.35
var target := Vector3.ZERO
var home := Vector3.ZERO
var pause_timer := 0.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
    rng.randomize()
    home = global_position
    _choose_target()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.28
    capsule.height = 1.45
    var body := MeshInstance3D.new()
    body.mesh = capsule
    body.position.y = 0.82
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(rng.randf_range(0.25, 0.8), rng.randf_range(0.25, 0.75), rng.randf_range(0.25, 0.75))
    body.material_override = material
    add_child(body)
    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.19
    head_mesh.height = 0.38
    head.mesh = head_mesh
    head.position.y = 1.68
    var skin := StandardMaterial3D.new()
    skin.albedo_color = Color(0.72, 0.55, 0.42)
    head.material_override = skin
    add_child(head)
    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.28
    shape.height = 1.7
    collision.shape = shape
    collision.position.y = 0.85
    add_child(collision)

func _choose_target() -> void:
    target = home + Vector3(rng.randf_range(-24.0, 24.0), 0.0, rng.randf_range(-24.0, 24.0))

func _physics_process(delta: float) -> void:
    if pause_timer > 0.0:
        pause_timer -= delta
        velocity.x = move_toward(velocity.x, 0.0, speed * delta * 2.0)
        velocity.z = move_toward(velocity.z, 0.0, speed * delta * 2.0)
    else:
        var direction := target - global_position
        direction.y = 0.0
        if direction.length() < 1.2:
            pause_timer = rng.randf_range(1.0, 3.5)
            _choose_target()
        else:
            direction = direction.normalized()
            velocity.x = direction.x * speed
            velocity.z = direction.z * speed
            look_at(global_position + direction, Vector3.UP)
    velocity.y -= 18.0 * delta
    move_and_slide()
