class_name SoftLabel
extends Label
## A text of more than one line, in an app that is given out: its Chinese is broken where a line is full (L.soft), also when
## it is given another text later.

func _notification(what: int) -> void:
	if what == NOTIFICATION_ENTER_TREE or what == NOTIFICATION_DRAW:
		var s := L.soft(text)
		if s != text:
			text = s
