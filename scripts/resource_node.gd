extends StaticBody3D
class_name FrontierResourceNode

@export var resource_type := "wood"
@export var amount := 2
var _taken := false

func _ready() -> void:
	add_to_group("interactable")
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
	add_child(visual)
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.7
	collision.shape = shape
	collision.position.y = 0.55
	add_child(collision)

func get_interaction_prompt() -> String:
	return "PICK UP  •  " + resource_type.to_upper()

func interact() -> void:
	if _taken:
		return
	_taken = true
	GameState.add_item(resource_type, amount)
	queue_free()
