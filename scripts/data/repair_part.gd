class_name RepairPart
extends Resource
## One part of the lighthouse a storm can damage. Create one .tres per part in data/repairs/;
## the repairs screen lists the damaged ones. A damaged part weakens one Balance stat until it
## is fixed. Damage does not stack: a part is either damaged or not.

@export var id: String = ""
@export var name_key: String = ""
@export var description_key: String = ""
## Where the repairs screen lists it: lowest first.
@export var sort_order: int = 0
## The float property of Balance a damaged part weakens, e.g. beam_range_ratio.
@export var stat: String = ""
## Share the stat loses while the part is damaged: 0.15 is 15% less.
@export var penalty_ratio: float = 0.0
## What fixing it costs.
@export var coin_cost: int = 0
@export var driftwood_cost: int = 0
