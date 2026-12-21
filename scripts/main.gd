extends Node3D
const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const CAR_SCRIPT = preload("res://scripts/car.gd")
const OSM_CITY_SCRIPT = preload("res://scripts/osm_city.gd")
const EKB_LANDMARKS_SCRIPT = preload("res://scripts/ekb_landmarks.gd")
const PEDESTRIAN_SCRIPT = preload("res://scripts/pedestrian.gd")
const TRAFFIC_CAR_SCRIPT = preload("res://scripts/traffic_car.gd")
const TRAFFIC_LIGHT_SCRIPT = preload("res://scripts/traffic_light.gd")
const PUBLIC_BUS_SCRIPT = preload("res://scripts/public_bus.gd")
var player: CharacterBody3D
var money := 2500
var balance_label: Label
var status_label: Label
var interior_root: Node3D
var exit_shop_button: Button
var checkout_button: Button
var shop_button: Button
var saved_player_position := Vector3.ZERO
var active_shop_name := "Магазин"
var car_button: Button
var inventory: Dictionary = {}
var quest_label: Label
var quest_stage := 0
var quest_distance := 0.0
var last_player_position := Vector3.ZERO
var last_saved_distance_bucket := 0
var bus_button: Button

func _ready() -> void:
    _load_progress()
    _environment()
    _city()
    if FileAccess.file_exists("res://data/ekb_osm.json"):
        var landmarks := Node3D.new()
        landmarks.set_script(EKB_LANDMARKS_SCRIPT)
        add_child(landmarks)
    _player()
    _hud()
    last_player_position = player.global_position
    _refresh_quest_text()

func _process(_delta: float) -> void:
    if player == null or quest_stage != 1:
        return
    var current_position := player.global_position
    if player.vehicle != null:
        quest_distance += last_player_position.distance_to(current_position)
    last_player_position = current_position
    _refresh_quest_text()
    var distance_bucket := int(quest_distance / 10.0)
    if distance_bucket > last_saved_distance_bucket:
        last_saved_distance_bucket = distance_bucket
        _save_progress()
    if quest_distance >= 100.0:
        quest_stage = 2
        status_label.text = "Задание выполнено! Ты освоил городское движение."
        _save_progress()
        _refresh_quest_text()

func _environment() -> void:
    var we := WorldEnvironment.new()
    var e := Environment.new()
    e.background_mode = Environment.BG_SKY
    e.sky = Sky.new()
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color(0.72, 0.78, 0.86)
    e.ambient_light_energy = 0.8
    we.environment = e
    add_child(we)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -32, 0)
    sun.light_energy = 1.15
    add_child(sun)

func _box(pos: Vector3, size: Vector3, color: Color) -> void:
    var m := BoxMesh.new()
    m.size = size
    var n := MeshInstance3D.new()
    n.mesh = m
    n.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    n.material_override = mat
    add_child(n)

func _city() -> void:
    if not FileAccess.file_exists("res://data/ekb_osm.json"):
        push_error("Required Yekaterinburg OSM dataset is missing. Refusing to generate a fictional fallback city.")
        return
    _osm_city()

func _osm_city() -> void:
    _box(Vector3(0,-0.3,0), Vector3(26000,0.5,26000), Color(0.24,0.27,0.25))
    var ground := StaticBody3D.new()
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(26000,0.5,26000)
    shape.shape = box
    shape.position.y = -0.3
    ground.add_child(shape)
    add_child(ground)
    var city := Node3D.new()
    city.set_script(OSM_CITY_SCRIPT)
    add_child(city)
    _ambient_life(true)

