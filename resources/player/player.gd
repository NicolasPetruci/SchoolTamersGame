class_name PlayerData
extends Resource

## Estado salvo do jogador: nome, bolsa e o aluno (Story 2.1).
@export var player_name: String = ""
@export var inventory: InventoryData = InventoryData.new()
## O aluno criado no Novo Jogo; nulo em save antigo e no multiplayer.
@export var student: StudentData
