extends Resource
## Provisional tuning, in world pixels and seconds. Overridable on the scene/resource.
@export_range(0.0, 1000.0) var damage_per_tick := 12.0
@export_range(0.05, 10.0) var tick_seconds := 0.6
@export_range(0.0, 200.0) var rise_height := 20.0
@export_range(0.05, 120.0) var rise_seconds := 4.0
@export_range(0.05, 10.0) var island_warning := 0.7
@export_range(0.05, 10.0) var island_sink_seconds := 0.7
@export_range(0.05, 30.0) var island_hold_seconds := 1.2
@export_range(0.05, 10.0) var island_return_seconds := 0.8
@export_range(0.0, 200.0) var sink_depth := 58.0