func _fallback_city() -> void:
    _box(Vector3(0,-0.3,0), Vector3(420,0.5,420), Color(0.24,0.27,0.25))
    var ground := StaticBody3D.new()
    var ground_shape := CollisionShape3D.new()
    var ground_box := BoxShape3D.new()
    ground_box.size = Vector3(420,0.5,420)
    ground_shape.shape = ground_box
    ground_shape.position.y = -0.3
    ground.add_child(ground_shape)
    add_child(ground)
    for i in range(-5,6):
        var p := float(i) * 32.0
        _box(Vector3(p,-0.02,0), Vector3(12,0.12,420), Color(0.12,0.13,0.14))
        _box(Vector3(0,-0.01,p), Vector3(420,0.12,12), Color(0.12,0.13,0.14))
    var rng := RandomNumberGenerator.new()
    rng.seed = 1905
    for x in range(-5,6):
        for z in range(-5,6):
            if abs(x) <= 1 and abs(z) <= 1:
                continue
            var h := rng.randf_range(9.0,38.0)
            var w := rng.randf_range(9.0,17.0)
            var d := rng.randf_range(9.0,17.0)
            _box(Vector3(x*32.0,h*0.5,z*32.0), Vector3(w,h,d), Color(rng.randf_range(0.38,0.72),rng.randf_range(0.38,0.68),rng.randf_range(0.38,0.65)))
    _box(Vector3(18,24,-18), Vector3(13,48,13), Color(0.35,0.42,0.48))
    _box(Vector3(-20,7,18), Vector3(30,14,20), Color(0.66,0.55,0.42))
    _box(Vector3(0,0.15,0), Vector3(22,0.25,22), Color(0.65,0.60,0.48))
    _box(Vector3(75,12,55), Vector3(24,24,24), Color(0.58,0.35,0.31))
    _ambient_life(false)


func _ambient_life(use_osm: bool) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 20261222
    var route: Array[Vector3] = [
        Vector3(-32, 0.1, -32), Vector3(0, 0.1, -32),
        Vector3(32, 0.1, -32), Vector3(32, 0.1, 0),
        Vector3(32, 0.1, 32), Vector3(0, 0.1, 32),
        Vector3(-32, 0.1, 32), Vector3(-32, 0.1, 0)
    ]
    for light_position in [Vector3(0, 0.1, -32), Vector3(32, 0.1, 0), Vector3(0, 0.1, 32), Vector3(-32, 0.1, 0)]:
        var traffic_light := Node3D.new()
        traffic_light.set_script(TRAFFIC_LIGHT_SCRIPT)
        traffic_light.position = light_position
        add_child(traffic_light)
    _add_crosswalks()
    _spawn_public_transport(use_osm)
    for i in range(8):
        var traffic := CharacterBody3D.new()
        traffic.set_script(TRAFFIC_CAR_SCRIPT)
        var start_index := (i * 3) % route.size()
        traffic.global_position = route[start_index]
        add_child(traffic)
        traffic.set_route(route, start_index, rng.randf_range(6.0, 9.0))
    for i in range(22):
        var pedestrian := CharacterBody3D.new()
        pedestrian.set_script(PEDESTRIAN_SCRIPT)
        var along := rng.randf_range(-125.0, 125.0) if use_osm else rng.randf_range(-175.0, 175.0)
        var side := rng.randf_range(7.5, 10.0) * (1.0 if i % 2 == 0 else -1.0)
        if i % 4 < 2:
            pedestrian.position = Vector3(side, 0.1, along)
        else:
            pedestrian.position = Vector3(along, 0.1, side)
        add_child(pedestrian)
    print("Ambient city life: 8 traffic cars and 22 pedestrians spawned.")


func _add_crosswalks() -> void:
    for center in [Vector3(0, 0.08, -39), Vector3(39, 0.08, 0), Vector3(0, 0.08, 39), Vector3(-39, 0.08, 0)]:
        for stripe in range(7):
            var offset := (float(stripe) - 3.0) * 1.15
            var stripe_position: Vector3 = center + Vector3(offset, 0.0, 0.0) if abs(center.z) > 0.1 else center + Vector3(0.0, 0.0, offset)
            var stripe_mesh := BoxMesh.new()
            stripe_mesh.size = Vector3(0.72, 0.035, 4.2) if abs(center.z) > 0.1 else Vector3(4.2, 0.035, 0.72)
            var stripe_node := MeshInstance3D.new()
            stripe_node.mesh = stripe_mesh
            stripe_node.position = stripe_position
            var stripe_material := StandardMaterial3D.new()
            stripe_material.albedo_color = Color(0.9, 0.9, 0.86)
            stripe_node.material_override = stripe_material
            add_child(stripe_node)

func _player() -> void:
    player = CharacterBody3D.new()
    player.set_script(PLAYER_SCRIPT)
    player.position = Vector3(0,1.1,25)
    add_child(player)

