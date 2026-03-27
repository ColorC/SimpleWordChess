extends Node
## MouseInput — 鼠标模式 (#1 Human)
##
## 严格分层：
##   悬停 / 第一次点击 → 调用 controller.preview_target() (纯 View，不经过 ActionBus)
##   第二次点击同格   → 派发 AIM + CONFIRM (数据层操作，走 ActionBus)

@onready var camera: Camera3D = get_tree().root.get_node("Main/Camera3D")
@onready var controller = get_tree().root.get_node("Main")

const CELL_SIZE := 1.0
const GRID_W := 16
const GRID_H := 16
const GRID_ORIGIN_X := -GRID_W / 2.0
const GRID_ORIGIN_Z := -GRID_H / 2.0

const SKILL_PANEL_X_MIN := -13.5
const SKILL_PANEL_X_MAX := -9.5
const SKILL_PANEL_Z_MIN := -4.5
const SKILL_PANEL_Z_MAX :=  1.5

const END_TURN_X_MIN := -4.0
const END_TURN_X_MAX :=  4.0
const END_TURN_Z_MIN :=  8.0
const END_TURN_Z_MAX :=  9.5

const HELP_X_MIN :=  6.5
const HELP_X_MAX := 10.5
const HELP_Z_MIN :=  7.5
const HELP_Z_MAX :=  9.5

## 锁定格（-1,-1 = 未锁定）
var _aim_locked := Vector2i(-1, -1)


func _ready() -> void:
	# 确认/取消/移动/换技能时重置锁定
	ActionBus.action_dispatched.connect(_on_action)


func _on_action(action: ActionBus.Action, _data: Dictionary) -> void:
	match action:
		ActionBus.Action.CONFIRM, ActionBus.Action.CANCEL, \
		ActionBus.Action.END_TURN, ActionBus.Action.MOVE:
			_aim_locked = Vector2i(-1, -1)
		ActionBus.Action.SELECT_SKILL:
			_aim_locked = Vector2i(-1, -1)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var wp = _ray_to_ground(event.position)
		if wp == null: return
		var gp = _world_to_grid(wp)
		controller.set_hover(gp)  # 移动模式可达高亮
		# 瞄准模式：悬停直接调 preview_target（纯显示，不走 ActionBus）
		if controller.get_mode() == controller.Mode.TARGET_SKILL:
			if _is_valid_grid(gp):
				controller.preview_target(gp, false)
		return

	if not (event is InputEventMouseButton and event.pressed):
		return

	var wp = _ray_to_ground(event.position)
	if wp == null: return

	match event.button_index:
		MOUSE_BUTTON_LEFT:
			_handle_left_click(wp)
		MOUSE_BUTTON_RIGHT:
			_aim_locked = Vector2i(-1, -1)
			ActionBus.dispatch(ActionBus.Action.CANCEL)


func _handle_left_click(world_pos: Vector3) -> void:
	# 1. 帮助按钮
	if _in_rect(world_pos, HELP_X_MIN, HELP_X_MAX, HELP_Z_MIN, HELP_Z_MAX):
		ActionBus.dispatch(ActionBus.Action.TOGGLE_HELP)
		return

	# 2. 结束回合按钮
	if _in_rect(world_pos, END_TURN_X_MIN, END_TURN_X_MAX, END_TURN_Z_MIN, END_TURN_Z_MAX):
		ActionBus.dispatch(ActionBus.Action.END_TURN)
		return

	# 3. 技能面板
	if _in_rect(world_pos, SKILL_PANEL_X_MIN, SKILL_PANEL_X_MAX, SKILL_PANEL_Z_MIN, SKILL_PANEL_Z_MAX):
		var rel_z = (world_pos.z - SKILL_PANEL_Z_MIN) / (SKILL_PANEL_Z_MAX - SKILL_PANEL_Z_MIN)
		var skill_idx = int(clamp(floor(rel_z * 2.0), 0, 1))
		ActionBus.dispatch(ActionBus.Action.SELECT_SKILL, {"skill_key": str(skill_idx + 1)})
		return

	# 4. 网格区域
	var gp = _world_to_grid(world_pos)
	if not _is_valid_grid(gp): return

	var mode = controller.get_mode()
	if mode == controller.Mode.MOVE:
		ActionBus.dispatch(ActionBus.Action.MOVE, {"to": gp})
		return

	# === 瞄准模式：两步确认 ===
	if _aim_locked == gp:
		# 第二次点击同格 → 数据层操作（AIM 写入 skill_cursor，然后 CONFIRM）
		_aim_locked = Vector2i(-1, -1)
		ActionBus.dispatch(ActionBus.Action.AIM, {"target": gp})
		ActionBus.dispatch(ActionBus.Action.CONFIRM)
	else:
		# 第一次点击 → 仅视觉锁定，不写数据
		_aim_locked = gp
		controller.preview_target(gp, true)  # 纯显示，locked=true 变亮红


func _ray_to_ground(screen_pos: Vector2) -> Vector3:
	if camera == null: return Vector3.ZERO
	var origin = camera.project_ray_origin(screen_pos)
	var direction = camera.project_ray_normal(screen_pos)
	if abs(direction.y) < 0.0001: return Vector3.ZERO
	var t = -origin.y / direction.y
	return origin + direction * t


func _world_to_grid(world_pos: Vector3) -> Vector2i:
	var gx = int(floor(world_pos.x - GRID_ORIGIN_X + 0.5))
	var gy = int(floor(world_pos.z - GRID_ORIGIN_Z + 0.5))
	return Vector2i(gx, gy)


func _is_valid_grid(gp: Vector2i) -> bool:
	return gp.x >= 0 and gp.x < GRID_W and gp.y >= 0 and gp.y < GRID_H


func _in_rect(pos: Vector3, xmin: float, xmax: float, zmin: float, zmax: float) -> bool:
	return pos.x >= xmin and pos.x <= xmax and pos.z >= zmin and pos.z <= zmax
