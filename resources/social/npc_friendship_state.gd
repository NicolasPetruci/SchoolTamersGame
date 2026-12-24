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
## Nível da missão de grau em andamento (Story 6.3); 0 = nenhuma.
@export var mission_level: int = 0
## O objeto da missão de pegar já foi achado.
@export var mission_found: bool = false
## Dia da última tentativa da luta de grau (0 = nunca): uma por dia.
@export var mission_fight_day: int = 0
## Recompensas que não couberam: id do item -> quantidade, e habilidades ainda
## não aprendidas. Entregues na próxima conversa em que couberem.
@export var pending_items: Dictionary = {}
@export var pending_skills: Array[StringName] = []
