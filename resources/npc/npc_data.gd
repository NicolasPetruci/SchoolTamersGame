class_name NpcData
extends Resource
## Um NPC (Story 6.1): quem é, onde fica, como se desenha e o arquivo de conversas.
## Conteúdo em data/npcs/<id>.tres, lido pelo ContentDB. As próximas stories só
## acrescentam dado: o hub cria os NPCs cujo `map_id` é o dele.

const GradeMissionScript := preload("res://resources/npc/grade_mission_data.gd")
const RewardScript := preload("res://resources/npc/friendship_reward_data.gd")

## Beat do confronto final da v1.0 (beat 12), que abre a amizade do Cássio. Ele
## ainda não existe em data/story/beats/ (Epic 10): quem o criar usa este id.
const BEAT_FINAL_CONFRONTATION := &"confronto_final"
## Ids de beats que o conteúdo já pode citar antes de existirem. O validador só
## aceita um beat inexistente se ele estiver aqui.
const PLANNED_BEATS: Array[StringName] = [BEAT_FINAL_CONFRONTATION]
## Mapa da ilha-escola.
const MAP_SCHOOL := &"school"
## Traços que o retrato e o boneco sabem desenhar (Story 6.5): a diferença entre
## as pessoas tem de estar na forma, não só na cor. Cobrem os 12 NPCs principais.
const MARKS: Array[StringName] = [
	&"horns", &"glasses", &"beard", &"mustache", &"scar", &"eyepatch", &"veil",
	&"pointed_ears", &"long_hair", &"bun", &"quiff", &"cheeks", &"feathers",
	&"wolf_ears", &"tusks", &"gills", &"crest", &"fairy_wings", &"laurel", &"brooch",
]
## Expressões do retrato; vazio = neutra.
const EXPRESSIONS: Array[StringName] = [&"", &"smile", &"stern", &"gentle", &"dreamy"]

@export var id: StringName = &""
## Chave de tradução do nome (ui.csv).
@export var name_key: String = ""
## Raça do próprio NPC (id de data/races/).
@export var race_id: StringName = &""
## Arquivo .dialogue com as conversas (cues n<nível>_<k>).
@export var dialogue: DialogueResource

@export_group("Atitudes")
## Ids de data/races/ que somam ou tiram pontos (a aversão some no nível 5).
@export var race_affinities: Array[StringName] = []
@export var race_aversions: Array[StringName] = []
@export var ambition_affinities: Array[StudentData.Ambition] = []
@export var ambition_aversions: Array[StudentData.Ambition] = []

## Beats que o aluno precisa ter visto para a amizade existir (Story 6.7). Vazio =
## aberta desde o começo. Trancado, o NPC só provoca (cues `fechado_<n>`): sem
## pontos, balão, missão nem lugar no Caderno.
@export var unlock_beats: Array[StringName] = []

@export_group("Grau")
## Uma missão por nível de partida e o que cada nível alcançado libera (6.3).
## Nível sem missão: os pontos travam no limiar e a amizade para ali.
@export var grade_missions: Array[GradeMissionScript] = []
@export var friendship_rewards: Array[RewardScript] = []

@export_group("Lugar")
@export var map_id: StringName = MAP_SCHOOL
## Célula (coluna, linha); longe dos outros pontos de interação (ver PLACES).
@export var cell: Vector2i = Vector2i.ZERO

@export_group("Desenho provisório")
## Cores do retrato e do boneco, até a arte do Epic 9.
@export var cloth_color: Color = Color("#7a7a7a")
@export var skin_color: Color = Color("#e2b48c")
@export var hair_color: Color = Color("#4a2e22")
## Cor dos olhos no retrato (o padrão é a tinta do desenho).
@export var eye_color: Color = Color("#2b2118")
## Traços marcantes (nomes de MARKS), que se combinam.
@export var marks: Array[StringName] = []
## Cara do retrato (um nome de EXPRESSIONS).
@export var expression: StringName = &""


## A missão que sai do nível `level`; null se não há.
func mission_at(level: int) -> GradeMissionScript:
	for mission in grade_missions:
		if mission != null and mission.level == level:
			return mission
	return null


## A recompensa do nível alcançado `level`; null se não há.
func reward_at(level: int) -> RewardScript:
	for reward in friendship_rewards:
		if reward != null and reward.level == level:
			return reward
	return null