func _hud() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var label := Label.new()
    label.position = Vector2(18,18)
    label.add_theme_font_size_override("font_size",22)
    balance_label = label
    label.text = "ЕКБ • Город без границ    ₽ %d\nИсследуй город • Свайп справа — обзор" % money
    layer.add_child(label)
    status_label = Label.new()
    status_label.position = Vector2(18, 72)
    status_label.add_theme_font_size_override("font_size", 16)
    status_label.text = "Добро пожаловать в Екатеринбург!"
    layer.add_child(status_label)
    quest_label = Label.new()
    quest_label.position = Vector2(18, 250)
    quest_label.add_theme_font_size_override("font_size", 16)
    layer.add_child(quest_label)
    var attribution := Label.new()
    attribution.position = Vector2(18, 220)
    attribution.add_theme_font_size_override("font_size", 12)
    attribution.text = "Картографические данные © OpenStreetMap contributors"
    layer.add_child(attribution)
    shop_button = Button.new()
    shop_button.text = "МАГАЗИН РЯДОМ"
    shop_button.position = Vector2(18,100)
    shop_button.size = Vector2(190,54)
    shop_button.pressed.connect(_shop)
    layer.add_child(shop_button)
    exit_shop_button = Button.new()
    exit_shop_button.text = "ВЫЙТИ ИЗ МАГАЗИНА"
    exit_shop_button.position = Vector2(18, 100)
    exit_shop_button.size = Vector2(220, 54)
    exit_shop_button.visible = false
    exit_shop_button.pressed.connect(_exit_shop)
    layer.add_child(exit_shop_button)
    checkout_button = Button.new()
    checkout_button.text = "КАССА • КУПИТЬ"
    checkout_button.position = Vector2(18, 164)
    checkout_button.size = Vector2(190, 54)
    checkout_button.visible = false
    checkout_button.pressed.connect(_checkout)
    layer.add_child(checkout_button)
    car_button = Button.new()
    car_button.text = "СЕСТЬ / ВЫЙТИ"
    car_button.position = Vector2(18,164)
    car_button.size = Vector2(190,54)
    car_button.pressed.connect(_car)
    layer.add_child(car_button)
    bus_button = Button.new()
    bus_button.text = "ТРАНСПОРТ • 50 ₽"
    bus_button.position = Vector2(18, 228)
    bus_button.size = Vector2(190, 54)
    bus_button.pressed.connect(_bus)
    layer.add_child(bus_button)

func _shop() -> void:
    var nearest: Node3D
    var best_distance := 18.0
    for place in get_tree().get_nodes_in_group("interactive_shops"):
        var distance := player.global_position.distance_to(place.global_position)
        if distance < best_distance:
            best_distance = distance
            nearest = place
    if nearest == null:
        status_label.text = "Рядом нет магазина. Подойди ближе к синей метке."
        return
    _enter_shop(str(nearest.get_meta("shop_name", "Магазин")), str(nearest.get_meta("shop_kind", "магазин")))

func _enter_shop(shop_name: String, shop_kind: String) -> void:
    if interior_root != null:
        interior_root.queue_free()
    saved_player_position = player.global_position
    active_shop_name = shop_name
    interior_root = Node3D.new()
    interior_root.name = "ShopInterior"
    interior_root.position = Vector3(10000, 0, 10000)
    add_child(interior_root)
    _build_shop_interior(shop_kind)
    player.global_position = interior_root.global_position + Vector3(0, 0, 3)
    player.velocity = Vector3.ZERO
    exit_shop_button.visible = true
    checkout_button.visible = true
    shop_button.visible = false
    car_button.visible = false
    bus_button.visible = false
    status_label.text = "Ты внутри: " + shop_name + ". Подойди к кассе для покупок."

func _interior_box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> void:
    var mesh := BoxMesh.new()
    mesh.size = size
    var item := MeshInstance3D.new()
    item.mesh = mesh
    item.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    item.material_override = mat
    parent.add_child(item)

