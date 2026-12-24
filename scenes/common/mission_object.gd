extends "res://scenes/school/school_place.gd"
## O objeto de uma missão de grau de pegar (Story 6.3): um embrulho no chão, com o
## nome na placa. Abre como os lugares (clique de perto ou `interact`); quem o
## cria decide o que fazer e o tira do mapa ao pegar.

const NpcFigure := preload("res://scenes/common/npc_figure.gd")

var object_name_key := ""


func _name_key() -> String:
	return object_name_key


func _draw() -> void:
	NpcFigure.draw_ellipse(self, Vector2(0, 3), Vector2(16, 6), Color(0, 0, 0, 0.3))
	draw_rect(Rect2(-11, -16, 22, 18), Color("#a57a45"))
	draw_rect(Rect2(-11, -16, 22, 18), COLOR_INK, false, 2.0)
	draw_line(Vector2(0, -16), Vector2(0, 2), COLOR_PLAQUE, 2.0)
	draw_line(Vector2(-11, -7), Vector2(11, -7), COLOR_PLAQUE, 2.0)
	draw_arc(Vector2(-4, -19), 4.0, 0.0, TAU, 12, COLOR_PLAQUE, 2.0)
	draw_arc(Vector2(4, -19), 4.0, 0.0, TAU, 12, COLOR_PLAQUE, 2.0)
	_draw_plaque(-46.0)
