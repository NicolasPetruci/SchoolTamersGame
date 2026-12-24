extends Resource
## O que um NPC libera ao chegar ao nível `level` de amizade (Story 6.3, FR47).
## Mora dentro do .tres do NPC (NpcData.friendship_rewards). Entra por preload.

## Nível ALCANÇADO que dá a recompensa (a missão dele é a do nível anterior).
@export var level: int = 2
## Id do item (ContentDB) -> quantidade, entregues uma vez.
@export var items: Dictionary = {}
## Habilidade que o aluno aprende (id de data/skills/); vazio = nenhuma.
@export var skill_id: StringName = &""
## Serviço permanente (FriendshipRules.SERVICES); vazio = nenhum.
@export var service_id: StringName = &""
## Chave do texto do que foi liberado (ui.csv): aviso e Caderno.
@export var description_key: String = ""
