extends "res://scenes/school/school_place.gd"
## O objeto de uma missão de grau de pegar (Story 6.3): um embrulho no chão, com o
## nome na placa. Abre como os lugares (clique de perto ou `interact`); quem o
## cria decide o que fazer e o tira do mapa ao pegar.

var object_name_key := ""


func _name_key() -> String:
	return object_name_key


func art_name() -> StringName:
	return &"comum_embrulho"


func _draw() -> void:
	ArtLibrary.draw_prop(self, ArtLibrary.prop(art_name()), FOOT)


func _plaque_top() -> float:
	return -46.0
