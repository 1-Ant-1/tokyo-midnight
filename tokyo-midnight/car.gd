
extends RigidBody3D

# -------------------------
# PERFORMANCE
# -------------------------

const ENGINE_FORCE := 22000.0
const REVERSE_FORCE := 18000.0

const MAX_SPEED := 55.0
const BOOST_MAX_SPEED := 85.0

# Much stronger steering
const STEER_TORQUE := 18000.0
const DRIFT_TORQUE := 30000.0

# -------------------------
# BOOST
# -------------------------

const BOOST_MULTIPLIER := 3.5
const BOOST_DRAIN := 25.0
const BOOST_RECHARGE := 18.0

# -------------------------
# HANDLING
# -------------------------

const NORMAL_GRIP := 0.22
const DRIFT_GRIP := 0.025

const BRAKE_DAMP := 10.0
const NORMAL_DAMP := 0.15

const DRIFT_SIDE_FORCE := 7000.0

# -------------------------
# VARIABLES
# -------------------------

var current_speed := 0.0
var boost_amount := 100.0

var is_drifting := false
var is_boosting := false


func _ready() -> void:
	can_sleep = false
	linear_damp = NORMAL_DAMP
	angular_damp = 1.0


func _physics_process(delta: float) -> void:

	var forward := -global_transform.basis.z
	var right := global_transform.basis.x

	var forward_speed := linear_velocity.dot(forward)
	var sideways_speed := linear_velocity.dot(right)

	# INPUT
	var accelerate := Input.is_action_pressed("accelerate")
	var reverse := Input.is_action_pressed("reverse")
	var brake := Input.is_action_pressed("brake")

	var steering := Input.get_axis(
		"steer_right",
		"steer_left"
	)

	# DRIFT
	is_drifting = (
		brake
		and accelerate
		and absf(steering) > 0.1
	)

	# BOOST
	is_boosting = (
		Input.is_action_pressed("boost")
		and accelerate
		and boost_amount > 0.0
	)

	# -------------------------
	# ACCELERATION
	# -------------------------

	if accelerate:

		var force := ENGINE_FORCE
		var speed_limit := MAX_SPEED

		if is_boosting:
			force *= BOOST_MULTIPLIER
			speed_limit = BOOST_MAX_SPEED

		if forward_speed < speed_limit:
			apply_central_force(forward * force)

	# -------------------------
	# REVERSE
	# -------------------------

	if reverse and forward_speed > -MAX_SPEED * 0.4:
		apply_central_force(-forward * REVERSE_FORCE)

	# -------------------------
	# STEERING
	# -------------------------

	if absf(forward_speed) > 1.0:

		var steering_strength := STEER_TORQUE

		if is_drifting:
			steering_strength = DRIFT_TORQUE

		var reverse_direction := 1.0

		if forward_speed < 0.0:
			reverse_direction = -1.0

		apply_torque(
			Vector3.UP
			* steering
			* steering_strength
			* reverse_direction
		)

	# -------------------------
	# BRAKING
	# -------------------------

	if brake and not is_drifting:
		linear_damp = BRAKE_DAMP
	else:
		linear_damp = NORMAL_DAMP

	# -------------------------
	# DRIFT CONTROL
	# -------------------------

	if is_drifting:

		# Allow the car to slide sideways
		apply_central_force(
			right * steering * DRIFT_SIDE_FORCE
		)

		# Keep the drift angle controllable
		var drift_forward := forward * forward_speed
		var drift_sideways := right * sideways_speed

		linear_velocity = (
			drift_forward
			+ drift_sideways * 0.985
			+ Vector3.UP * linear_velocity.y
		)

	else:

		# Gradually restore grip
		var sideways_velocity := right * sideways_speed
		linear_velocity -= sideways_velocity * NORMAL_GRIP

	# -------------------------
	# BOOST METER
	# -------------------------

	if is_boosting:
		boost_amount = maxf(
			0.0,
			boost_amount - BOOST_DRAIN * delta
		)
	else:
		boost_amount = minf(
			100.0,
			boost_amount + BOOST_RECHARGE * delta
		)

	# -------------------------
	# SPEED
	# -------------------------

	current_speed = linear_velocity.length()
