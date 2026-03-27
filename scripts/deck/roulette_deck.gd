class_name RouletteDeck
extends RefCounted
## 时光骑士的专属牌库：轮盘
## 技能按固定顺序循环。使用某个技能时，它及它上面的所有技能都会沉入牌库底。

var _cards: Array # 存放 SkillDef

func _init(cards: Array) -> void:
	_cards = cards.duplicate()

## 获取前 size 张牌作为手牌
func get_hand(size: int) -> Array:
	return _cards.slice(0, size)

## 使用手牌中的第 index 张牌 (0-indexed)
## 返回被使用的技能，并将 0..index 的牌沉底
func use_card(index: int):
	if index < 0 or index >= _cards.size():
		return null
	
	var used_card = _cards[index]
	var sunk_cards = _cards.slice(0, index + 1)
	
	# 从头部移除
	for i in range(index + 1):
		_cards.pop_front()
		
	# 追加到底部
	_cards.append_array(sunk_cards)
	
	return used_card
