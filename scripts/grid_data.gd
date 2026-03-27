class_name GridData
extends RefCounted

var width: int
var height: int
var cells: Array = []

class Cell:
	var terrain: String = "·"
	var entity: String = ""
	var hp: int = 0
	var max_hp: int = 0
	var is_bomb: bool = false       # 炸弹标记
	var highlight: Color = Color.TRANSPARENT

func _init(w: int, h: int) -> void:
	width = w
	height = h
	cells.resize(w)
	for x in range(w):
		cells[x] = []
		cells[x].resize(h)
		for y in range(h):
			cells[x][y] = Cell.new()

func get_cell(x: int, y: int) -> Cell:
	if x < 0 or x >= width or y < 0 or y >= height:
		return null
	return cells[x][y]

func place_entity(x: int, y: int, char: String, health: int, bomb := false) -> void:
	var c = get_cell(x, y)
	if c:
		c.entity = char
		c.hp = health
		c.max_hp = health
		c.is_bomb = bomb

func move_entity(from_x: int, from_y: int, to_x: int, to_y: int) -> bool:
	var fc = get_cell(from_x, from_y)
	var tc = get_cell(to_x, to_y)
	if not fc or not tc: return false
	if fc.entity == "": return false
	if tc.entity != "" or tc.terrain == "墙": return false

	tc.entity = fc.entity
	tc.hp = fc.hp
	tc.max_hp = fc.max_hp
	tc.is_bomb = fc.is_bomb
	fc.entity = ""
	fc.hp = 0
	fc.max_hp = 0
	fc.is_bomb = false

	EventBus.entity_moved.emit(tc.entity, Vector2i(from_x, from_y), Vector2i(to_x, to_y))
	return true

func damage_cell(x: int, y: int, amount: int) -> int:
	var c = get_cell(x, y)
	if not c or c.entity == "": return 0
	var actual = mini(amount, c.hp)
	c.hp -= actual
	var entity_name = c.entity
	var was_bomb = c.is_bomb

	EventBus.damage_dealt.emit(entity_name, Vector2i(x, y), actual, c.hp)

	if c.hp <= 0:
		EventBus.entity_died.emit(entity_name, Vector2i(x, y))
		c.entity = ""
		c.hp = 0
		c.max_hp = 0
		# 炸弹死亡触发爆炸
		if was_bomb:
			c.is_bomb = false
			_trigger_explosion(x, y)
	return actual

func _trigger_explosion(cx: int, cy: int) -> void:
	var radius := 1
	var dmg := 2
	EventBus.explosion.emit("炸", Vector2i(cx, cy), radius, dmg)
	EventBus.log("炸弹在(%d,%d)爆炸！范围%d 伤害%d" % [cx, cy, radius, dmg])
	# 对周围格子造成伤害（十字+对角 = 3x3）
	for dx in range(-radius, radius + 1):
		for dy in range(-radius, radius + 1):
			if dx == 0 and dy == 0: continue
			var tx = cx + dx
			var ty = cy + dy
			damage_cell(tx, ty, dmg)

func aoe_damage(cx: int, cy: int, radius: int, amount: int) -> int:
	## 范围伤害（十字形），返回总伤害
	var total := 0
	for dx in range(-radius, radius + 1):
		for dy in range(-radius, radius + 1):
			var dist = absi(dx) + absi(dy)
			if dist <= radius and dist > 0:
				total += damage_cell(cx + dx, cy + dy, amount)
	return total

func clear_highlights() -> void:
	for x in range(width):
		for y in range(height):
			cells[x][y].highlight = Color.TRANSPARENT

func find_entities(char: String) -> Array[Vector2i]:
	## 返回所有匹配实体的坐标列表
	var result: Array[Vector2i] = []
	for x in range(width):
		for y in range(height):
			if cells[x][y].entity == char:
				result.append(Vector2i(x, y))
	return result

func find_player() -> Vector2i:
	var found = find_entities("我")
	if found.size() > 0: return found[0]
	return Vector2i(-1, -1)

