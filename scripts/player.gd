extends CharacterBody3D
const SPEED := 7.0
const SENS := 0.0025
var camera: Camera3D
var pitch := 0.0
var active_touch := -1
var vehicle: CharacterBody3D

func _ready() -> void:
    var c := CollisionShape3D.new()
    var s := CapsuleShape3D.new()
    s.radius = 0.38
    s.height = 1.8
    c.shape = s
    c.position.y = 0.9
    add_child(c)
    camera = Camera3D.new()
    camera.position.y = 1.55
    camera.current = true
    add_child(camera)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed and event.position.x > get_viewport().get_visible_rect().size.x*0.38:
            active_touch = event.index
        elif not event.pressed and event.index == active_touch:
            active_touch = -1
    elif event is InputEventScreenDrag and event.index == active_touch:
        rotate_y(-event.relative.x*SENS)
        pitch = clamp(pitch-event.relative.y*SENS,-1.2,1.2)
        camera.rotation.x = pitch
    elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
        rotate_y(-event.relative.x*SENS)
        pitch = clamp(pitch-event.relative.y*SENS,-1.2,1.2)
        camera.rotation.x = pitch

func _physics_process(delta: float) -> void:
    if vehicle != null:
        global_position = vehicle.global_position + Vector3.UP*1.8
        return
    var input := Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
    if input.length() > 0.1:
        var dir := (transform.basis*Vector3(input.x,0,input.y)).normalized()
        velocity.x = dir.x*SPEED
        velocity.z = dir.z*SPEED
    else:
        velocity.x = move_toward(velocity.x,0,SPEED)
        velocity.z = move_toward(velocity.z,0,SPEED)
    velocity.y -= 20.0*delta
    move_and_slide()

func toggle_vehicle() -> void:
    if vehicle == null:
        var nearest: Node3D
        var best := 5.0
        for n in get_tree().get_nodes_in_group("cars"):
            var d := global_position.distance_to(n.global_position)
            if d < best:
                best = d
                nearest = n
        if nearest != null:
            vehicle = nearest
            vehicle.occupied = true
            camera.current = false
    else:
        vehicle.occupied = false
        vehicle = null
        camera.current = true