func _build_shop_interior(kind: String) -> void:
    _interior_box(interior_root, Vector3(0, -0.15, 0), Vector3(16, 0.3, 14), Color(0.55, 0.53, 0.47))
    var floor_body := StaticBody3D.new()
    var floor_collision := CollisionShape3D.new()
    var floor_shape := BoxShape3D.new()
    floor_shape.size = Vector3(16, 0.3, 14)
    floor_collision.shape = floor_shape
    floor_collision.position.y = -0.15
    floor_body.add_child(floor_collision)
    interior_root.add_child(floor_body)
    _interior_box(interior_root, Vector3(0, 2, -7), Vector3(16, 4, 0.3), Color(0.82, 0.81, 0.75))
    _interior_box(interior_root, Vector3(-8, 2, 0), Vector3(0.3, 4, 14), Color(0.82, 0.81, 0.75))
    _interior_box(interior_root, Vector3(8, 2, 0), Vector3(0.3, 4, 14), Color(0.82, 0.81, 0.75))
    _interior_box(interior_root, Vector3(0, 4, 0), Vector3(16, 0.3, 14), Color(0.91, 0.90, 0.84))
    var shelf_color := Color(0.48, 0.31, 0.19)
    var product_color := Color(0.22, 0.62, 0.78)
    if kind in ["supermarket", "convenience", "department_store"]:
        shelf_color = Color(0.30, 0.34, 0.39)
        product_color = Color(0.25, 0.72, 0.38)
    elif kind in ["clothes", "shoes"]:
        shelf_color = Color(0.38, 0.29, 0.24)
        product_color = Color(0.72, 0.36, 0.28)
    elif kind in ["bakery", "confectionery"]:
        shelf_color = Color(0.52, 0.34, 0.19)
        product_color = Color(0.86, 0.62, 0.28)
    for shelf_x in [-4.5, 0.0, 4.5]:
        _interior_box(interior_root, Vector3(shelf_x, 1.1, -2), Vector3(1.2, 2.2, 5), shelf_color)
        for shelf_y in [0.55, 1.15, 1.75]:
            for shelf_z in [-3.6, -2.0, -0.4]:
                _interior_box(interior_root, Vector3(shelf_x, shelf_y, shelf_z), Vector3(0.48, 0.32, 0.42), product_color)
    _interior_box(interior_root, Vector3(0, 0.65, 4.5), Vector3(5, 1.3, 1.2), Color(0.24, 0.28, 0.32))
    var sign := Label3D.new()
    sign.text = active_shop_name.to_upper() + " • КАССА"
    sign.position = Vector3(0, 3, 4.5)
    sign.font_size = 48
    sign.pixel_size = 0.012
    interior_root.add_child(sign)

func _checkout() -> void:
    var dialog := AcceptDialog.new()
    dialog.title = active_shop_name + " • Касса"
    dialog.dialog_text = "Выбери товар для покупки. Баланс: " + str(money) + " ₽"
    var water := dialog.add_button("Вода — 80 ₽")
    water.pressed.connect(func(): _buy_item("Вода", 80))
    var snack := dialog.add_button("Перекус — 150 ₽")
    snack.pressed.connect(func(): _buy_item("Перекус", 150))
    var coffee := dialog.add_button("Кофе — 180 ₽")
    coffee.pressed.connect(func(): _buy_item("Кофе", 180))
    add_child(dialog)
    dialog.popup_centered()

func _exit_shop() -> void:
    if interior_root == null:
        return
    interior_root.queue_free()
    interior_root = null
    player.global_position = saved_player_position
    player.velocity = Vector3.ZERO
    exit_shop_button.visible = false
    checkout_button.visible = false
    shop_button.visible = true
    car_button.visible = true
    bus_button.visible = true
    status_label.text = "Ты вышел из магазина."

func _buy_item(item: String, price: int) -> void:
    if money < price:
        status_label.text = "Не хватает денег на покупку: " + item
        return
    money -= price
    inventory[item] = int(inventory.get(item, 0)) + 1
    if quest_stage == 0:
        quest_stage = 1
        quest_distance = 0.0
        status_label.text = "Первый этап выполнен! Теперь проедь 100 метров за рулём."
        _refresh_quest_text()
    _save_progress()
    balance_label.text = "ЕКБ • Город без границ    ₽ %d\nИсследуй город • Свайп справа — обзор" % money
    status_label.text = "Куплено: " + item + " за " + str(price) + " ₽"

func _geo_to_world(lat: float, lon: float) -> Vector3:
    var x := (lon - 60.6057) * 111320.0 * cos(deg_to_rad(56.8389))
    var z := -(lat - 56.8389) * 111320.0
    return Vector3(x, 0.1, z)

