class_name TransportTrip
extends RefCounted
## One request. A stage warp needs no local area or target definition.

var stage: PackedScene
var area_id: StringName
var target_id: StringName
var animate := false
var use_cover := true

# The coordinator revalidates these identities before committing the trip.
var area: WeakRef
var definition: WeakRef
var source: WeakRef
