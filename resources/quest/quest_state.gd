class_name QuestState
extends Resource
## O que o jogador salvou de uma missão (Story 6.4). Só estado; a regra é do
## autoload `Quests`. Missão sem entrada está disponível e nunca foi ouvida.

## Valor novo sempre no fim (salvo como int).
enum State { AVAILABLE, ACTIVE, COMPLETED, FAILED, EXPIRED }

@export var state: State = State.AVAILABLE
## Criaturas vencidas, ninhos colhidos, ou 1 ao chegar ao lugar.
@export var progress: int = 0
## Dia em que foi aceita (conta o prazo).
@export var accepted_day: int = 0
## Ordem em que a oferta foi ouvida (0 = nunca): o Caderno só mostra o que o
## aluno ouviu, e o morador alterna entre as ofertas recusadas.
@export var heard: int = 0
## Com quem já falou (missão de falar com pessoas).
@export var talked: Array[StringName] = []
## Há um aviso de conclusão, falha ou expiração que o jogador ainda não viu:
## salvo, para não se perder se o fato aconteceu longe ou numa luta.
@export var notice: bool = false
## Itens da recompensa que não couberam na bolsa (id -> quantidade).
@export var pending_items: Dictionary = {}
