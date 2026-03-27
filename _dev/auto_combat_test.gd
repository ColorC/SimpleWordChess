extends Node
## 自动化连贯战斗测试：测试所有5个技能轮替、炸弹定时引爆、穿刺逻辑与无同阵营误伤

var _frame := 0
var _phase := 0

const DIR := "res://_dev/shots/"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))

func _process(_d: float) -> void:
	_frame += 1
	
	match _phase:
		0: # 初始化显示
			if _frame == 20: _shot("01_start")
			if _frame == 25: _phase = 1
			
		1: # 移动到(7,6) 然后放炸弹 [使用卡1]
			if _frame == 30: EventBus.cli_command.emit("move 8 7")
			if _frame == 40: EventBus.cli_command.emit("move 7 7")
			if _frame == 50: EventBus.cli_command.emit("move 7 6")
			if _frame == 60: 
				EventBus.cli_command.emit("skill 1") # 定时炸弹
				EventBus.cli_command.emit("aim 7 7")
				EventBus.cli_command.emit("confirm")
			if _frame == 70: _shot("02_bomb_planted")
			if _frame == 75: _phase = 2
			
		2: # 穿刺突进 [使用卡1]
			if _frame == 80:
				EventBus.cli_command.emit("move 7 5")
			if _frame == 90:
				EventBus.cli_command.emit("skill 1") # 穿刺突进
				EventBus.cli_command.emit("aim 3 5") # (4,5)敌人的后方
			if _frame == 100: _shot("03_pierce_aim")
			if _frame == 110: 
				EventBus.cli_command.emit("confirm") # 穿过去
				_shot("04_pierce_done")
			if _frame == 120:
				EventBus.cli_command.emit("end_turn") # 结束回合，引爆炸弹！
				_phase = 3
				
		3: # 回合结束，炸弹爆炸，敌人行动
			if _frame == 150:
				_shot("05_after_bomb_and_enemy_turn")
				_phase = 4
				
		4: # 玩家再次行动：使用时空震击 [使用卡1]
			if _frame == 170:
				EventBus.cli_command.emit("skill 1") # 时空震击
				EventBus.cli_command.emit("aim 5 5") # 传送到另一只僵尸边上
			if _frame == 180: _shot("06_teleport_aoe_aim")
			if _frame == 190:
				EventBus.cli_command.emit("confirm")
			if _frame == 200:
				_shot("07_teleport_aoe_done_no_friendly_fire")
				_phase = 5
				
		5: # 测试完毕
			if _frame == 230:
				print("ALL_SHOTS_DONE")
				get_tree().quit()



func _shot(label: String) -> void:
	var img := get_viewport().get_texture().get_image()
	var path := ProjectSettings.globalize_path(DIR + "test_" + label + ".png")
	img.save_png(path)
	print("[SHOT] " + path)
