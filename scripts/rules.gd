extends RefCounted

# Shared authoritative rules for the dedicated server and online clients.
const ARENA_RECT = Rect2(36.0, 96.0, 1208.0, 560.0)
const PLAYER_SPEED := 270.0
const PLAYER_RADIUS := 18.0
const OUTBOUND_SPEED := 650.0
const RETURN_SPEED := 720.0
const MAX_BOOMERANG_DISTANCE := 430.0
const BOOMERANG_RADIUS := 13.0
const TARGET_RADIUS := 18.0
const SNAPSHOT_RATE := 20.0

const TARGET_LAYOUT = [
	Vector2(0.16, 0.22),
	Vector2(0.50, 0.16),
	Vector2(0.84, 0.24),
	Vector2(0.20, 0.74),
	Vector2(0.50, 0.58),
	Vector2(0.80, 0.76),
	Vector2(0.34, 0.42),
	Vector2(0.66, 0.40),
]
const TARGET_COLORS = [
	Color(1.0, 0.42, 0.48, 1.0),
	Color(0.65, 0.55, 1.0, 1.0),
	Color(0.35, 0.85, 0.65, 1.0),
	Color(1.0, 0.68, 0.25, 1.0),
]
const PLAYER_COLORS = [
	Color(0.25, 0.82, 0.92, 1.0),
	Color(1.0, 0.42, 0.48, 1.0),
	Color(0.65, 0.55, 1.0, 1.0),
	Color(0.35, 0.85, 0.65, 1.0),
	Color(1.0, 0.68, 0.25, 1.0),
	Color(0.95, 0.85, 0.30, 1.0),
]


static func clamp_to_arena(point: Vector2, radius: float) -> Vector2:
	var minimum := ARENA_RECT.position + Vector2(radius, radius)
	var maximum := ARENA_RECT.end - Vector2(radius, radius)
	return Vector2(
		clampf(point.x, minimum.x, maximum.x),
		clampf(point.y, minimum.y, maximum.y)
	)


static func segment_hits_circle(start: Vector2, end: Vector2, center: Vector2, radius: float) -> bool:
	var segment := end - start
	var length_squared := segment.length_squared()
	var amount := 0.0
	if length_squared > 0.0001:
		amount = clampf((center - start).dot(segment) / length_squared, 0.0, 1.0)
	var closest := start + segment * amount
	return closest.distance_to(center) <= radius
