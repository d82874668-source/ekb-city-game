extends Node3D

var phase_time := 0.0
var phase := 0
var green_duration := 8.0
var yellow_duration := 2.0
var red_duration := 8.0
var lamps: Array[MeshInstance3D] = []

func _ready() -> void:
    add_to_group("traffic_lights")
    _make_box(Vector3(0, 2.0, 0), Vector3(0.18, 4.0, 0.18), Color(0.18, 0.18, 0.18))
    _make_box(Vector3(0, 3.75, 0), Vector3(0.62, 1.65, 0.42), Color(0.08, 0.08, 0.08))
    for i in range(3):
        var lamp := MeshInstance3D.new()
        var sphere := SphereMesh.new()
        sphere.radius = 0.16
        sphere.height = 0.32
        lamp.mesh = sphere
        lamp.position = Vector3(0, 4.28 - float(i) * 0.52, 0.24)
        add_child(lamp)
        lamps.append(lamp)
    _refresh_lamps()

func _process(delta: float) -> void:
    phase_time += delta
    var duration := green_duration if phase == 0 else yellow_duration if phase == 1 else red_duration
    if phase_time >= duration:
        phase_time = 0.0
        phase = (phase + 1) % 3
        _refresh_lamps()

func is_green() -> bool:
    return phase == 0

func _refresh_lamps() -> void:
    var colors := [Color(0.08, 0.85, 0.18), Color(1.0, 0.65, 0.05), Color(0.9, 0.06, 0.04)]
    for i in range(lamps.size()):
        var material := StandardMaterial3D.new()
        var active := (phase == 0 and i == 2) or (phase == 1 and i == 1) or (phase == 2 and i == 0)
        material.albedo_color = colors[i] if active else Color(0.12, 0.12, 0.12)
        material.emission_enabled = active
        material.emission = colors[i] if active else Color.BLACK
        lamps[i].material_override = material

func _make_box(pos: Vector3, size: Vector3, color: Color) -> void:
    var mesh := BoxMesh.new()
    mesh.size = size
    var item := MeshInstance3D.new()
    item.mesh = mesh
    item.position = pos
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    item.material_override = material
    add_child(item)
