class_name Follower
extends PartyMember
## A party member who isn't the one you play: walks after the leader, keeping a gap, and
## crouches when the leader crouches. Still talks when you press E next to them.

## The member walked behind (the player, or the follower in front).
var leader: PartyMember
## How far behind the leader to stay.
var gap := 95.0
## Stays where it is instead of following (the chapter 1 wake-up, until you leave the area).
var hold := false
@export var follow_speed := 240.0
## True from when the follower falls behind until the leader stops and the follower is back in
## place. Walking only while "too far" made the follower stop for a frame every time it caught up,
## which restarted the walk on its first frame and flashed the idle (the walk looked cut short).
var _walking := false
var _leader_last_x := 0.0


func _physics_process(delta: float) -> void:
	if hold:
		return
	if leader == null or controllable:
		super(delta)
		return
	var target := clampf(leader.position.x - leader.facing * gap, min_x, max_x)   # never into a small room's end wall or black bars
	var diff := target - position.x
	var lead_crouching := leader.sprite.animation in [&"crouch", &"crouch_idle", &"crouch_walk"]
	var crouch := lead_crouching and sprite.sprite_frames.has_animation(&"crouch")
	var leader_moving := absf(leader.position.x - _leader_last_x) > 0.01
	_leader_last_x = leader.position.x
	if absf(diff) > 14.0:
		_walking = true
	elif absf(diff) < 2.0 and not leader_moving:
		_walking = false
	if _walking:
		var step := minf(absf(diff), follow_speed * (CROUCH_SPEED if crouch else 1.0) * delta)
		# Catch up faster when far behind.
		if absf(diff) > 260.0:
			step = minf(absf(diff), follow_speed * 1.8 * delta)
		if step > 0.0:
			position.x += signf(diff) * step
			face(int(signf(diff)))
		sprite.play(&"crouch_walk" if crouch else &"walk")
	else:
		face(leader.facing)
		if crouch:
			if sprite.animation != &"crouch" and sprite.animation != &"crouch_idle":
				sprite.play(&"crouch")
			elif sprite.animation == &"crouch" and not sprite.is_playing():
				sprite.play(&"crouch_idle")
		else:
			sprite.play(&"idle")


## Puts the follower straight in place behind the leader (after a door).
func snap() -> void:
	if leader:
		position.x = clampf(leader.position.x - leader.facing * gap, min_x, max_x)
		face(leader.facing)
		_leader_last_x = leader.position.x
		_walking = false
