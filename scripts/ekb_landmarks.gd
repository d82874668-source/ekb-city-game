extends Node3D

const ORIGIN_LAT := 56.8389
const ORIGIN_LON := 60.6057
const METERS_PER_DEG_LAT := 111320.0

func _ready() -> void:
    _build_vysotsky()
    _build_greenwich()
    _build_yeltsin_center()
    _build_sevastyanov_house()
    _build_church_on_blood()

func _xy(lat: float, lon: float) -> Vector3:
    var x := (lon - ORIGIN_LON) * METERS_PER_DEG_LAT * cos(deg_to_rad(ORIGIN_LAT))
    var z := -(lat - ORIGIN_LAT) * METERS_PER_DEG_LAT
    return Vector3(x, 0.0, z)

func _mat(color: Color, roughness: float = 0.75, metallic: float = 0.0) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = roughness
    material.metallic = metallic
    return material

func _box(parent: Node3D, pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    var instance := MeshInstance3D.new()
    instance.mesh = mesh
    instance.position = pos
    instance.material_override = material
    parent.add_child(instance)
    return instance

func _cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, material: Material, scale: Vector3 = Vector3.ONE) -> MeshInstance3D:
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    mesh.radial_segments = 20
    var instance := MeshInstance3D.new()
    instance.mesh = mesh
    instance.position = pos
    instance.scale = scale
    instance.material_override = material
    parent.add_child(instance)
    return instance

func _sphere(parent: Node3D, pos: Vector3, radius: float, material: Material, scale: Vector3 = Vector3.ONE) -> MeshInstance3D:
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    mesh.radial_segments = 20
    mesh.rings = 12
    var instance := MeshInstance3D.new()
    instance.mesh = mesh
    instance.position = pos
    instance.scale = scale
    instance.material_override = material
    parent.add_child(instance)
    return instance

func _collision(parent: Node3D, center: Vector3, size: Vector3) -> void:
    var body := StaticBody3D.new()
    body.position = center
    var shape_node := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    shape_node.shape = shape
    body.add_child(shape_node)
    parent.add_child(body)

func _site(name: String, lat: float, lon: float) -> Node3D:
    var site := Node3D.new()
    site.name = name
    site.position = _xy(lat, lon)
    add_child(site)
    var label := Label3D.new()
    label.text = name
    label.position = Vector3(0, 7, 0)
    label.font_size = 34
    label.pixel_size = 0.012
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    site.add_child(label)
    return site

func _build_vysotsky() -> void:
    var site := _site("Высоцкий", 56.83612, 60.61424)
    var vysotsky_label := site.get_child(0) as Label3D
    if vysotsky_label != null:
        vysotsky_label.position.y = 198.0
    _collision(site, Vector3(0, 94, 0), Vector3(54, 188, 43))
    var glass := _mat(Color(0.13, 0.20, 0.25), 0.22, 0.42)
    var dark_glass := _mat(Color(0.07, 0.12, 0.16), 0.18, 0.5)
    var silver := _mat(Color(0.48, 0.53, 0.56), 0.3, 0.65)
    _box(site, Vector3(0, 8, 0), Vector3(54, 16, 43), silver)
    _box(site, Vector3(0, 84, 0), Vector3(29, 136, 29), glass)
    _box(site, Vector3(0, 156, 0), Vector3(27, 8, 27), dark_glass)
    _box(site, Vector3(0, 161, 0), Vector3(23, 2, 23), silver)
    _cylinder(site, Vector3(0, 175, 0), 0.65, 26, silver)
    for side in [-1.0, 1.0]:
        _box(site, Vector3(side * 14.8, 84, 0), Vector3(0.65, 136, 29.5), silver)
        _box(site, Vector3(0, 84, side * 14.8), Vector3(29.5, 136, 0.65), silver)
    for floor in range(1, 50):
        var y := float(floor) * 2.7
        _box(site, Vector3(0, y, 14.72), Vector3(28.5, 0.12, 0.12), dark_glass)
        _box(site, Vector3(0, y, -14.72), Vector3(28.5, 0.12, 0.12), dark_glass)

