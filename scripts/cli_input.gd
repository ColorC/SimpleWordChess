extends Node
## CliInput — Agentic 命令行模式 (#3 Agentic)
## 监听游戏内控制台输入（通过 EventBus.cli_command 信号），
## 以及引擎进程的 stdin（--cli 启动参数时启用）。
## 将文本命令解析为 GameAction 并通过 ActionBus.dispatch() 执行。
##
## 支持的命令：
##   move <x> <y>        → MOVE
##   skill <key>         → SELECT_SKILL
##   aim <x> <y>         → AIM
##   confirm             → CONFIRM
##   cancel              → CANCEL
##   end                 → END_TURN
##   help                → TOGGLE_HELP

func _ready() -> void:
	EventBus.cli_command.connect(parse_command)


func parse_command(raw: String) -> void:
	var parts = raw.strip_edges().split(" ", false)
	if parts.is_empty(): return
	var cmd = parts[0].to_lower()

	match cmd:
		"move":
			if parts.size() < 3: _err("move 需要参数: move <x> <y>"); return
			ActionBus.dispatch(ActionBus.Action.MOVE, {
				"to": Vector2i(int(parts[1]), int(parts[2]))
			})
		"skill":
			if parts.size() < 2: _err("skill 需要参数: skill <key>"); return
			ActionBus.dispatch(ActionBus.Action.SELECT_SKILL, {"skill_key": parts[1]})
		"aim":
			if parts.size() < 3: _err("aim 需要参数: aim <x> <y>"); return
			ActionBus.dispatch(ActionBus.Action.AIM, {
				"target": Vector2i(int(parts[1]), int(parts[2]))
			})
		"confirm":
			ActionBus.dispatch(ActionBus.Action.CONFIRM)
		"cancel":
			ActionBus.dispatch(ActionBus.Action.CANCEL)
		"end", "end_turn":
			ActionBus.dispatch(ActionBus.Action.END_TURN)
		"help":
			ActionBus.dispatch(ActionBus.Action.TOGGLE_HELP)
		_:
			_err("未知命令: %s" % raw)


func _err(msg: String) -> void:
	EventBus.log("[CLI错误] " + msg)
