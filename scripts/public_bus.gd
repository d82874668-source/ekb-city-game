extends CharacterBody3D

var route: Array[Vector3] = []
var waypoint := 0
var cruise_speed := 9.0
var speed := 0.0
var dwell_timer := 0.0
var stop_duration := 5.0
var stopped := false
var stop_radius := 3.5

func set_route(points: Array[Vector3], start_index: int = 0, speed_value: float = 9.0) -> void:
    route = points
    waypoint = start_index % max(1, route.size())
    cruise_speed = speed_value

func _ready() -> void:
    add_to_group("public_buses")
    _build_bus()

func _build_bus() -> void:
    var body := MeshInstance3D.new()
    var body_mesh := BoxMesh.new()
    body_mesh.size = Vector3(2.8, 2.5, 9.0)
    body.mesh = body_mesh
    body.position.y = 1.55
    var paint := StandardMaterial3D.new()
    paint.albedo_color = Color(0.82, 0.55, 0.12)
    body.material_override = paint
    add_child(body)
    var window_mat := StandardMaterial3D.new()
    window_mat.albedo_color = Color(0.10, 0.20, 0.25)
    for side in [-1.0, 1.0]:
        for z in [-2.8, -0.9, 1.0, 2.9]:
            var window := MeshInstance3D.new()
            var window_mesh := BoxMesh.new()
            window_mesh.size = Vector3(0.06, 0.82, 1.35)
            window.mesh = window_mesh
            window.position = Vector3(side * 1.42, 2.05, z)
            window.material_override = window_mat
            add_child(window)
    var front := MeshInstance3D.new()
    var front_mesh := BoxMesh.new()
    front_mesh.size = Vector3(2.3, 0.8, 0.06)
    front.mesh = front_mesh
    front.position = Vector3(0, 2.05, -4.53)
    front.material_override = window_mat
    add_child(front)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(2.8, 2.5, 9.0)
    collision.shape = shape
    collision.position.y = 1.55
    add_child(collision)
    var route_label := Label3D.new()
    route_label.text = "ЕКБ • 50 ₽"
    route_label.position = Vector3(0, 2.95, -4.58)
    route_label.font_size = 34
    route_label.pixel_size = 0.012
    add_child(route_label)

func is_at_stop() -> bool:
    return stopped

func _physics_process(delta: float) -> void:
    if route.size() < 2:
        return
    if stopped:
        dwell_timer -= delta
        speed = 0.0
        velocity = Vector3.ZERO
        if dwell_timer <= 0.0:
            stopped = false
            waypoint = (waypoint + 1) % route.size()
        return
    var destination := route[waypoint]
    var direction := destination - global_position
    direction.y = 0.0
    if direction.length() <= stop_radius:
        stopped = true
        dwell_timer = stop_duration
        speed = 0.0
        velocity = Vector3.ZERO
        return
    if direction.length() > 0.1:
        var desired_yaw := atan2(-direction.x, -direction.z)
        rotation.y = lerp_angle(rotation.y, desired_yaw, minf(1.0, delta * 2.0))
        speed = move_toward(speed, cruise_speed, delta * 2.5)
        velocity = -global_transform.basis.z * speed
    move_and_slide()
