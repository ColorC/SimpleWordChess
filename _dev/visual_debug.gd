extends Node
## Visual debugger v7: 测试 Time(AP) 系统
## MAX_TIME = 5.
## move 8 7 -> 耗时 1, 剩余 4.
## move 9 7 -> 耗时 1, 剩余 3.
## 释放爆裂(耗时 3) -> 剩余 0 -> 自动结束回合.
## 敌人行动后，回到玩家回合 -> 恢复 5AP.

var _frame := 0
var _phase := 0
const DIR := "res://_dev/shots/"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))

func _process(_d: float) -> void:
	_frame += 1
	match _phase:
		0:
			if _frame == 20: EventBus.cli_command.emit("move 8 7")
			if _frame == 25: _shot("01_time_4")
			if _frame == 30: _phase = 1

		1:
			if _frame == 40: EventBus.cli_command.emit("move 9 7")
			if _frame == 45: _shot("02_time_3")
			if _frame == 50: _phase = 2

		2:
			# 选中爆裂（耗时3）
			if _frame == 60: EventBus.cli_command.emit("skill 2")
			if _frame == 65: EventBus.cli_command.emit("aim 9 5")
			if _frame == 70: _shot("03_time_3_aiming")
			# 确认释放，耗尽时间 -> 应该自动触发敌人回合
			if _frame == 75: EventBus.cli_command.emit("confirm")
			if _frame == 80: _phase = 3
		3:
			# 此时应该自动跳到了敌人回合完毕，回到第2回合，时间重置为 5
			if _frame == 100: _shot("04_auto_turn_end_reset")
			if _frame == 110:
				print("ALL_SHOTS_DONE")
				get_tree().quit()

func _shot(label: String) -> void:
	var img := get_viewport().get_texture().get_image()
	var path := ProjectSettings.globalize_path(DIR + label + ".png")
	img.save_png(path)
	print("[SHOT] " + path)
