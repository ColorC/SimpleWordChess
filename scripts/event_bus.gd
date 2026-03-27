extends Node
## Global event bus — all game events flow through here.
## Systems subscribe to signals to react (console, renderer, AI, etc.)

# 移动事件
signal entity_moved(entity: String, from: Vector2i, to: Vector2i)

# 伤害事件
signal damage_dealt(target_char: String, pos: Vector2i, amount: int, remaining_hp: int)

# 死亡事件
signal entity_died(entity: String, pos: Vector2i)

# 技能事件
signal skill_used(skill_name: String, origin: Vector2i, target: Vector2i)

# 爆炸事件（炸弹死亡触发）
signal explosion(source: String, center: Vector2i, radius: int, damage: int)

# 回合切换
signal turn_changed(whose_turn: String, turn_number: int)

# 通用日志（任何系统可以推送纯文本消息）
signal log_message(text: String)

# CLI 命令（Agentic 模式输入）
signal cli_command(raw: String)


func log(text: String) -> void:
	log_message.emit(text)
	print("[LOG] " + text)
