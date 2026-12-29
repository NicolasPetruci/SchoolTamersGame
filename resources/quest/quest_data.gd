class_name QuestData
extends Resource
## Uma missão de NPC (Story 6.4, FR50): quem dá, o que pede, o que paga e os
## textos (chaves do ui.csv). Conteúdo em data/quests/<id>.tres, lido pelo
## ContentDB. Missão nova = um .tres e as chaves; nenhum código.

## Valor novo sempre no fim (salvo como int no .tres).
enum Kind { DEFEAT, DELIVER, NEST, ESCORT, QUIZ, PLACE, TALK }

## Quantas respostas cada pergunta do questionário tem; a primeira é a certa no
## .tres e a tela embaralha.
const ANSWERS_PER_QUESTION := 3

@export var id: StringName = &""
## Toda missão pertence a uma região e expira quando ela fecha (P4).
@export var region_id: StringName = &""
## Id de morador (chave de `places` do mapa) ou de NpcData.
@export var giver_id: StringName = &""
@export var kind: Kind = Kind.DEFEAT
## Dias de prazo depois do dia em que foi aceita; 0 = só o da região. Vencido o
## prazo, a missão FALHA.
@export var deadline_days: int = 0
## Primeiro dia do calendário em que a oferta aparece (Story 6.7); 1 = desde o começo.
@export var offer_from_day: int = 1
## Ids de missões que precisam estar concluídas antes desta aparecer.
@export var requires: Array[StringName] = []

@export_group("Recompensa")
@export var reward_coins: int = 0
## Id do item (ContentDB) -> quantidade.
@export var reward_items: Dictionary = {}
## Espécie do ovo dado; vazio = sem ovo.
@export var reward_egg: StringName = &""
## Ovo que a história acompanha (Story 10.2): vai marcado no ovo e na criatura
## que nascer dele. Vazio = ovo comum.
@export var reward_egg_story_id: StringName = &""
## O que o aluno paga se falhar (só nas que podem falhar); o saldo pode ficar
## negativo.
@export var indemnity: int = 0

@export_group("Objetivo")
## Quantas criaturas (derrotar), ninhos (achar ninho) ou itens (entregar).
@export var amount: int = 1
## Derrotar: só essa espécie; vazio = qualquer uma.
@export var species_id: StringName = &""
## Entregar: o item.
@export var item_id: StringName = &""
## Escoltar e encontrar um lugar: a célula do mapa da região.
@export var cell: Vector2i = Vector2i.ZERO
## Distância (em células, Chebyshev) que conta como chegar.
@export var radius: int = 1
## Falar com pessoas: moradores ou NPCs, e a fala de cada um (mesma ordem).
@export var talk_targets: Array[StringName] = []
@export var talk_line_keys: Array[String] = []
## Questionário: [{"question": chave, "answers": [chave certa, errada, errada]}].
@export var questions: Array[Dictionary] = []
@export var min_correct: int = 1

@export_group("Acompanhante da escolta")
@export var companion_name_key: String = ""
@export var companion_cloth: Color = Color("#6b8f5a")
@export var companion_skin: Color = Color("#e2b48c")
@export var companion_hair: Color = Color("#d8d8d8")

@export_group("Textos")
@export var title_key: String = ""
@export var offer_key: String = ""
@export var objective_key: String = ""
@export var reminder_key: String = ""
@export var done_key: String = ""
## Obrigatória nas que podem falhar.
@export var fail_key: String = ""


## Escolta, questionário e missão com prazo são as que podem falhar.
func can_fail() -> bool:
	return kind == Kind.ESCORT or kind == Kind.QUIZ or deadline_days > 0


## O quanto o objetivo pede.
func needed() -> int:
	match kind:
		Kind.DEFEAT, Kind.NEST, Kind.DELIVER:
			return maxi(amount, 1)
		Kind.TALK:
			return talk_targets.size()
	return 1
