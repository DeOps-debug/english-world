extends Node3D

var player: CharacterBody3D
var status_label: Label

func _ready() -> void:
	_build_world()
	_build_player()
	_build_hud()

func _build_world() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	ground.mesh = plane
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color("#77a86a")
	ground.material_override = ground_material
	add_child(ground)
	var floor_body := StaticBody3D.new()
	var floor_collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(60, 0.2, 60)
	floor_collision.shape = floor_shape
	floor_collision.position.y = -0.1
	floor_body.add_child(floor_collision)
	add_child(floor_body)

	_add_box(Vector3(0, 1, -8), Vector3(5, 2, 4), Color("#e8c99a"))
	_add_box(Vector3(-8, 1, -3), Vector3(4, 2, 4), Color("#d98e72"))
	_add_box(Vector3(8, 1, -5), Vector3(4, 2, 4), Color("#83a9cf"))
	_add_box(Vector3(0, 0.08, 0), Vector3(3, 0.15, 24), Color("#d7c39b"))

func _add_box(pos: Vector3, dimensions: Vector3, tint: Color) -> void:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = dimensions
	mesh_instance.mesh = box
	mesh_instance.position = pos
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	mesh_instance.material_override = material
	add_child(mesh_instance)

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.position = Vector3(0, 1, 3)
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.45
	capsule.height = 1.8
	body.mesh = capsule
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#f0bd73")
	body.material_override = material
	player.add_child(body)
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.45
	shape.height = 1.8
	collision.shape = shape
	player.add_child(collision)
	add_child(player)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(20, 20)
	panel.custom_minimum_size = Vector2(420, 88)
	layer.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	var heading := Label.new()
	heading.text = "BEGINNER VILLAGE  •  УРОК 1"
	heading.add_theme_font_size_override("font_size", 20)
	column.add_child(heading)
	status_label = Label.new()
	status_label.text = "Hello! — Привет!  Нажми E для первого слова."
	column.add_child(status_label)

func _physics_process(delta: float) -> void:
	if player == null:
		return
	var direction := Vector3.ZERO
	if Input.is_action_pressed("move_forward"):
		direction.z -= 1
	if Input.is_action_pressed("move_back"):
		direction.z += 1
	if Input.is_action_pressed("move_left"):
		direction.x -= 1
	if Input.is_action_pressed("move_right"):
		direction.x += 1
	if direction.length() > 0:
		direction = direction.normalized()
	player.velocity.x = direction.x * 5.0
	player.velocity.z = direction.z * 5.0
	player.velocity.y -= 20.0 * delta
	if player.is_on_floor():
		player.velocity.y = 0
	player.move_and_slide()
	var camera := get_node_or_null("Camera3D") as Camera3D
	if camera != null:
		camera.position = player.position + Vector3(0, 8, 12)
		camera.look_at(player.position, Vector3.UP)
	if Input.is_key_pressed(KEY_E):
		status_label.text = "Welcome! — Добро пожаловать!  Первое задание скоро появится."
