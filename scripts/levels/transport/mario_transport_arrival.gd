class_name MarioTransportArrival
extends "res://scripts/levels/transport/transport_arrival.gd"
## Game-specific presentation and enemy activation for an area transfer.

var through_pipe := false
var skip_passed_enemies := false
var state: PlayerTransportState
var endpoint: AreaEndpoint


func _init() -> void:
	control_lock_ticks = BasePlayer.ARRIVAL_CONTROL_TICKS
