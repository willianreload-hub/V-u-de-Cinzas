class_name MovementComponent
extends Node

var jump_gravity: float = 22.0
var glide_gravity: float = 3.5
var glide_fall_speed: float = 1.8
var dive_gravity: float = 16.0
var dive_fall_speed: float = 10.0
var ground_acceleration: float = 25.0
var air_acceleration: float = 10.0

func move_body(body: CharacterBody3D, direction: Vector3, speed: float, delta: float, glide: bool = false, dive: bool = false) -> void:
	var acceleration: float = ground_acceleration if body.is_on_floor() else air_acceleration
	body.velocity.x = move_toward(body.velocity.x, direction.x * speed, acceleration * delta)
	body.velocity.z = move_toward(body.velocity.z, direction.z * speed, acceleration * delta)
	if not body.is_on_floor():
		if glide:
			var gravity: float = dive_gravity if dive else glide_gravity
			var fall_speed: float = dive_fall_speed if dive else glide_fall_speed
			body.velocity.y = maxf(body.velocity.y - gravity * delta, -fall_speed)
		else:
			body.velocity.y -= jump_gravity * delta
	elif body.velocity.y <= 0.0:
		body.velocity.y = 0.0
	body.move_and_slide()
