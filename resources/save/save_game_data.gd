class_name SaveGameData
extends Resource

## O jogo carregado de um slot: o PlayerData + onde o personagem estava no
## overworld + quando foi salvo. Desde a Story 4.1 é só o pacote em memória
## entre a tela de slots e o player.gd: o disco guarda JSON por id
## (systems/save/). Como .tres, só existe nos saves do protótipo, que o
## SaveService importa uma vez.
@export var player_data: PlayerData
@export var overworld_position: Vector2 = Vector2.ZERO
@export var saved_at_unix: int = 0
