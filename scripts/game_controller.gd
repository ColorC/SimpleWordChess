extends Node
## GameController — 纯执行层
## 不直接处理任何输入。所有操作通过 ActionBus.dispatch() 进来。

const SkillEffect = preload("res://scripts/effects/skill_effect.gd")
const DamageEffect = preload("res://scripts/effects/damage_effect.gd")
const AoeDamageEffect = preload("res://scripts/effects/aoe_damage_effect.gd")
const TeleportEffect = preload("res://scripts/effects/teleport_effect.gd")
const SpawnEffect = preload("res://scripts/effects/spawn_effect.gd")
const LineDamageEffect = preload("res://scripts/effects/line_damage_effect.gd")
const RouletteDeck = preload("res://scripts/deck/roulette_deck.gd")

var grid: GridData
@onready var renderer: GridRenderer3D = $GridRenderer3D

var player_pos := Vector2i(8, 8)

## 回合与时间系统
const MAX_TIME := 5
var current_time := MAX_TIME

enum TurnPhase { PLAYER_TURN, ENEMY_TURN }
var turn_phase: TurnPhase = TurnPhase.PLAYER_TURN
var turn_number := 1

## 技能系统
enum Mode { MOVE, TARGET_SKILL }
var mode: Mode = Mode.MOVE
var skill_cursor := Vector2i.ZERO

class SkillDef:
	var name: String
	var key: String
	var ui_desc: String
	var range_limit: int
	var cost_time: int
	var effects: Array[SkillEffect]
	func _init(n: String, k: String, r: int, ct: int, ud: String, eff: Array[SkillEffect]) -> void:
		name = n; key = k; range_limit = r; cost_time = ct; ui_desc = ud; effects = eff

var deck: RouletteDeck
var current_skill: SkillDef

## UI Labels
var _help_label: Label3D
var _hint_label: Label3D
var _mode_label: Label3D
var _skill_panel_label: Label3D
var _preview_panel_label: Label3D
var _console_label: Label3D
var _turn_label: Label3D
var _time_label: Label3D
var _end_turn_label: Label3D
var _help_visible := false
var _console_lines: Array[String] = []
const MAX_CONSOLE_LINES := 8

## 鼠标高亮预览（移动可达格/瞄准范围）
var _hover_pos := Vector2i(-1, -1)

const HELP_TEXT := """  操 作 帮 助
─────────────
 鼠标/WASD  移动
 点击技能面板  选技能
 1 / 2     选技能
 Enter/左键确认
 Esc/右键   取消
 Space/按钮  结束回合
 H/点击帮助  开关帮助
 > 命令行: move x y
   skill 1/2 | aim x y
   confirm|cancel|end"""


func _ready() -> void:
	var init_skills = [
		SkillDef.new("定时炸弹", "3", 1, 2, "召唤[炸] 3血", 
			[SpawnEffect.new("炸", 3, true)] as Array[SkillEffect]),
		SkillDef.new("穿刺突进", "1", 4, 2, "2伤(直线)+瞬移", 
			[LineDamageEffect.new(2), TeleportEffect.new()] as Array[SkillEffect]),
		SkillDef.new("时空震击", "2", 4, 3, "传送+2伤[周围]", 
			[TeleportEffect.new(), AoeDamageEffect.new(1, 2)] as Array[SkillEffect]),
		SkillDef.new("顺劈", "4", 2, 1, "1伤[周围]", 
			[AoeDamageEffect.new(1, 1)] as Array[SkillEffect]),
		SkillDef.new("精准打击", "5", 4, 1, "3伤(单体)", 
			[DamageEffect.new(3)] as Array[SkillEffect])
	]
	deck = RouletteDeck.new(init_skills)
	current_skill = null

	grid = GridData.new(16, 16)

	for i in range(10):
		var rx = randi() % 16
		var ry = randi() % 16
		if Vector2i(rx, ry) != player_pos:
			grid.get_cell(rx, ry).terrain = "墙"

	grid.place_entity(player_pos.x, player_pos.y, "我", 10)
	grid.place_entity(4, 5, "尸", 5)
	grid.place_entity(12, 10, "尸", 5)
	grid.place_entity(8, 3, "尸", 5)
	grid.place_entity(6, 7, "炸", 3, true)
	grid.place_entity(10, 4, "炸", 3, true)

	renderer.init_grid(grid)
	_create_ui()
	_connect_all()
	_update_turn_display()
	EventBus.log("系统初始化完毕")
	EventBus.turn_changed.emit("玩家", turn_number)


