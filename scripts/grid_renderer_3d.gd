class_name GridRenderer3D
extends Node3D

@export var cell_size: float = 1.0
var _labels: Array = []
var _hp_labels: Array = []
var _data: GridData

const HP_FULL := "■"
const HP_LOST := "□"


func init_grid(data: GridData) -> void:
	_data = data
	_labels.resize(data.width)
	_hp_labels.resize(data.width)
	for x in range(data.width):
		_labels[x] = []
		_labels[x].resize(data.height)
		_hp_labels[x] = []
		_hp_labels[x].resize(data.height)
		for y in range(data.height):
			var label = _make_label(x, y, 48, 0.0)
			_labels[x][y] = label

			var hp_label = _make_label(x, y, 20, -0.42)
			hp_label.visible = false
			_hp_labels[x][y] = hp_label

	refresh_all()


func _make_label(gx: int, gy: int, fsize: int, z_offset: float) -> Label3D:
	var label = Label3D.new()
	label.font_size = fsize
	label.pixel_size = 0.015
	label.outline_size = 0
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.double_sided = false
	label.rotation_degrees.x = -90
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var pos_x = (gx - _data.width / 2.0) * cell_size
	var pos_z = (gy - _data.height / 2.0) * cell_size + z_offset
	label.position = Vector3(pos_x, 0.01, pos_z)
	add_child(label)
	return label


func refresh_all() -> void:
	if not _data: return
	for x in range(_data.width):
		for y in range(_data.height):
			update_cell(x, y)


func update_cell(x: int, y: int) -> void:
	var c = _data.get_cell(x, y)
	var l: Label3D = _labels[x][y]
	var hl: Label3D = _hp_labels[x][y]

	# --- 背景色 (高亮) ---
	# 高亮通过改变空地点的颜色来实现
	var base_color: Color

	if c.entity != "":
		l.text = c.entity
		match c.entity:
			"我": base_color = Color(0.1, 1.0, 0.1)
			"尸": base_color = Color(1.0, 0.25, 0.25)
			"炸": base_color = Color(1.0, 0.7, 0.1)
			_:   base_color = Color(0.8, 0.8, 0.8)
	else:
		l.text = c.terrain
		if c.terrain == "墙":
			base_color = Color(0.35, 0.55, 0.35)
		else:
			base_color = Color(0.08, 0.25, 0.08)

	# 高亮叠加
	if c.highlight != Color.TRANSPARENT:
		if c.highlight.a > 0.5:
			# 强高亮（光标）：直接用高亮色
			base_color = Color(c.highlight.r, c.highlight.g, c.highlight.b)
		else:
			# 弱高亮（范围）：混合
			base_color = base_color.lerp(Color(c.highlight.r, c.highlight.g, c.highlight.b), 0.5)

	l.modulate = base_color

	# --- 血条 ---
	if c.entity != "" and c.max_hp > 0:
		hl.visible = true
		var filled = c.hp
		var lost = c.max_hp - c.hp
		hl.text = HP_FULL.repeat(filled) + HP_LOST.repeat(lost)
		if float(c.hp) / c.max_hp > 0.5:
			hl.modulate = Color(0.1, 1.0, 0.1)
		elif float(c.hp) / c.max_hp > 0.25:
			hl.modulate = Color(1.0, 1.0, 0.2)
		else:
			hl.modulate = Color(1.0, 0.2, 0.2)
	else:
		hl.visible = false
