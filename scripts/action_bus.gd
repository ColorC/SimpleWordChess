extends Node
## ActionBus — 统一操作总线
## 所有输入源（鼠标/键盘/命令行）都通过 dispatch() 向游戏世界发出同一套动作。
## GameController 监听 action_dispatched 信号并执行。

enum Action {
	MOVE,          # to: Vector2i
	SELECT_SKILL,  # skill_key: String ("1"/"2")
	AIM,           # target: Vector2i
	CONFIRM,       # 确认（释放技能）
	CANCEL,        # 取消（退回移动模式）
	END_TURN,      # 结束玩家回合
	TOGGLE_HELP,   # 切换帮助面板
}

## 每次派发时发出信号，携带动作类型和数据字典
signal action_dispatched(action: Action, data: Dictionary)

func dispatch(action: Action, data: Dictionary = {}) -> void:
	var action_name = Action.keys()[action]
	EventBus.log("[操作] %s %s" % [action_name, str(data) if not data.is_empty() else ""])
	action_dispatched.emit(action, data)