func _connect_all() -> void:
	# EventBus 游戏事件
	EventBus.damage_dealt.connect(_on_damage)
	EventBus.entity_died.connect(_on_death)
	EventBus.explosion.connect(_on_explosion)
	EventBus.log_message.connect(_on_log)
	# ActionBus 操作事件（唯一执行入口）
	ActionBus.action_dispatched.connect(execute)


## ====================================================
## 核心：统一执行方法  execute(action, data)
## 所有 3 种输入模式都通过这里进入游戏逻辑
## ====================================================
func execute(action: ActionBus.Action, data: Dictionary = {}) -> void:
	# 敌人回合：仅允许 TOGGLE_HELP
	if turn_phase == TurnPhase.ENEMY_TURN and action != ActionBus.Action.TOGGLE_HELP:
		return

	match action:
		ActionBus.Action.MOVE:
			var to: Vector2i = data.get("to", Vector2i(-1, -1))
			if to == Vector2i(-1, -1): return
			_try_move_to(to)

		ActionBus.Action.SELECT_SKILL:
			var key: String = data.get("skill_key", "")
			_select_skill_by_key(key)

		ActionBus.Action.AIM:
			var target: Vector2i = data.get("target", skill_cursor)
			_move_cursor_to(target)

		ActionBus.Action.CONFIRM:
			if mode == Mode.TARGET_SKILL:
				_execute_skill()

		ActionBus.Action.CANCEL:
			if mode == Mode.TARGET_SKILL:
				_exit_targeting()

		ActionBus.Action.END_TURN:
			_end_player_turn()

		ActionBus.Action.TOGGLE_HELP:
			_help_visible = not _help_visible
			_help_label.visible = _help_visible


## ====================================================
## 游戏逻辑（内部实现，不受外部直接调用）
## ====================================================

func _consume_time(amount: int) -> void:
	if turn_phase != TurnPhase.PLAYER_TURN: return
	current_time -= amount
	_time_label.text = "< 时间: %d / %d >" % [current_time, MAX_TIME]
	EventBus.log("消耗时间 %d，剩余 %d" % [amount, current_time])
	if current_time <= 0:
		EventBus.log("时间耗尽，回合自动结束")
		_end_player_turn()

func _try_move_to(target: Vector2i) -> void:
	if mode != Mode.MOVE: return
	if target == player_pos: return
	if not grid.get_cell(target.x, target.y): return
	var dist = absi(target.x - player_pos.x) + absi(target.y - player_pos.y)
	if current_time < dist:
		EventBus.log("[错误] 时间不足 (需%d, 剩%d)" % [dist, current_time])
		return
	if grid.move_entity(player_pos.x, player_pos.y, target.x, target.y):
		renderer.update_cell(player_pos.x, player_pos.y)
		player_pos = target
		renderer.update_cell(player_pos.x, player_pos.y)
		_refresh_hover_highlight()
		_consume_time(dist)


func _select_skill_by_key(key: String) -> void:
	var hand = deck.get_hand(2)
	var idx = key.to_int() - 1
	if idx >= 0 and idx < hand.size():
		current_skill = hand[idx]
		_skill_panel_label.text = _build_skill_panel_text()
		_preview_panel_label.text = _build_preview_panel_text()
		_enter_targeting()


func _move_cursor_to(target: Vector2i) -> void:
	if target.x < 0 or target.x >= grid.width or target.y < 0 or target.y >= grid.height:
		return
	var dist = absi(target.x - player_pos.x) + absi(target.y - player_pos.y)
	if dist > current_skill.range_limit: return
	skill_cursor = target
	_update_targeting_highlight()


func _enter_targeting() -> void:
	mode = Mode.TARGET_SKILL
	skill_cursor = player_pos
	_mode_label.text = current_skill.name + " 瞄准"
	_mode_label.modulate = Color(1.0, 0.4, 0.1)
	_update_targeting_highlight()


func _exit_targeting() -> void:
	mode = Mode.MOVE
	current_skill = null
	_skill_panel_label.text = _build_skill_panel_text()
	_preview_panel_label.text = _build_preview_panel_text()
	_mode_label.text = "移动模式"
	_mode_label.modulate = Color(0.1, 0.7, 0.1)
	grid.clear_highlights()
	renderer.refresh_all()