func _spawn_public_transport(use_osm: bool) -> void:
    var path := "res://data/ekb_transit.json"
    if use_osm and FileAccess.file_exists(path):
        var file := FileAccess.open(path, FileAccess.READ)
        if file != null:
            var parsed = JSON.parse_string(file.get_as_text())
            if parsed is Dictionary and parsed.get("routes", []) is Array:
                var spawned := 0
                for route_data in parsed.routes:
                    var ref := str(route_data.get("ref", ""))
                    var mode := str(route_data.get("mode", "bus"))
                    var raw_points: Array = route_data.get("points", [])
                    if raw_points.size() < 2:
                        continue
                    var points: Array[Vector3] = []
                    for coordinate in raw_points:
                        if coordinate is Array and coordinate.size() >= 2:
                            points.append(_geo_to_world(float(coordinate[0]), float(coordinate[1])))
                    if points.size() < 2:
                        continue
                    var stop_indices: Array[int] = []
                    var stops: Array = route_data.get("stops", [])
                    for stop_data in stops:
                        var stop_position := _geo_to_world(float(stop_data.get("lat", 0.0)), float(stop_data.get("lon", 0.0)))
                        var nearest_index := 0
                        var nearest_distance := INF
                        for point_index in range(points.size()):
                            var distance := points[point_index].distance_to(stop_position)
                            if distance < nearest_distance:
                                nearest_distance = distance
                                nearest_index = point_index
                        if nearest_distance < 80.0:
                            stop_indices.append(nearest_index)
                            _create_transit_stop(points[nearest_index], ref, mode, str(stop_data.get("name", "Остановка")))
                    if stop_indices.is_empty():
                        for point_index in range(0, points.size(), maxi(1, int(points.size() / 8))):
                            stop_indices.append(point_index)
                            _create_transit_stop(points[point_index], ref, mode, "Остановка")
                    var vehicle := CharacterBody3D.new()
                    vehicle.set_script(PUBLIC_BUS_SCRIPT)
                    vehicle.set("route_mode", mode)
                    vehicle.global_position = points[0]
                    add_child(vehicle)
                    vehicle.set_route(points, 0, 10.0 if mode == "bus" else 8.0, ref, mode, stop_indices)
                    spawned += 1
                if spawned > 0:
                    print("Real OSM transit routes spawned: ", spawned)
                    return
    # Fallback only when the OSM route relations are unavailable.
    var demo_route: Array[Vector3] = [
        Vector3(-64, 0.1, -64), Vector3(0, 0.1, -64),
        Vector3(64, 0.1, -64), Vector3(64, 0.1, 0),
        Vector3(64, 0.1, 64), Vector3(0, 0.1, 64),
        Vector3(-64, 0.1, 64), Vector3(-64, 0.1, 0)
    ]
    var demo_stops: Array[int] = [0, 2, 4, 6]
    for index in demo_stops:
        _create_transit_stop(demo_route[index] + Vector3(5, 0, 0), "ДЕМО", "bus", "Демо-остановка")
    var demo_bus := CharacterBody3D.new()
    demo_bus.set_script(PUBLIC_BUS_SCRIPT)
    demo_bus.global_position = demo_route[0]
    add_child(demo_bus)
    demo_bus.set_route(demo_route, 0, 9.0, "ДЕМО", "bus", demo_stops)

func _create_transit_stop(position: Vector3, ref: String, mode: String, stop_name: String) -> void:
    var stop := Node3D.new()
    stop.position = position
    stop.add_to_group("bus_stops")
    stop.set_meta("route_ref", ref)
    stop.set_meta("route_mode", mode)
    stop.set_meta("stop_name", stop_name)
    var pole := MeshInstance3D.new()
    var pole_mesh := CylinderMesh.new()
    pole_mesh.top_radius = 0.07
    pole_mesh.bottom_radius = 0.07
    pole_mesh.height = 3.0
    pole.mesh = pole_mesh
    pole.position.y = 1.5
    var pole_mat := StandardMaterial3D.new()
    pole_mat.albedo_color = Color(0.25, 0.28, 0.30)
    pole.material_override = pole_mat
    stop.add_child(pole)
    var sign := MeshInstance3D.new()
    var sign_mesh := BoxMesh.new()
    sign_mesh.size = Vector3(0.9, 0.9, 0.12)
    sign.mesh = sign_mesh
    sign.position.y = 2.75
    var sign_mat := StandardMaterial3D.new()
    sign_mat.albedo_color = Color(0.12, 0.42, 0.78) if mode == "bus" else Color(0.78, 0.20, 0.16)
    sign.material_override = sign_mat
    stop.add_child(sign)
    var label := Label3D.new()
    label.text = stop_name + "\n" + ("АВТОБУС " if mode == "bus" else "ТРАМВАЙ ") + ref + "\n50 ₽"
    label.position = Vector3(0, 3.45, 0)
    label.font_size = 28
    label.pixel_size = 0.012
    stop.add_child(label)
    add_child(stop)

