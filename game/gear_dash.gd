extends RefCounted
## Horizontal-only dash state. The caller owns input edges, world collision, gravity, damage
## and rendering. World coordinates are never changed here.
const DISTANCE := 156.0
const COOLDOWN := 4.0
const DOUBLE_TAP_WINDOW := 0.26
const DURATION := 0.22
const SPEED := DISTANCE / DURATION
# Vector2 positions in this world are floats; don't confuse subpixel noise with a wall.
const CONTACT_EPS := 0.001

var _tap_dir := 0
var _tap_time := 0.0
var _ready_at := 0.0
var _dir := 0
var _remaining := 0.0
var _speed := SPEED

## Call once per fresh direction press, never on a held key/touch, key echo or axis poll.
## now is monotonic GAME time, in seconds; pauses don't recharge the dash.
## The first press doesn't consume gameplay input: walk normally on the same tick.
func press(direction: int, now: float, allowed: bool, cooldown: float=COOLDOWN, transformed:=false) -> bool:
	if not allowed or direction not in [-1, 1] or not is_finite(now) or now < 0.0 or active() or now < _ready_at:
		clear_taps()
		return false
	var gap := now - _tap_time
	if _tap_dir == direction and gap >= 0.0 and gap <= DOUBLE_TAP_WINDOW + 0.0000001:
		clear_taps()
		_dir = direction
		_remaining = DISTANCE
		_speed = DISTANCE/.17 if transformed else SPEED
		_ready_at = now + cooldown
		return true
	_tap_dir = direction
	_tap_time = now
	return false

func active() -> bool:
	return _dir != 0

## Feed this signed horizontal delta INTO the original mover, instead of its walking delta.
## The caller can draw its trail between the before/after positions resolved by the mover.
func request_dx(dt: float) -> float:
	if not active() or not is_finite(dt) or dt <= 0.0:
		return 0.0
	return _dir * minf(_speed * dt, _remaining)

## Call ONCE per resolved move. A partially or fully blocked step ends the dash on contact;
## no remaining distance is stored up to teleport the hero later. Gravity/stun take precedence.
func finish_step(requested_dx: float, actual_dx: float) -> void:
	if not active() or requested_dx == 0.0:
		return
	if not is_finite(requested_dx) or not is_finite(actual_dx):
		cancel()
		return
	var requested := requested_dx * _dir
	if requested <= 0.0 or actual_dx * _dir + CONTACT_EPS < requested:
		cancel()
		return
	_remaining -= requested
	if _remaining <= 0.000001:
		cancel()

func cooldown_left(now: float) -> float:
	return maxf(0.0, _ready_at - now)

func clear_taps() -> void:
	_tap_dir = 0

## End an active dash on a stun, stage boundary, etc.; keep the cooldown.
func cancel() -> void:
	clear_taps()
	_dir = 0
	_remaining = 0.0

## Only a new run should immediately refresh a spent dash.
func reset() -> void:
	cancel()
	_ready_at = 0.0