func _execute_skill() -> void:
	if current_time < current_skill.cost_time:
		EventBus.log("[错误] 时间不足 (需%d时, 剩%d)" % [current_skill.cost_time, current_time])
		_exit_targeting()
		return

	var all_valid := true
	for effect in current_skill.effects:
		if not effect.is_valid_target(player_pos, skill_cursor, grid):
			all_valid = false
			break
			
	if not all_valid:
		EventBus.log("[错误] 此目标位置无效，无法释放该技能")
		_exit_targeting()
		return

	EventBus.skill_used.emit(current_skill.name, player_pos, skill_cursor)
	EventBus.log("释放 [%s] → (%d,%d)" % [current_skill.name, skill_cursor.x, skill_cursor.y])
	
	for effect in current_skill.effects:
		effect.execute(player_pos, skill_cursor, grid)

	# 位移特效可能会改变玩家位置，强制同步
	var new_player_pos = grid.find_player()
	if new_player_pos != Vector2i(-1, -1):
		player_pos = new_player_pos

	# 轮盘沉底逻辑
	var hand = deck.get_hand(2)
	var idx = hand.find(current_skill)
	if idx != -1:
		deck.use_card(idx)

	var cost = current_skill.cost_time
	renderer.refresh_all()
	_exit_targeting()
	_consume_time(cost)


func _end_player_turn() -> void:
	if turn_phase != TurnPhase.PLAYER_TURN: return
	if mode == Mode.TARGET_SKILL: _exit_targeting()
	
	_detonate_bombs()
	
	turn_phase = TurnPhase.ENEMY_TURN
	_update_turn_display()
	EventBus.log("── 玩家回合结束 ──")
	await get_tree().process_frame
	_execute_enemy_turn()

func _detonate_bombs() -> void:
	var bombs = grid.find_entities("炸")
	if bombs.size() > 0:
		EventBus.log("回合结束，定时炸弹引爆！")
		for b in bombs:
			grid.damage_cell(b.x, b.y, 999) # 触发炸弹自身的死亡逻辑（产生爆炸效果）
		renderer.refresh_all()


func _execute_enemy_turn() -> void:
	EventBus.turn_changed.emit("敌人", turn_number)
	var enemies = grid.find_entities("尸")
	var p = grid.find_player()
	if p == Vector2i(-1, -1):
		EventBus.log("玩家已死亡！")
		return

	for epos in enemies:
		var dist_to_player = absi(epos.x - p.x) + absi(epos.y - p.y)
		if dist_to_player <= 1:
			grid.damage_cell(p.x, p.y, 2)
			EventBus.log("尸(%d,%d) 攻击了 我！" % [epos.x, epos.y])
			p = grid.find_player()
			if p == Vector2i(-1, -1):
				EventBus.log("玩家已死亡！")
				renderer.refresh_all()
				return
			player_pos = p
			continue
		var dx = signi(p.x - epos.x)
		var dy = signi(p.y - epos.y)
		var moved = false
		if absi(p.x - epos.x) >= absi(p.y - epos.y):
			if dx != 0: moved = grid.move_entity(epos.x, epos.y, epos.x + dx, epos.y)
			if not moved and dy != 0: moved = grid.move_entity(epos.x, epos.y, epos.x, epos.y + dy)
		else:
			if dy != 0: moved = grid.move_entity(epos.x, epos.y, epos.x, epos.y + dy)
			if not moved and dx != 0: moved = grid.move_entity(epos.x, epos.y, epos.x + dx, epos.y)

	renderer.refresh_all()
	turn_number += 1
	turn_phase = TurnPhase.PLAYER_TURN
	player_pos = grid.find_player()
	current_time = MAX_TIME
	_time_label.text = "< 时间: %d / %d >" % [current_time, MAX_TIME]
	_update_turn_display()
	EventBus.turn_changed.emit("玩家", turn_number)
	EventBus.log("── 第 %d 回合 ──" % turn_number)


## ====================================================
## EventBus 响应
## ====================================================

func _on_damage(_target: String, pos: Vector2i, _amount: int, _remaining: int) -> void:
	renderer.update_cell(pos.x, pos.y)


