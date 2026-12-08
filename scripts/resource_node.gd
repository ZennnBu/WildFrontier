extends StaticBody3D
class_name FrontierResourceNode

@export var resource_type := "wood"
@export var amount := 2
var _taken := false
var _visual_root: Node3D
var _glow: OmniLight3D
var _motion_clock := 0.0

func _ready() -> void:
	add_to_group("interactable")
	_visual_root = Node3D.new()
	_visual_root.name = "ResourceVisual"
	add_child(_visual_root)
	var visual := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	match resource_type:
		"wood":
			var trunk := CylinderMesh.new()
			trunk.top_radius = 0.18
			trunk.bottom_radius = 0.25
			trunk.height = 1.3
			visual.mesh = trunk
			visual.position.y = 0.65
			material.albedo_color = Color(0.39, 0.23, 0.12)
		"stone":
			var rock := SphereMesh.new()
			rock.radius = 0.62
			rock.height = 0.9
			visual.mesh = rock
			visual.position.y = 0.42
			material.albedo_color = Color(0.42, 0.45, 0.47)
		"berries":
			var bush := SphereMesh.new()
			bush.radius = 0.62
			bush.height = 0.8
			visual.mesh = bush
			visual.position.y = 0.45
			material.albedo_color = Color(0.16, 0.34, 0.17)
		_:
			var herb := SphereMesh.new()
			herb.radius = 0.45
			visual.mesh = herb
			visual.position.y = 0.35
			material.albedo_color = Color(0.25, 0.52, 0.24)
	visual.material_override = material
	_visual_root.add_child(visual)
	if resource_type in ["berries", "herb"]:
		var accent := StandardMaterial3D.new()
		accent.albedo_color = Color(0.72, 0.12, 0.22) if resource_type == "berries" else Color(0.28, 0.78, 0.32)
		accent.emission_enabled = true
		accent.emission = accent.albedo_color
		accent.emission_energy_multiplier = 0.28
		for i in range(5):
			var fruit := MeshInstance3D.new()
			var fruit_mesh := SphereMesh.new()
			fruit_mesh.radius = 0.11 if resource_type == "berries" else 0.075
			fruit.mesh = fruit_mesh
			var angle := TAU * float(i) / 5.0
			fruit.position = Vector3(cos(angle) * 0.38, 0.55 + sin(angle * 2.0) * 0.12, sin(angle) * 0.38)
			fruit.material_override = accent
			_visual_root.add_child(fruit)
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.7
	collision.shape = shape
	collision.position.y = 0.55
	add_child(collision)

func _process(delta: float) -> void:
	if _taken or not is_instance_valid(_visual_root):
		return
	_motion_clock += delta
	_visual_root.position.y = sin(_motion_clock * 1.8 + global_position.x) * 0.035
	_visual_root.rotation.y += delta * 0.18

func get_interaction_prompt() -> String:
	return "PICK UP  •  " + resource_type.to_upper()

func interact() -> void:
	if _taken:
		return
	_taken = true
	GameState.add_item(resource_type, amount)
	queue_free()
