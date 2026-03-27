class_name SpawnEffect
extends "res://scripts/effects/skill_effect.gd"

var entity_name: String
var max_hp: int
var is_bomb: bool

func _init(ent: String, hp: int, bomb: bool = false) -> void:
	entity_name = ent
	max_hp = hp
	is_bomb = bomb

func execute(_source_pos: Vector2i, target_pos: Vector2i, grid: GridData) -> void:
	var c = grid.get_cell(target_pos.x, target_pos.y)
	if c and c.terrain != "墙" and c.entity == "":
		grid.place_entity(target_pos.x, target_pos.y, entity_name, max_hp, is_bomb)

func get_highlight_cells(_source_pos: Vector2i, target_pos: Vector2i, _grid: GridData) -> Array[Vector2i]:
	return [target_pos]

func is_valid_target(_source_pos: Vector2i, target_pos: Vector2i, grid: GridData) -> bool:
	var c = grid.get_cell(target_pos.x, target_pos.y)
	return c != null and c.terrain != "墙" and c.entity == ""