func _on_death(_entity: String, pos: Vector2i) -> void:
	renderer.update_cell(pos.x, pos.y)


func _on_explosion(_source: String, center: Vector2i, radius: int, _damage: int) -> void:
	for dx in range(-radius, radius + 1):
		for dy in range(-radius, radius + 1):
			var tx = center.x + dx; var ty = center.y + dy
			if tx >= 0 and tx < grid.width and ty >= 0 and ty < grid.height:
				renderer.update_cell(tx, ty)


func _on_log(text: String) -> void:
	_console_lines.append(text)
	if _console_lines.size() > MAX_CONSOLE_LINES:
		_console_lines = _console_lines.slice(-MAX_CONSOLE_LINES)
	_console_label.text = "\n".join(_console_lines)


## ====================================================
## 高亮辅助
## ====================================================

func _update_targeting_highlight() -> void:
	grid.clear_highlights()
	for x in range(grid.width):
		for y in range(grid.height):
			var dist = absi(x - player_pos.x) + absi(y - player_pos.y)
			if dist <= current_skill.range_limit and dist > 0:
				grid.get_cell(x, y).highlight = Color(0.4, 0.4, 0.0, 0.3)
	for effect in current_skill.effects:
		for cell in effect.get_highlight_cells(player_pos, skill_cursor, grid):
			var c = grid.get_cell(cell.x, cell.y)
			if c: c.highlight = Color(1.0, 0.5, 0.0, 0.4)

	var cc = grid.get_cell(skill_cursor.x, skill_cursor.y)
	if cc: cc.highlight = Color(1.0, 0.2, 0.0, 0.8)
	renderer.refresh_all()


func _refresh_hover_highlight() -> void:
	## 在移动模式下高亮鼠标悬停格
	grid.clear_highlights()
	if mode == Mode.MOVE and \
		_hover_pos.x >= 0 and _hover_pos.x < grid.width and \
		_hover_pos.y >= 0 and _hover_pos.y < grid.height:
		# 高亮可达的空格
		for x in range(grid.width):
			for y in range(grid.height):
				var c = grid.get_cell(x, y)
				if c and c.entity == "" and c.terrain != "墙":
					var dist = absi(x - player_pos.x) + absi(y - player_pos.y)
					if dist == 1:
						c.highlight = Color(0.0, 0.5, 0.2, 0.3)
		var hc = grid.get_cell(_hover_pos.x, _hover_pos.y)
		if hc: hc.highlight = Color(0.1, 0.9, 0.4, 0.6)
	renderer.refresh_all()


## 获取网格尺寸信息（供 MouseInput 使用）
func get_cell_world_pos(gx: int, gy: int) -> Vector3:
	return renderer.get_cell_world_position(gx, gy)

func get_grid_size() -> Vector2i:
	return Vector2i(grid.width, grid.height)

func get_mode() -> Mode:
	return mode

func get_player_pos() -> Vector2i:
	return player_pos

func get_current_skill_range() -> int:
	return current_skill.range_limit if current_skill else 0

func is_in_skill_range(target: Vector2i) -> bool:
	if not current_skill: return false
	return absi(target.x - player_pos.x) + absi(target.y - player_pos.y) <= current_skill.range_limit

func preview_target(pos: Vector2i, locked: bool) -> void:
	## 纯视觉预览：不修改 skill_cursor，不经过 ActionBus。
	## locked=false: 悬停预览（暗色）
	## locked=true:  第一次点击锁定（亮色，等待二次确认）
	if mode != Mode.TARGET_SKILL: return
	grid.clear_highlights()
	# 射程范围底色
	for x in range(grid.width):
		for y in range(grid.height):
			var dist = absi(x - player_pos.x) + absi(y - player_pos.y)
			if dist <= current_skill.range_limit and dist > 0:
				grid.get_cell(x, y).highlight = Color(0.4, 0.4, 0.0, 0.3)
	# 效果预览
	for effect in current_skill.effects:
		for cell in effect.get_highlight_cells(player_pos, pos, grid):
			var c = grid.get_cell(cell.x, cell.y)
			if c: c.highlight = Color(1.0, 0.5, 0.0, 0.4)

	# 光标：锁定=亮红，悬停=橙
	var cc = grid.get_cell(pos.x, pos.y)
	if cc:
		cc.highlight = Color(1.0, 0.1, 0.0, 0.9) if locked else Color(1.0, 0.5, 0.1, 0.5)
	renderer.refresh_all()

