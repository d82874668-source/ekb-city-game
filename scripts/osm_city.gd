extends Node3D
# Downtown extract centred on Ploshchad 1905 Goda. Coordinates are real OSM lat/lon.
const ORIGIN_LAT := 56.8389
const ORIGIN_LON := 60.6057
const METERS_PER_DEG_LAT := 111320.0

func _ready() -> void:
    var path := "res://data/ekb_osm.json"
    if not FileAccess.file_exists(path):
        push_warning("OSM extract missing; using the lightweight fallback city.")
        return
    var file := FileAccess.open(path, FileAccess.READ)
    if file == null:
        return
    var parsed = JSON.parse_string(file.get_as_text())
    if not parsed is Dictionary or not parsed.has("elements"):
        push_warning("OSM extract is invalid.")
        return
    _build_from_osm(parsed.elements)

func _xy(lat: float, lon: float) -> Vector2:
    var x := (lon - ORIGIN_LON) * METERS_PER_DEG_LAT * cos(deg_to_rad(ORIGIN_LAT))
    var z := -(lat - ORIGIN_LAT) * METERS_PER_DEG_LAT
    return Vector2(x, z)

func _material(color: Color) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    return m

func _build_from_osm(elements: Array) -> void:
    var nodes := {}
    for item in elements:
        if item.get("type", "") == "node":
            nodes[int(item.id)] = _xy(float(item.lat), float(item.lon))

    var road_count := 0
    var building_count := 0
    var poi_count := 0
    for item in elements:
        var tags: Dictionary = item.get("tags", {})
        if item.get("type", "") == "node" and (tags.has("shop") or tags.has("amenity")):
            if poi_count < 500 and nodes.has(int(item.id)):
                _make_poi(nodes[int(item.id)], tags)
                poi_count += 1
            continue
        if item.get("type", "") != "way":
            continue
        var points := PackedVector2Array()
        for node_id in item.get("nodes", []):
            if nodes.has(int(node_id)):
                points.append(nodes[int(node_id)])
        if points.size() < 2:
            continue
        if (tags.has("shop") or tags.has("amenity")) and not tags.has("highway"):
            var center := Vector2.ZERO
            for point in points:
                center += point
            center /= float(points.size())
            if poi_count < 700:
                _make_poi(center, tags)
                poi_count += 1
        if tags.has("highway") and road_count < 900:
            _make_road(points, str(tags.get("highway", "residential")))
            road_count += 1
        elif tags.has("building") and points.size() >= 4 and building_count < 1600:
            _make_building(points, tags)
            building_count += 1
    print("OSM city loaded: ", road_count, " road ways, ", building_count, " building footprints, ", poi_count, " shops and amenities.")

func _make_poi(point: Vector2, tags: Dictionary) -> void:
    var title := str(tags.get("name", ""))
    if title.is_empty():
        title = str(tags.get("shop", tags.get("amenity", "Объект")))
    var marker := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = 0.65
    mesh.bottom_radius = 0.65
    mesh.height = 1.2
    marker.mesh = mesh
    marker.position = Vector3(point.x, 0.6, point.y)
    var mat := _material(Color(0.18, 0.48, 0.82) if tags.has("shop") else Color(0.18, 0.62, 0.38))
    marker.material_override = mat
    add_child(marker)
    if tags.has("shop") or str(tags.get("amenity", "")) in ["cafe", "restaurant", "fast_food", "food_court"]:
        marker.add_to_group("interactive_shops")
        marker.set_meta("shop_name", title)
        marker.set_meta("shop_kind", str(tags.get("shop", tags.get("amenity", "магазин"))))
    var label := Label3D.new()
    label.text = title
    label.position = Vector3(point.x, 2.0, point.y)
    label.font_size = 30
    label.pixel_size = 0.012
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    add_child(label)

func _make_road(points: PackedVector2Array, kind: String) -> void:
    var width := 5.5
    if kind in ["motorway", "trunk", "primary"]:
        width = 10.0
    elif kind in ["secondary", "tertiary"]:
        width = 7.5
    elif kind in ["footway", "path", "pedestrian", "cycleway"]:
        width = 2.0
    for i in range(points.size() - 1):
        var a := points[i]
        var b := points[i + 1]
        var delta := b - a
        var length := delta.length()
        if length < 1.0 or length > 500.0:
            continue
        var mesh := BoxMesh.new()
        mesh.size = Vector3(width, 0.12, length)
        var instance := MeshInstance3D.new()
        instance.mesh = mesh
        instance.position = Vector3((a.x+b.x)*0.5, 0.02, (a.y+b.y)*0.5)
        instance.rotation.y = atan2(delta.x, delta.y)
        if width > 3.0:
            var asphalt_path := "res://assets/textures/Asphalt033_Color.jpg"
            if ResourceLoader.exists(asphalt_path):
                var road_material := StandardMaterial3D.new()
                road_material.albedo_texture = load(asphalt_path)
                road_material.uv1_scale = Vector3(2.0, 2.0, 1.0)
                var normal_path := "res://assets/textures/Asphalt033_NormalGL.jpg"
                if ResourceLoader.exists(normal_path):
                    road_material.normal_enabled = true
                    road_material.normal_texture = load(normal_path)
                var roughness_path := "res://assets/textures/Asphalt033_Roughness.jpg"
                if ResourceLoader.exists(roughness_path):
                    road_material.roughness_texture = load(roughness_path)
                road_material.roughness = 0.95
                instance.material_override = road_material
            else:
                var road_material := ShaderMaterial.new()
                road_material.shader = load("res://assets/materials/asphalt.gdshader")
                road_material.set_shader_parameter("asphalt_color", Color(0.105, 0.115, 0.12))
                instance.material_override = road_material
        else:
            var sidewalk_path := "res://assets/textures/Concrete049_Color.jpg"
            if ResourceLoader.exists(sidewalk_path):
                var sidewalk_material := StandardMaterial3D.new()
                sidewalk_material.albedo_texture = load(sidewalk_path)
                sidewalk_material.uv1_scale = Vector3(2.0, 2.0, 1.0)
                instance.material_override = sidewalk_material
            else:
                instance.material_override = _material(Color(0.39, 0.38, 0.34))
        add_child(instance)

