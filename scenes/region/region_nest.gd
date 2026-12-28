extends "res://scenes/school/school_place.gd"
## Ninho da região (Story 5.3): parado, sem placa. Abre como os lugares da escola
## (clique de perto ou `interact`, respeitando o `can_open`); quem colhe é a
## região. Cheio e vazio têm silhuetas diferentes.

var full := true


func set_full(value: bool) -> void:
	full = value
	queue_redraw()


## Sem nome na placa.
func _name_key() -> String:
	return ""


func art_name() -> StringName:
	return &"litoral_ninho_cheio" if full else &"litoral_ninho_vazio"


func _draw() -> void:
	ArtLibrary.draw_prop(self, ArtLibrary.prop(art_name()), FOOT)