func set_hover(pos: Vector2i) -> void:
	if _hover_pos == pos: return
	_hover_pos = pos
	if mode == Mode.MOVE:
		_refresh_hover_highlight()


## ====================================================
## UI 创建
## ====================================================

func _update_turn_display() -> void:
	match turn_phase:
		TurnPhase.PLAYER_TURN:
			_turn_label.text = "第 %d 回合" % turn_number
			_turn_label.modulate = Color(0.1, 1.0, 0.1)
			_end_turn_label.text = "[Space] 结束回合"
			_end_turn_label.modulate = Color(0.1, 0.8, 0.1)
			_mode_label.text = "移动模式"
			_mode_label.modulate = Color(0.1, 0.7, 0.1)
		TurnPhase.ENEMY_TURN:
			_turn_label.text = "敌人行动中…"
			_turn_label.modulate = Color(1.0, 0.3, 0.3)
			_end_turn_label.text = ""
			_mode_label.text = "等待"
			_mode_label.modulate = Color(0.5, 0.5, 0.5)


func _create_ui() -> void:
	_hint_label = _make_ui_label("[H] 帮助", 28, Color(0.1, 0.7, 0.1))
	_hint_label.position = Vector3(8.5, 0.02, 8.5)

	_mode_label = _make_ui_label("移动模式", 28, Color(0.1, 0.7, 0.1))
	_mode_label.position = Vector3(-8.5, 0.02, 8.5)
	_mode_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

	_turn_label = _make_ui_label("第 1 回合", 32, Color(0.1, 1.0, 0.1))
	_turn_label.position = Vector3(0, 0.02, -9)

	_time_label = _make_ui_label("< 时间: %d / %d >" % [MAX_TIME, MAX_TIME], 36, Color(1.0, 0.8, 0.1))
	_time_label.position = Vector3(0, 0.02, -7.5)

	_end_turn_label = _make_ui_label("[Space] 结束回合", 28, Color(0.1, 0.8, 0.1))
	_end_turn_label.position = Vector3(0, 0.02, 8.5)

	_skill_panel_label = _make_ui_label(_build_skill_panel_text(), 22, Color(0.1, 0.8, 0.1))
	_skill_panel_label.position = Vector3(-11.5, 0.02, -2)
	_skill_panel_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

	_preview_panel_label = _make_ui_label(_build_preview_panel_text(), 18, Color(0.3, 0.5, 0.3))
	_preview_panel_label.position = Vector3(-11.5, 0.02, 1)
	_preview_panel_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

	_help_label = _make_ui_label(HELP_TEXT, 26, Color(0.1, 1.0, 0.1))
	_help_label.position = Vector3(11.5, 0.03, -2)
	_help_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_help_label.visible = false

	_console_label = _make_ui_label("", 20, Color(0.0, 0.6, 0.0))
	_console_label.position = Vector3(11.5, 0.02, 5)
	_console_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_console_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP


func _build_skill_panel_text() -> String:
	var lines := PackedStringArray()
	lines.append("   手 牌 队 列")
	lines.append("─────────────")
	var hand = deck.get_hand(2)
	for i in range(hand.size()):
		var s = hand[i]
		var marker = ">" if s == current_skill else " "
		lines.append("%s [%d] %s (%d时) %s" % [marker, i + 1, s.name, s.cost_time, s.ui_desc])
	return "\n".join(lines)

func _build_preview_panel_text() -> String:
	var lines := PackedStringArray()
	lines.append("   牌 库 预 览")
	lines.append("┈┈┈┈┈┈┈┈┈┈┈┈┈")
	var full = deck.get_hand(5)
	# 忽略前 2 张手牌
	for i in range(2, full.size()):
		var s = full[i]
		lines.append("   - %s (%d时)" % [s.name, s.cost_time])
	return "\n".join(lines)


func _make_ui_label(text: String, fsize: int, color: Color) -> Label3D:
	var l = Label3D.new()
	l.text = text; l.font_size = fsize; l.pixel_size = 0.015; l.outline_size = 0
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED; l.double_sided = false
	l.rotation_degrees.x = -90
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.modulate = color
	$GridRenderer3D.add_child(l)
	return l
