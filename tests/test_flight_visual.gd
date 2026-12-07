extends SceneTree

var checks: int = 0
var failures: int = 0

func _init() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + description)

func _feather_direction(wing: Node3D) -> Vector3:
	for child: Node in wing.get_children():
		if child is MeshInstance3D and child.mesh is ArrayMesh:
			return child.transform.basis.x.normalized()
	return Vector3.ZERO

func run() -> void:
	var rig: WingRig = WingRig.new()
	root.add_child(rig)
	check(rig.feather_count == 24, "two wings expose twelve feathers each")
	check(not rig.visible and rig.deploy == 0.0, "wings start folded and hidden")
	check(rig.right_wing != null and rig.left_wing != null, "both wing roots exist")
	check(rig.position.y > 1.0 and rig.position.z < 0.0, "wings anchor at the upper back")
	var right_direction: Vector3 = _feather_direction(rig.right_wing)
	var left_direction: Vector3 = _feather_direction(rig.left_wing)
	check(right_direction.x > 0.0 and right_direction.z < 0.0, "right feathers extend outward and back")
	check(left_direction.x < 0.0 and left_direction.z < 0.0, "left feathers mirror outward and back")
	rig.set_state(FlightComponent.State.TAKEOFF)
	check(rig.visible and rig.deploy >= 0.28, "takeoff reveals the wings immediately")
	rig.tick(0.2, FlightComponent.State.TAKEOFF)
	check(rig.deploy > 0.9 and rig.right_wing.scale.x > 0.9, "takeoff unfolds the wingspan")
	var flap_before: float = rig.right_wing.rotation.z
	rig.tick(0.08, FlightComponent.State.TAKEOFF)
	check(absf(rig.right_wing.rotation.z - flap_before) > 0.01, "takeoff beats the wings")
	rig.set_state(FlightComponent.State.GLIDE)
	rig.tick(0.05, FlightComponent.State.GLIDE)
	check(absf(rig.right_wing.rotation.y) < 0.1, "gliding keeps the wings spread")
	check(absf(rig.right_wing.rotation.z) < 0.12, "gliding uses a restrained flap")
	rig.set_state(FlightComponent.State.DIVE)
	rig.tick(0.05, FlightComponent.State.DIVE)
	check(rig.right_wing.rotation.y > 0.35 and rig.left_wing.rotation.y < -0.35, "diving sweeps both wings back")
	rig.set_state(FlightComponent.State.AIR)
	rig.tick(0.2, FlightComponent.State.AIR)
	check(not rig.visible and rig.deploy == 0.0, "closing the glider folds and hides the wings")

	check(FlightCamera.offset_for(FlightComponent.State.GROUND) == Vector3(12, 17, 19), "ground camera keeps its original offset")
	check(FlightCamera.offset_for(FlightComponent.State.GLIDE).z > FlightCamera.offset_for(FlightComponent.State.GROUND).z, "glide camera pulls farther back")
	check(FlightCamera.offset_for(FlightComponent.State.DIVE).y < FlightCamera.offset_for(FlightComponent.State.GLIDE).y, "dive camera drops closer to the body")
	check(FlightCamera.fov_for(FlightComponent.State.DIVE) > FlightCamera.fov_for(FlightComponent.State.GLIDE), "dive widens the field of view")
	check(FlightCamera.fov_for(FlightComponent.State.GLIDE) > FlightCamera.fov_for(FlightComponent.State.GROUND), "flight widens the field of view")
	check(FlightCamera.look_ahead_for(FlightComponent.State.GLIDE) > 0.0, "flight looks ahead of the player")

	print("FLIGHT VISUAL TESTS: %d checks, %d failures" % [checks, failures])
	rig.queue_free()
	await process_frame
	quit(1 if failures else 0)
