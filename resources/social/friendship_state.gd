class_name FriendshipState
extends Resource
## Estado salvo das amizades (Story 6.2). Quem lê e muda é o autoload
## `Friendship`. Save antigo abre vazio.

## Id do NPC -> NpcFriendshipState.
@export var npcs: Dictionary = {}
## O (dia, período) a que `period_talks` se refere. Em outro (dia, período) a
## conta vale zero, então ninguém precisa zerá-la quando o tempo anda.
@export var period_day: int = 0
@export var period: int = 0
## Conversas que valeram pontos nesse período.
@export var period_talks: int = 0
