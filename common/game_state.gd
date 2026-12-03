extends Node

## Autoload (singleton). Acesse de qualquer script como: GameState.player.inventory
var player: PlayerData = null
## Aluno recém-criado na criação do aluno (Story 2.1), à espera do overworld:
## o player.gd o põe no PlayerData do jogo novo e zera aqui.
var pending_student: StudentData = null

func register_player(p_data: PlayerData) -> void:
	player = p_data
