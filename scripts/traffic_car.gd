extends CharacterBody3D

var route: Array[Vector3] = []
var waypoint := 0
var cruise_speed := 8.0
var speed := 0.0

func set_route(points: Array[Vector3], start_index: int = 0, speed_value: float = 8.0) -> void:
    route = points
    waypoint = start_index % max(1, route.size())
    cruise_speed = speed_value

func _ready() -> void:
    var body := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(2.0, 1.0, 4.0)
    body.mesh = mesh
    body.position.y = 0.65
    var paint := StandardMaterial3D.new()
    paint.albedo_color = Color(0.18, 0.35, 0.68)
    body.material_override = paint
    add_child(body)
    var windows := MeshInstance3D.new()
    var glass := BoxMesh.new()
    glass.size = Vector3(1.72, 0.52, 1.8)
    windows.mesh = glass
    windows.position = Vector3(0, 1.22, -0.15)
    var glass_mat := StandardMaterial3D.new()
    glass_mat.albedo_color = Color(0.12, 0.19, 0.23)
    windows.material_override = glass_mat
    add_child(windows)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(2.0, 1.4, 4.0)
    collision.shape = shape
    collision.position.y = 0.7
    add_child(collision)

func _physics_process(delta: float) -> void:
    if route.size() < 2:
        return
    var destination := route[waypoint]
    var direction := destination - global_position
    direction.y = 0.0
    if direction.length() < 3.0:
        waypoint = (waypoint + 1) % route.size()
        destination = route[waypoint]
        direction = destination - global_position
        direction.y = 0.0
    if direction.length() > 0.1:
        var desired_yaw := atan2(-direction.x, -direction.z)
        rotation.y = lerp_angle(rotation.y, desired_yaw, minf(1.0, delta * 2.8))
        var should_stop := _red_light_ahead(direction.normalized())
        var target_speed := 0.0 if should_stop else cruise_speed
        speed = move_toward(speed, target_speed, delta * (7.0 if should_stop else 3.0))
        velocity = -global_transform.basis.z * speed
    else:
        velocity = Vector3.ZERO
    move_and_slide()

func _red_light_ahead(direction: Vector3) -> bool:
    for light in get_tree().get_nodes_in_group("traffic_lights"):
        if not is_instance_valid(light):
            continue
        var offset: Vector3 = light.global_position - global_position
        offset.y = 0.0
        var distance := offset.length()
        if distance > 8.0 or distance < 1.0:
            continue
        if direction.dot(offset.normalized()) > 0.45 and not light.is_green():
            return true
    return false
