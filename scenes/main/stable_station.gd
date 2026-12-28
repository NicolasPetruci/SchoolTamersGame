extends "res://scenes/main/incubator_station.gd"
## Estação do estábulo (Story 3.4), hoje no hub da escola (Story 4.3). Mesmo
## comportamento da estação da incubadora (parada, só no solo, abre com
## `interact` ou clique de perto, respeita o `can_open` do mapa e os menus que
## bloqueiam o movimento); só o desenho muda.


func art_name() -> StringName:
	return &"escola_estabulo"
