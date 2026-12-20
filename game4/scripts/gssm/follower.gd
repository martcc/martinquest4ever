class_name Follower
extends PartyMember
## A party member who isn't the one you play: walks after the leader, keeping a gap, and
## crouches when the leader crouches. Still talks when you press E next to them.

## The member walked behind (the player, or the follower in front).
var leader: PartyMember
## How far behind the leader to stay.
var gap := 95.0
@export var follow_speed := 240.0


func _physics_process(delta: float) -> void:
	if leader == null or controllable:
		super(delta)
		return
	var target := leader.position.x - leader.facing * gap
	var diff := target - position.x
	var lead_crouching := leader.sprite.animation in [&"crouch", &"crouch_idle", &"crouch_walk"]
	var crouch := lead_crouching and sprite.sprite_frames.has_animation(&"crouch")
	if absf(diff) > 14.0:
		var step := minf(absf(diff), follow_speed * (CROUCH_SPEED if crouch else 1.0) * delta)
		# Catch up faster when far behind.
		if absf(diff) > 260.0:
			step = minf(absf(diff), follow_speed * 1.8 * delta)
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
		position.x = leader.position.x - leader.facing * gap
		face(leader.facing)
