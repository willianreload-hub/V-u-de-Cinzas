class_name FlightCamera
extends RefCounted

const GROUND_OFFSET: Vector3 = Vector3(12, 17, 19)
const AIR_OFFSET: Vector3 = Vector3(11.5, 15.5, 22)
const TAKEOFF_OFFSET: Vector3 = Vector3(11, 14, 24)
const GLIDE_OFFSET: Vector3 = Vector3(10, 12, 26)
const DIVE_OFFSET: Vector3 = Vector3(8.5, 8.5, 21)

static func offset_for(state: int) -> Vector3:
	match state:
		FlightComponent.State.AIR:
			return AIR_OFFSET
		FlightComponent.State.TAKEOFF:
			return TAKEOFF_OFFSET
		FlightComponent.State.GLIDE:
			return GLIDE_OFFSET
		FlightComponent.State.DIVE:
			return DIVE_OFFSET
		_:
			return GROUND_OFFSET

static func fov_for(state: int) -> float:
	match state:
		FlightComponent.State.AIR:
			return 52.0
		FlightComponent.State.TAKEOFF:
			return 56.0
		FlightComponent.State.GLIDE:
			return 57.0
		FlightComponent.State.DIVE:
			return 64.0
		_:
			return 48.0

static func look_ahead_for(state: int) -> float:
	match state:
		FlightComponent.State.AIR:
			return 1.5
		FlightComponent.State.TAKEOFF:
			return 1.5
		FlightComponent.State.GLIDE:
			return 3.0
		FlightComponent.State.DIVE:
			return 4.0
		_:
			return 0.0
