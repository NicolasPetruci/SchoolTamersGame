extends Node

## Autoload (singleton). Acesse de qualquer script como: GameState.player.inventory
var player: PlayerData = null

func register_player(p_data: PlayerData) -> void:
	player = p_data
