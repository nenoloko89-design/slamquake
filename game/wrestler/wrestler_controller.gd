class_name WrestlerController
extends RefCounted
## Produces one frame of intent for a Wrestler. Subclasses fill these in update().

var move := Vector3.ZERO      ## desired world-space direction, length 0..1
var run_held := false
var block_held := false
var block_pressed := false    ## one-shot used for timed parry/reversal input
var punch := false            ## one-shot (this frame)
var kick := false
var grapple := false
var taunt := false
var pin := false             ## one-shot, separate from block/parry
var mash := false             ## any button this frame (getting up, escapes)


func update(_w: Wrestler, _delta: float) -> void:
	pass


## Let go of everything. Called at the final bell: nothing updates the controller after
## that, so whatever was held must not stay held.
func release() -> void:
	move = Vector3.ZERO
	run_held = false
	block_held = false
	clear_one_shots()


func clear_one_shots() -> void:
	punch = false
	kick = false
	grapple = false
	taunt = false
	pin = false
	mash = false
	block_pressed = false
