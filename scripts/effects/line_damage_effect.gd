class_name LineDamageEffect
extends "res://scripts/effects/skill_effect.gd"

var amount: int

func _init(dmg: int) -> void:
	amount = dmg

func execute(source_pos: Vector2i, target_pos: Vector2i, grid: GridData) -> void:
	if source_pos == target_pos: return
	var player_pos = grid.find_player()
	var cells = _get_bresenham_line(source_pos, target_pos)
	for cell in cells:
		if cell != player_pos:
			grid.damage_cell(cell.x, cell.y, amount)

func get_highlight_cells(source_pos: Vector2i, target_pos: Vector2i, _grid: GridData) -> Array[Vector2i]:
	if source_pos == target_pos: return []
	return _get_bresenham_line(source_pos, target_pos)

func is_valid_target(source_pos: Vector2i, target_pos: Vector2i, _grid: GridData) -> bool:
	return source_pos != target_pos

func _get_bresenham_line(start: Vector2i, end: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var dx = absi(end.x - start.x)
	var dy = -absi(end.y - start.y)
	var sx = 1 if start.x < end.x else -1
	var sy = 1 if start.y < end.y else -1
	var err = dx + dy
	var x = start.x
	var y = start.y
	while true:
		if Vector2i(x, y) != start:
			cells.append(Vector2i(x, y))
		if x == end.x and y == end.y:
			break
		var e2 = 2 * err
		if e2 >= dy:
			err += dy
			x += sx
		if e2 <= dx:
			err += dx
			y += sy
	return cells
