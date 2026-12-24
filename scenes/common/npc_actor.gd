extends "res://scenes/school/school_place.gd"
## O boneco de um NPC no mapa (Story 6.1), no hub ou na região: parado, com o
## nome na placa. Abre como os lugares (clique de perto ou `interact`, respeitando
## o `can_open`); quem o cria decide o que fazer. Desenho e nome vêm do NpcData.

const NpcFigure := preload("res://scenes/common/npc_figure.gd")

var npc: NpcData


## Chamar antes do add_child.
func setup(data: NpcData) -> void:
	npc = data
	place_id = data.id


func _name_key() -> String:
	return npc.name_key


func _draw() -> void:
	NpcFigure.draw_person(self, npc.cloth_color, npc.skin_color)
	NpcFigure.draw_ellipse(self, Vector2(0, -35), Vector2(8, 4), npc.hair_color)
	match npc.mark:
		&"horns":
			for side: float in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([Vector2(3 * side, -36), Vector2(9 * side, -46), Vector2(8 * side, -33)]), npc.hair_color)
		&"glasses":
			for side: float in [-1.0, 1.0]:
				draw_arc(Vector2(2.5 * side, -30), 2.5, 0.0, TAU, 12, COLOR_INK, 1.0)
	_draw_plaque(-62.0)
