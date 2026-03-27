class_name DamageEffect
extends "res://scripts/effects/skill_effect.gd"

var amount: int

func _init(dmg: int) -> void:
	amount = dmg

func execute(_source_pos: Vector2i, target_pos: Vector2i, grid: GridData) -> void:
	if target_pos != grid.find_player():
		grid.damage_cell(target_pos.x, target_pos.y, amount)

func get_highlight_cells(_source_pos: Vector2i, target_pos: Vector2i, _grid: GridData) -> Array[Vector2i]:
	return [target_pos]
