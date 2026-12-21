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
    for item in elements:
        if item.get("type", "") != "way":
            continue
        var tags: Dictionary = item.get("tags", {})
        var points := PackedVector2Array()
        for node_id in item.get("nodes", []):
            if nodes.has(int(node_id)):
                points.append(nodes[int(node_id)])
        if points.size() < 2:
            continue
        if tags.has("highway") and road_count < 900:
            _make_road(points, str(tags.get("highway", "residential")))
            road_count += 1
        elif tags.has("building") and points.size() >= 4 and building_count < 1600:
            _make_building(points, tags)
            building_count += 1
    print("OSM city loaded: ", road_count, " road ways, ", building_count, " building footprints.")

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
        instance.material_override = _material(Color(0.16, 0.17, 0.18) if width > 3.0 else Color(0.34, 0.35, 0.33))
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
    instance.material_override = _material(Color(0.55,0.53,0.48) if tags.get("building","") == "apartments" else Color(0.62,0.59,0.52))
    add_child(instance)
    var body := StaticBody3D.new()
    body.position = instance.position
    var collision := CollisionShape3D.new()
    var collision_box := BoxShape3D.new()
    collision_box.size = mesh.size
    collision.shape = collision_box
    body.add_child(collision)
    add_child(body)