func _build_greenwich() -> void:
    var site := _site("ТРЦ Гринвич", 56.829056, 60.598854)
    _collision(site, Vector3(0, 14, 0), Vector3(118, 28, 78))
    var glass := _mat(Color(0.12, 0.23, 0.28), 0.25, 0.35)
    var stone := _mat(Color(0.48, 0.47, 0.43), 0.82)
    var accent := _mat(Color(0.68, 0.20, 0.12), 0.5)
    _box(site, Vector3(0, 7, 0), Vector3(118, 14, 78), stone)
    _box(site, Vector3(-26, 17, -4), Vector3(62, 8, 66), glass)
    _box(site, Vector3(30, 18, 5), Vector3(54, 10, 70), glass)
    _box(site, Vector3(0, 22, -31), Vector3(108, 6, 8), accent)
    _box(site, Vector3(0, 1.1, 40), Vector3(90, 2.2, 4), glass)

func _build_yeltsin_center() -> void:
    var site := _site("Ельцин Центр", 56.844762, 60.590406)
    _collision(site, Vector3(0, 12, 0), Vector3(86, 24, 62))
    var concrete := _mat(Color(0.70, 0.70, 0.66), 0.78)
    var glass := _mat(Color(0.12, 0.20, 0.24), 0.22, 0.35)
    var roof := _mat(Color(0.48, 0.49, 0.47), 0.72)
    _cylinder(site, Vector3(0, 12, 0), 1.0, 24, concrete, Vector3(43, 1, 31))
    _cylinder(site, Vector3(0, 24.5, 0), 1.0, 1.0, roof, Vector3(43, 1, 31))
    _cylinder(site, Vector3(0, 8, 0), 1.0, 2.0, glass, Vector3(43.5, 1, 31.5))
    _box(site, Vector3(0, 3, 33), Vector3(55, 6, 7), concrete)

func _build_sevastyanov_house() -> void:
    var site := _site("Дом Севастьянова", 56.8390, 60.6060)
    _collision(site, Vector3(0, 14, 0), Vector3(36, 28, 23))
    var wall := _mat(Color(0.68, 0.79, 0.72), 0.82)
    var trim := _mat(Color(0.91, 0.88, 0.72), 0.68)
    var roof := _mat(Color(0.30, 0.13, 0.16), 0.8)
    var dark := _mat(Color(0.16, 0.22, 0.20), 0.7)
    _box(site, Vector3(0, 8, 0), Vector3(34, 16, 21), wall)
    _box(site, Vector3(0, 16.4, 0), Vector3(36, 1.0, 23), trim)
    _box(site, Vector3(0, 19, 0), Vector3(35, 4, 22), roof)
    for x in [-15.5, 15.5]:
        for z in [-9.0, 9.0]:
            _cylinder(site, Vector3(x, 12, z), 2.5, 24, trim)
            _sphere(site, Vector3(x, 25, z), 2.4, roof, Vector3(1, 1.25, 1))
    _cylinder(site, Vector3(0, 23, 0), 4.0, 7.0, trim)
    _sphere(site, Vector3(0, 28, 0), 4.0, roof, Vector3(1.0, 0.7, 1.0))
    for floor in range(2):
        for x in range(-13, 14, 4):
            _box(site, Vector3(float(x), 6.0 + floor * 7.0, 10.65), Vector3(1.6, 3.1, 0.16), dark)

func _build_church_on_blood() -> void:
    var site := _site("Храм-на-Крови", 56.84435, 60.60943)
    _collision(site, Vector3(0, 18, 0), Vector3(38, 36, 27))
    var white := _mat(Color(0.86, 0.82, 0.72), 0.82)
    var red := _mat(Color(0.55, 0.18, 0.15), 0.82)
    var gold := _mat(Color(0.88, 0.63, 0.16), 0.24, 0.72)
    var roof := _mat(Color(0.20, 0.16, 0.14), 0.8)
    _box(site, Vector3(0, 9, 0), Vector3(38, 18, 27), white)
    _box(site, Vector3(0, 20, -1), Vector3(27, 8, 21), red)
    _box(site, Vector3(0, 25, -1), Vector3(25, 2, 19), roof)
    for x in [-12.0, 0.0, 12.0]:
        var y := 33.0 if x == 0.0 else 28.0
        _cylinder(site, Vector3(x, y, -1), 2.1, 7.0, white)
        _sphere(site, Vector3(x, y + 5.2, -1), 2.5, gold, Vector3(0.8, 1.4, 0.8))
        _cylinder(site, Vector3(x, y + 8.5, -1), 0.12, 4.0, gold)
    _cylinder(site, Vector3(0, 24, 11), 2.0, 6.0, white)
    _sphere(site, Vector3(0, 29, 11), 2.7, gold, Vector3(0.9, 1.4, 0.9))
