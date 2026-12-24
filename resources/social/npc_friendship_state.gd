class_name NpcFriendshipState
extends Resource
## A amizade com um NPC (Story 6.2). Nasce quando a primeira conversa vale; NPC
## sem este estado está no nível 1, com 0 pontos.

@export var level: int = 1
@export var points: int = 0
## Último dia em que a conversa valeu pontos (0 = nunca).
@export var last_talk_day: int = 0
## Quantas conversas respondidas: a posição do rodízio de conversas.
@export var rotation: int = 0
