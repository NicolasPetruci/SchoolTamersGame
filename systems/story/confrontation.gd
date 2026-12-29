class_name Confrontation
extends RefCounted
## O confronto final da v1.0 (Story 10.5): Dia 28 à noite, contra os três
## herdeiros. A regra mora aqui; quem toca as cenas e a luta é o
## scenes/common/confrontation_flow.gd.
## A luta escala pelo time do jogador (BalanceConfig, grupo "Confronto"). O beat
## só é dado por visto no fim de tudo: fechar o jogo no meio não perde nem
## repete o ovo, e uma vitória interrompida retoma no fecho.

## O beat do Dia 28 e as duas cenas dele.
const BEAT := &"confronto_final"
const BEFORE := &"confronto_antes"
const AFTER := &"confronto_depois"
## Marca (em fired_beats) de que o fecho da v1.0 foi visto: o save está concluído.
const ENDING := &"fim_v1"
## Os herdeiros, na ordem em que entram: quem, a espécie e o nome da criatura.
const HEIRS: Array[Dictionary] = [
	{"who": &"cassio_valmont", "species": &"lobo_negro_do_mar", "name_key": "CONFRONT.CREATURE_CASSIO"},
	{"who": &"liriel", "species": &"serpente_basilisco", "name_key": "CONFRONT.CREATURE_LIRIEL"},
	{"who": &"nyx", "species": &"lobo_sombrio", "name_key": "CONFRONT.CREATURE_NYX"},
]


static func team_of(data: PlayerData) -> Array[CreatureData]:
	var team: Array[CreatureData] = []
	if data != null and data.inventory != null:
		team.assign(data.inventory.tamed_creatures)
	return team


## Sem nenhuma criatura no time (punição) não há luta: o confronto espera.
static func can_fight(data: PlayerData) -> bool:
	return not team_of(data).is_empty()


## O nível de referência: o meio entre o mais alto e a média do time, para um
## companheiro fraco no banco não enfraquecer demais os herdeiros.
static func reference_level(team: Array[CreatureData]) -> int:
	if team.is_empty():
		return 1
	var total := 0
	var highest := 1
	for creature in team:
		total += creature.level
		highest = maxi(highest, creature.level)
	return roundi((highest + float(total) / team.size()) / 2.0)


## As três criaturas dos herdeiros para o time `team`. Elas não deixam ovo. A
## espécie que nasce acima do nível pedido fica no nível dela, e a Vida
## reduzida do time pequeno compensa.
static func enemies(team: Array[CreatureData], config: BalanceConfig = null) -> Array[CreatureData]:
	if config == null:
		config = BalanceConfig.current()
	var size := clampi(team.size(), 1, config.confront_level_offset.size())
	var level := clampi(reference_level(team) + config.confront_level_offset[size - 1],
			config.confront_min_level, config.confront_max_level)
	var percent: int = config.confront_vida_percent[size - 1]
	var out: Array[CreatureData] = []
	for heir in HEIRS:
		var creature := CreatureFactory.from_species(heir["species"], level)
		if creature == null:
			continue
		creature.creature_name = String(TranslationServer.translate(heir["name_key"]))
		creature.egg_drop_chance = 0.0
		var life := maxi(1, roundi(creature.vida.max_value * percent / 100.0))
		creature.vida.max_value = life
		creature.vida.current_value = life
		out.append(creature)
	return out


## Venceu a luta e o fecho ainda não foi visto até o fim.
static func victory_pending_ending(data: PlayerData) -> bool:
	return EggTheft.happened(data) and data.hatchery.theft_returned and not is_concluded(data)


static func is_concluded(data: PlayerData) -> bool:
	return data != null and data.calendar != null and data.calendar.fired_beats.has(ENDING)


## Um confronto já perdido volta com a abertura curta.
static func is_retry(data: PlayerData) -> bool:
	return data != null and data.calendar != null and data.calendar.beat_retry_days.has(BEAT)
