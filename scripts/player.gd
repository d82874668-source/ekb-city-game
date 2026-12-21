extends CharacterBody3D
const SPEED := 7.0
const SENS := 0.0025
var camera: Camera3D
var pitch := 0.0
var look_touch := -1
var move_touch := -1
var move_vector := Vector2.ZERO
var move_origin := Vector2.ZERO
var vehicle: CharacterBody3D
var public_bus: CharacterBody3D
var joystick_layer: CanvasLayer
var joystick_ring: Panel
var joystick_knob: Panel
var joystick_center := Vector2.ZERO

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
    _create_mobile_joystick()

func _create_mobile_joystick() -> void:
    joystick_layer = CanvasLayer.new()
    joystick_layer.layer = 5
    add_child(joystick_layer)
    var screen_size := get_viewport().get_visible_rect().size
    joystick_center = Vector2(105.0, screen_size.y - 125.0)
    joystick_ring = Panel.new()
    joystick_ring.position = joystick_center - Vector2(68, 68)
    joystick_ring.size = Vector2(136, 136)
    joystick_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var ring_style := StyleBoxFlat.new()
    ring_style.bg_color = Color(0.08, 0.10, 0.12, 0.20)
    ring_style.border_color = Color(1, 1, 1, 0.48)
    ring_style.set_border_width_all(3)
    ring_style.set_corner_radius_all(68)
    joystick_ring.add_theme_stylebox_override("panel", ring_style)
    joystick_layer.add_child(joystick_ring)
    joystick_knob = Panel.new()
    joystick_knob.size = Vector2(54, 54)
    joystick_knob.position = joystick_center - Vector2(27, 27)
    joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var knob_style := StyleBoxFlat.new()
    knob_style.bg_color = Color(0.88, 0.92, 0.96, 0.62)
    knob_style.border_color = Color(1, 1, 1, 0.82)
    knob_style.set_border_width_all(2)
    knob_style.set_corner_radius_all(27)
    joystick_knob.add_theme_stylebox_override("panel", knob_style)
    joystick_layer.add_child(joystick_knob)

func _unhandled_input(event: InputEvent) -> void:
    var screen_size := get_viewport().get_visible_rect().size
    var half := screen_size.x * 0.42
    if event is InputEventScreenTouch:
        if event.pressed:
            if event.position.x < half and event.position.y > screen_size.y * 0.42 and move_touch == -1:
                move_touch = event.index
                move_origin = joystick_center
                move_vector = Vector2.ZERO
                joystick_ring.visible = true
                joystick_knob.position = joystick_center - Vector2(27, 27)
            elif event.position.x >= half and look_touch == -1:
                look_touch = event.index
        else:
            if event.index == move_touch:
                move_touch = -1
                move_vector = Vector2.ZERO
                joystick_knob.position = joystick_center - Vector2(27, 27)
            if event.index == look_touch:
                look_touch = -1
    elif event is InputEventScreenDrag:
        if event.index == move_touch:
            move_vector = ((event.position - move_origin) / 58.0).limit_length(1.0)
            joystick_knob.position = joystick_center + move_vector * 42.0 - Vector2(27, 27)
        elif event.index == look_touch:
            rotate_y(-event.relative.x * SENS)
            pitch = clamp(pitch - event.relative.y * SENS, -1.2, 1.2)
            camera.rotation.x = pitch
    elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
        rotate_y(-event.relative.x * SENS)
        pitch = clamp(pitch - event.relative.y * SENS, -1.2, 1.2)
        camera.rotation.x = pitch

func _physics_process(delta: float) -> void:
    if public_bus != null:
        global_position = public_bus.global_position + Vector3(0, 0.4, 0)
        velocity = Vector3.ZERO
        return
    var input := move_vector
    input.x += float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A))
    input.y += float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
    input = input.limit_length(1.0)
    if vehicle != null:
        vehicle.set("drive_input", input)
        global_position = vehicle.global_position + Vector3.UP * 1.8
        return
    if input.length() > 0.08:
        var dir := (transform.basis * Vector3(input.x, 0, input.y)).normalized()
        velocity.x = dir.x * SPEED
        velocity.z = dir.z * SPEED
    else:
        velocity.x = move_toward(velocity.x, 0, SPEED)
        velocity.z = move_toward(velocity.z, 0, SPEED)
    velocity.y -= 20.0 * delta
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
            vehicle.set("occupied", true)
            camera.current = true
    else:
        vehicle.set("occupied", false)
        vehicle = null
        camera.current = true
