class_name TeleportEffect
extends "res://scripts/effects/skill_effect.gd"
## 将释放者传送到目标位置

func execute(source_pos: Vector2i, target_pos: Vector2i, grid: GridData) -> void:
	var c = grid.get_cell(target_pos.x, target_pos.y)
	if c and c.terrain != "墙" and c.entity == "":
		grid.move_entity(source_pos.x, source_pos.y, target_pos.x, target_pos.y)

func get_highlight_cells(_source_pos: Vector2i, target_pos: Vector2i, _grid: GridData) -> Array[Vector2i]:
	return [target_pos]

func is_valid_target(_source_pos: Vector2i, target_pos: Vector2i, grid: GridData) -> bool:
	var c = grid.get_cell(target_pos.x, target_pos.y)
	return c != null and c.terrain != "墙" and c.entity == ""
