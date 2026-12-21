extends CharacterBody3D

var speed := 1.35
var target := Vector3.ZERO
var home := Vector3.ZERO
var pause_timer := 0.0
var rng := RandomNumberGenerator.new()
var walk_phase := 0.0
var left_leg: Node3D
var right_leg: Node3D
var left_arm: Node3D
var right_arm: Node3D
var left_knee: Node3D
var right_knee: Node3D

func _ready() -> void:
    rng.randomize()
    home = global_position
    _build_human()
    _choose_target()

func _material(color: Color) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = 0.85
    return m

func _part(parent: Node3D, mesh: Mesh, pos: Vector3, material: Material, scale: Vector3 = Vector3.ONE) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    node.mesh = mesh
    node.position = pos
    node.scale = scale
    node.material_override = material
    parent.add_child(node)
    return node

func _capsule(parent: Node3D, pos: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
    var mesh := CapsuleMesh.new()
    mesh.radius = radius
    mesh.height = height
    return _part(parent, mesh, pos, material)

func _sphere(parent: Node3D, pos: Vector3, radius: float, material: Material, scale: Vector3 = Vector3.ONE) -> MeshInstance3D:
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    mesh.radial_segments = 12
    mesh.rings = 8
    return _part(parent, mesh, pos, material, scale)

func _build_human() -> void:
    var skin_colors := [Color(0.91,0.72,0.56), Color(0.72,0.50,0.36), Color(0.54,0.36,0.27), Color(0.84,0.64,0.48)]
    var shirt_colors := [Color(0.12,0.22,0.34), Color(0.42,0.16,0.13), Color(0.17,0.34,0.25), Color(0.66,0.62,0.52), Color(0.23,0.24,0.27), Color(0.18,0.38,0.48), Color(0.52,0.32,0.18)]
    var pants_colors := [Color(0.10,0.13,0.19), Color(0.22,0.25,0.29), Color(0.31,0.27,0.22), Color(0.12,0.20,0.17)]
    var skin := _material(skin_colors[rng.randi_range(0, skin_colors.size()-1)])
    var shirt := _material(shirt_colors[rng.randi_range(0, shirt_colors.size()-1)])
    var pants := _material(pants_colors[rng.randi_range(0, pants_colors.size()-1)])
    var shoes := _material(Color(0.055,0.06,0.07))
    var hair := _material([Color(0.10,0.075,0.055), Color(0.24,0.15,0.09), Color(0.42,0.31,0.20), Color(0.72,0.68,0.58)][rng.randi_range(0,3)])
    var eyes := _material(Color(0.035,0.028,0.025))
    var white := _material(Color(0.92,0.88,0.80))

    var pelvis := BoxMesh.new()
    pelvis.size = Vector3(0.38,0.22,0.23)
    _part(self, pelvis, Vector3(0,0.76,0), pants)
    _capsule(self, Vector3(0,1.08,0), 0.235,0.72,shirt)
    _capsule(self, Vector3(0,1.48,0), 0.075,0.18,skin)

    _sphere(self, Vector3(0,1.73,0), 0.175,skin,Vector3(0.92,1.08,0.92))
    _sphere(self, Vector3(0,1.84,0.015), 0.16,hair,Vector3(1,0.42,1))
    _sphere(self, Vector3(-0.174,1.72,0), 0.045,skin,Vector3(0.55,1,0.8))
    _sphere(self, Vector3(0.174,1.72,0), 0.045,skin,Vector3(0.55,1,0.8))
    _sphere(self, Vector3(-0.063,1.755,-0.151), 0.018,white)
    _sphere(self, Vector3(0.063,1.755,-0.151), 0.018,white)
    _sphere(self, Vector3(-0.063,1.755,-0.166), 0.009,eyes)
    _sphere(self, Vector3(0.063,1.755,-0.166), 0.009,eyes)
    _sphere(self, Vector3(0,1.70,-0.17), 0.022,skin,Vector3(0.8,0.8,0.8))

    left_arm = Node3D.new()
    left_arm.position = Vector3(-0.285,1.37,0)
    add_child(left_arm)
    right_arm = Node3D.new()
    right_arm.position = Vector3(0.285,1.37,0)
    add_child(right_arm)
    for arm in [left_arm,right_arm]:
        _capsule(arm,Vector3(0,-0.17,0),0.082,0.40,shirt)
        var elbow := Node3D.new()
        elbow.position = Vector3(0,-0.34,0)
        arm.add_child(elbow)
        _capsule(elbow,Vector3(0,-0.15,0),0.064,0.34,skin)
        _sphere(elbow,Vector3(0,-0.34,0),0.066,skin)

    left_leg = Node3D.new()
    left_leg.position = Vector3(-0.115,0.69,0)
    add_child(left_leg)
    right_leg = Node3D.new()
    right_leg.position = Vector3(0.115,0.69,0)
    add_child(right_leg)
    left_knee = _make_leg(left_leg,pants,shoes)
    right_knee = _make_leg(right_leg,pants,shoes)

    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.24
    shape.height = 1.82
    collision.shape = shape
    collision.position.y = 0.91
    add_child(collision)

func _make_leg(leg: Node3D, pants: Material, shoes: Material) -> Node3D:
    _capsule(leg,Vector3(0,-0.20,0),0.105,0.45,pants)
    var knee := Node3D.new()
    knee.position = Vector3(0,-0.39,0)
    leg.add_child(knee)
    _capsule(knee,Vector3(0,-0.17,0),0.078,0.39,pants)
    var foot := BoxMesh.new()
    foot.size = Vector3(0.17,0.11,0.29)
    _part(knee,foot,Vector3(0,-0.36,-0.075),shoes)
    return knee

func _choose_target() -> void:
    target = home + Vector3(rng.randf_range(-24.0,24.0),0.0,rng.randf_range(-24.0,24.0))

func _physics_process(delta: float) -> void:
    if pause_timer > 0.0:
        pause_timer -= delta
        velocity.x = move_toward(velocity.x,0.0,speed*delta*2.0)
        velocity.z = move_toward(velocity.z,0.0,speed*delta*2.0)
    else:
        var direction := target - global_position
        direction.y = 0.0
        if direction.length() < 1.2:
            pause_timer = rng.randf_range(1.0,3.5)
            _choose_target()
        else:
            direction = direction.normalized()
            velocity.x = direction.x * speed
            velocity.z = direction.z * speed
            look_at(global_position + direction,Vector3.UP)
    velocity.y -= 18.0 * delta
    move_and_slide()
    _animate_walk(delta)

func _animate_walk(delta: float) -> void:
    var moving := Vector2(velocity.x,velocity.z).length()
    var blend := clampf(moving/speed,0.0,1.0)
    walk_phase += delta * (7.0 if blend > 0.1 else 2.0)
    var swing := sin(walk_phase) * 0.52 * blend
    left_leg.rotation.x = swing
    right_leg.rotation.x = -swing
    left_arm.rotation.x = -swing * 0.75
    right_arm.rotation.x = swing * 0.75
    left_knee.rotation.x = maxf(0.0,-swing) * 0.8
    right_knee.rotation.x = maxf(0.0,swing) * 0.8