func _bus() -> void:
    if player.public_bus != null:
        var bus_to_leave: Node3D = player.public_bus
        player.public_bus = null
        player.global_position = bus_to_leave.global_position + bus_to_leave.global_transform.basis.x * 3.5 + Vector3.UP
        status_label.text = "Ты вышел из общественного транспорта."
        bus_button.text = "ТРАНСПОРТ • 50 ₽"
        return
    if player.vehicle != null:
        status_label.text = "Сначала выйди из личного автомобиля."
        return
    var nearest_stop: Node3D
    var stop_distance := 14.0
    for stop in get_tree().get_nodes_in_group("bus_stops"):
        var distance := player.global_position.distance_to(stop.global_position)
        if distance < stop_distance:
            stop_distance = distance
            nearest_stop = stop
    if nearest_stop == null:
        status_label.text = "Подойди к остановке нужного маршрута."
        return
    var nearest_bus: Node3D
    var bus_distance := 24.0
    var requested_ref := str(nearest_stop.get_meta("route_ref", ""))
    for candidate in get_tree().get_nodes_in_group("public_buses"):
        if not candidate.is_at_stop() or str(candidate.get("route_ref")) != requested_ref:
            continue
        var distance := nearest_stop.global_position.distance_to(candidate.global_position)
        if distance < bus_distance:
            bus_distance = distance
            nearest_bus = candidate
    if nearest_bus == null:
        status_label.text = "На остановке пока нет автобуса. Подожди следующий."
        return
    if money < 50:
        status_label.text = "Проезд стоит 50 ₽. Недостаточно средств."
        return
    money -= 50
    _update_balance()
    player.public_bus = nearest_bus
    player.global_position = nearest_bus.global_position + Vector3(0, 0.4, 0)
    status_label.text = "Билет оплачен: 50 ₽. Маршрут " + requested_ref + ". Ты в пути."
    bus_button.text = "ВЫЙТИ ИЗ ТРАНСПОРТА"

func _update_balance() -> void:
    balance_label.text = "ЕКБ • Город без границ    ₽ %d\nИсследуй город • Свайп справа — обзор" % money
    _save_progress()

func _car() -> void:
    player.toggle_vehicle()
    last_player_position = player.global_position
    if quest_stage == 1 and player.vehicle != null:
        status_label.text = "Отлично! Проедь 100 метров, чтобы завершить задание."

func _refresh_quest_text() -> void:
    if quest_label == null:
        return
    if quest_stage == 0:
        quest_label.text = "ЗАДАНИЕ 1/2 • Купи любой товар в магазине"
    elif quest_stage == 1:
        quest_label.text = "ЗАДАНИЕ 2/2 • Проедь 100 м на машине (%.0f/100 м)" % minf(quest_distance, 100.0)
    else:
        quest_label.text = "ЗАДАНИЯ ВЫПОЛНЕНЫ • Прогресс сохранён"

func _save_progress() -> void:
    var config := ConfigFile.new()
    config.set_value("player", "money", money)
    config.set_value("player", "inventory", inventory)
    config.set_value("quests", "stage", quest_stage)
    config.set_value("quests", "distance", quest_distance)
    var error := config.save("user://savegame.cfg")
    if error != OK:
        push_warning("Could not save game progress: " + str(error))

func _load_progress() -> void:
    var config := ConfigFile.new()
    var error := config.load("user://savegame.cfg")
    if error != OK:
        return
    money = int(config.get_value("player", "money", money))
    inventory = config.get_value("player", "inventory", {})
    quest_stage = int(config.get_value("quests", "stage", 0))
    quest_distance = float(config.get_value("quests", "distance", 0.0))