func _make_building(points: PackedVector2Array, tags: Dictionary) -> void:
    var min_x := points[0].x
    var max_x := min_x
    var min_z := points[0].y
    var max_z := min_z
    for p in points:
        min_x = minf(min_x, p.x)
        max_x = maxf(max_x, p.x)
        min_z = minf(min_z, p.y)
        max_z = maxf(max_z, p.y)
    var footprint_center := Vector2((min_x + max_x) * 0.5, (min_z + max_z) * 0.5)
    if _near_landmark(footprint_center):
        return
    var sx := maxf(3.0, max_x-min_x)
    var sz := maxf(3.0, max_z-min_z)
    if sx > 180.0 or sz > 180.0:
        return
    var levels := float(tags.get("building:levels", "3")) if str(tags.get("building:levels", "3")).is_valid_float() else 3.0
    var height := clampf(levels, 1.0, 35.0) * 3.1
    if tags.has("height") and str(tags.height).is_valid_float():
        height = clampf(float(tags.height), 3.0, 110.0)
    var mesh := BoxMesh.new()
    mesh.size = Vector3(sx, height, sz)
    var instance := MeshInstance3D.new()
    instance.mesh = mesh
    instance.position = Vector3((min_x+max_x)*0.5, height*0.5, (min_z+max_z)*0.5)
    var building_type := str(tags.get("building", ""))
    var facade_texture_path := "res://assets/textures/Concrete049_Color.jpg"
    if building_type in ["house", "detached", "terrace"]:
        facade_texture_path = "res://assets/textures/Bricks105_Color.jpg"
    if ResourceLoader.exists(facade_texture_path):
        var facade_material := StandardMaterial3D.new()
        facade_material.albedo_texture = load(facade_texture_path)
        facade_material.uv1_scale = Vector3(2.0, 2.0, 1.0)
        facade_material.roughness = 0.88
        var normal_texture_path := facade_texture_path.replace("_Color.jpg", "_NormalGL.jpg")
        if ResourceLoader.exists(normal_texture_path):
            facade_material.normal_enabled = true
            facade_material.normal_texture = load(normal_texture_path)
        instance.material_override = facade_material
    else:
        var facade := ShaderMaterial.new()
        facade.shader = load("res://assets/materials/facade_windows.gdshader")
        var facade_tint := Color(0.57, 0.55, 0.50)
        if building_type in ["commercial", "retail", "office"]:
            facade_tint = Color(0.48, 0.53, 0.56)
        elif building_type in ["apartments", "residential", "house"]:
            facade_tint = Color(0.66, 0.61, 0.53)
        var floor_count := clampf(round(height / 3.1), 1.0, 35.0)
        facade.set_shader_parameter("facade_color", facade_tint)
        facade.set_shader_parameter("floors", floor_count)
        facade.set_shader_parameter("columns", clampf(round(sx / 2.4), 2.0, 16.0))
        facade.set_shader_parameter("window_color", Color(0.10, 0.17, 0.22))
        instance.material_override = facade
    add_child(instance)
    var body := StaticBody3D.new()
    body.position = instance.position
    var collision := CollisionShape3D.new()
    var collision_box := BoxShape3D.new()
    collision_box.size = mesh.size
    collision.shape = collision_box
    body.add_child(collision)
    add_child(body)

func _near_landmark(center: Vector2) -> bool:
    var sites := [
        {"lat": 56.83612, "lon": 60.61424, "radius": 48.0},
        {"lat": 56.829056, "lon": 60.598854, "radius": 78.0},
        {"lat": 56.844762, "lon": 60.590406, "radius": 75.0},
        {"lat": 56.8390, "lon": 60.6060, "radius": 24.0},
        {"lat": 56.84435, "lon": 60.60943, "radius": 42.0}
    ]
    for site in sites:
        var p := _xy(float(site.lat), float(site.lon))
        if center.distance_to(p) < float(site.radius):
            return true
    return false
