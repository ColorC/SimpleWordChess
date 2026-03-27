extends Node
## KeyboardInput — 键盘模式 (#2 Universal)
## 将按键事件转换为 GameAction 并通过 ActionBus 发射

@onready var controller = get_tree().root.get_node("Main")

func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed:
		return

	match event.keycode:
		KEY_H:
			ActionBus.dispatch(ActionBus.Action.TOGGLE_HELP)
			return
		KEY_SPACE:
			ActionBus.dispatch(ActionBus.Action.END_TURN)
			return
		KEY_ENTER, KEY_KP_ENTER:
			ActionBus.dispatch(ActionBus.Action.CONFIRM)
			return
		KEY_ESCAPE:
			ActionBus.dispatch(ActionBus.Action.CANCEL)
			return
		KEY_1:
			ActionBus.dispatch(ActionBus.Action.SELECT_SKILL, {"skill_key": "1"})
			return
		KEY_2:
			ActionBus.dispatch(ActionBus.Action.SELECT_SKILL, {"skill_key": "2"})
			return

	# WASD — 依据当前模式转为 MOVE 或 AIM（相对偏移折算为绝对坐标）
	var mode = controller.get_mode()
	var base = controller.get_player_pos() if mode == controller.Mode.MOVE else controller.skill_cursor

	var delta := Vector2i.ZERO
	match event.keycode:
		KEY_W: delta = Vector2i(0, -1)
		KEY_S: delta = Vector2i(0, 1)
		KEY_A: delta = Vector2i(-1, 0)
		KEY_D: delta = Vector2i(1, 0)
		_: return

	var target = base + delta
	if mode == controller.Mode.MOVE:
		ActionBus.dispatch(ActionBus.Action.MOVE, {"to": target})
	else:
		ActionBus.dispatch(ActionBus.Action.AIM, {"target": target})
