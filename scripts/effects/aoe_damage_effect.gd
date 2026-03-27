class_name AoeDamageEffect
extends "res://scripts/effects/skill_effect.gd"

var radius: int
var amount: int

func _init(rad: int, dmg: int) -> void:
	radius = rad
	amount = dmg

func execute(_source_pos: Vector2i, target_pos: Vector2i, grid: GridData) -> void:
	var player_pos = grid.find_player()
	for dx in range(-radius, radius + 1):
		for dy in range(-radius, radius + 1):
			if absi(dx) + absi(dy) <= radius:
				var tx = target_pos.x + dx; var ty = target_pos.y + dy
				if Vector2i(tx, ty) != player_pos:
					grid.damage_cell(tx, ty, amount)

func get_highlight_cells(_source_pos: Vector2i, target_pos: Vector2i, grid: GridData) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for dx in range(-radius, radius + 1):
		for dy in range(-radius, radius + 1):
			if absi(dx) + absi(dy) <= radius:
				var tx = target_pos.x + dx; var ty = target_pos.y + dy
				if tx >= 0 and tx < grid.width and ty >= 0 and ty < grid.height:
					cells.append(Vector2i(tx, ty))
	return cells
