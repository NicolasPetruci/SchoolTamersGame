extends "res://scenes/main/incubator_station.gd"
## Estação do estábulo no overworld (Story 3.4), ao lado da incubadora, até o
## hub da escola (Story 4.3). Mesmo comportamento da estação da incubadora
## (parada, só no solo, abre com `interact` ou clique de perto, respeita o
## `can_open` do main.gd e os menus que bloqueiam o movimento); só o desenho
## muda.


func _draw() -> void:
	## Cercado de madeira com palha no chão (sem arte ainda).
	draw_rect(Rect2(-18, -4, 36, 8), Color("#d9c27a"))
	for x in [-18, -6, 6, 16]:
		draw_rect(Rect2(x, -22, 3, 22), Color("#7a5a3c"))
	draw_rect(Rect2(-18, -18, 37, 3), Color("#8b6a48"))
	draw_rect(Rect2(-18, -10, 37, 3), Color("#8b6a48"))
