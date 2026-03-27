class_name SkillEffect
extends RefCounted
## 技能效果基类

## 执行该效果。
## source_pos: 释放者所在网格实体位置
## target_pos: 瞄准选取的位置
## grid: 对此网格数据进行操作
func execute(_source_pos: Vector2i, _target_pos: Vector2i, _grid: GridData) -> void:
	pass

## 获取该效果会影响的网格坐标（用于瞄准高亮提示）
func get_highlight_cells(_source_pos: Vector2i, _target_pos: Vector2i, _grid: GridData) -> Array[Vector2i]:
	return []

## 判断该效果在此目标上是否合法可执行
func is_valid_target(_source_pos: Vector2i, _target_pos: Vector2i, _grid: GridData) -> bool:
	return true
