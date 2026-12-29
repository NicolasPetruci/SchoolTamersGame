class_name CreatureData
extends Resource

@export var creature_name: String = ""
@export var species: String = ""
## Id da espécie no ContentDB (data/species/<id>.tres), posto pela
## CreatureFactory. `species` é o nome exibido (muda na evolução); este não.
## Vazio em criaturas antigas do save.
@export var species_id: StringName = &""
@export_range(1, 30) var level: int = 1
## Dias para o ovo da espécie chocar (Story 3.1; FR28: 1 a 10). 0 = espécie
## sem ovo (as selvagens atuais). A contagem é do Hatchery (Story 3.2).
@export_range(0, 10) var hatch_days: int = 0
## Chance (por cento) de uma fêmea derrotada deixar um ovo (Story 5.3, FR27: 10
## a 25). 0 = a espécie não solta ovo no combate.
@export_range(0, 25) var egg_drop_chance: int = 0
## Sexo da criatura selvagem (Story 5.3). Só o encontro escondido o define; o
## combate o mostra apenas no desenho. A criatura domada não o usa nem o salva
## (o save não o grava); é @export só para o duplicate() o levar.
enum Sex { NONE, MALE, FEMALE }
@export var sex: Sex = Sex.NONE
## Ids das espécies rivais (Story 5.4, FR23): numa luta selvagem com duas delas
## presentes, uma passa para o lado do jogador. A rivalidade é recíproca (o
## ContentDB acusa se não for). Vazio = sem rival.
@export var rivals: Array[StringName] = []
## Clima em que o ovo choca fora da incubadora (Story 3.2, FR28). -1 = só na
## incubadora. Ainda não há sistema de clima: só -1 é válido no conteúdo.
@export var hatch_climate: int = -1
@export var portrait: Texture2D
## Criatura alfa de um xamã (Story 7.1): variante maior de uma espécie local,
## só da Provação. Não põe ovo, não tem rival nem entra em encontro, loja ou
## missão (o ContentDB confere); a IA dela prioriza os ataques exclusivos.
@export var is_alpha: bool = false

@export var attributes: CombatAttributes = CombatAttributes.new()
## Peças vestidas (Story 5.6): espaço (StringName) -> id do item. Vai junto
## para o estábulo e para o confisco, porque mora na própria criatura.
@export var equipment: Dictionary = {}

const MAX_LEVEL := 30
const ATTRIBUTE_BONUS_LEVELS := [5, 10, 15, 20, 25, 30]

## Quanto vida/vigor/energia cresce por nivel (ver GrowthData).
@export var growth: GrowthData = GrowthData.new()

## Pontos de atributo acumulados (ganhos nos niveis 5/10/15/20/25/30) ainda
## nao distribuidos. Aplicar com apply_attribute_point().
@export var pending_attribute_points: int = 0

## XP acumulado. Para o nivel N: 50 * N * (N - 1) (nivel 2 = 100, nivel 3 = 300,
## nivel 5 = 1000); curva no BalanceConfig, conta no XpCurve (Story 3.5).
@export var current_xp: int = 0

const MAX_TYPES := 2

## Ate 2 tipos de especie (ver CreatureType: Bestas, Humanoides, etc). Entram
## no dano pela matriz 11x11 (×1,5 / ×0,5 / 0 se imune; GDD v1.1, Story 1.3)
## em todo golpe de criatura. O tipo de DANO do ataque e as afinidades
## arcanas (abaixo) sao outra coisa (DamageType).
@export var types: Array[CreatureType.Type] = []

const MAX_ARCANE_AFFINITIES := 2

## Afinidades arcanas (ver DamageType.ARCANE_TYPES) — usadas na matriz
## pedra-papel-tesoura quando esta criatura DEFENDE de um ataque com
## damage_type Arcano, e no bonus de "mesmo tipo" (+25%) quando ela ATACA
## com um AttackData de tipo Arcano que tambem esteja aqui.
@export var arcane_affinities: Array[DamageType.Type] = []

## Defesas equipadas (ver DefenseData): Fisica/Magica/Arcana reduzem dano da
## categoria correspondente pela metade; Especifica anula 1-3 DamageType.Type
## inteiros; Especial anula ate 6 efeitos do EffectCatalog.
@export var defenses: Array[DefenseData] = []

## Vida mantem a criatura viva. Vigor e usado para tecnicas/ataques sem magia.
@export var vida: Stat = Stat.new()
@export var vigor: Stat = Stat.new()
@export var energia: EnergyPool = EnergyPool.new()

## Quantos quadrados a criatura anda por turno de combate.
@export var movement: int = 3

## Numero que o atacante precisa alcançar (1d20 + atributo) para acertar,
## quando esta criatura nao esta se defendendo.
@export var dodge_class: int = 10

## Quantos ataques inimigos ela consegue esquivar por rodada. Esgotado isso,
## qualquer ataque adicional na mesma rodada acerta automaticamente.
@export var max_dodges: int = 1

const MAX_ATTACKS := 6

## Ate 6 ataques de magia ou tecnica.
@export var attacks: Array[AttackData] = []
## Ataques vindos de um Pergaminho de Conhecimento (Story 7.4): nome do ataque ->
## id da espécie alfa. O save guarda isto, não o ataque (ScrollLearning).
@export var learned_attacks: Dictionary = {}
## Nomes dos ataques da espécie que ela esqueceu para dar lugar a um aprendido:
## sem a anotação, o load os devolveria.
@export var forgotten_attacks: Array[String] = []

## A unica habilidade especial (efeito) da criatura.
@export var special_ability: AbilityData

## Habilidade passiva automatica ganha ao evoluir (ver PassiveTraitData).
@export var passive_trait: PassiveTraitData

## Linha evolutiva desta criatura (nula = nao evolui).
@export var evolution_line: EvolutionLineData
## Estagio atual dentro da evolution_line (-1 = nenhum aplicado ainda).
@export var evolution_stage_index: int = -1

## Adorno que estava no ovo quando ela nasceu (Story 4.1). O save guarda só o
## id: o de skill devolve a habilidade especial no load (SaveSerializer).
## Vazio = nasceu sem adorno ou veio de fora da chocadeira.
@export var birth_adornment_id: StringName = &""
## Marca do ovo da história de onde ela nasceu (Story 10.2); vazio = nenhuma.
@export var story_id: StringName = &""

## Preenchido durante o ultimo add_xp()/level_up() com os rotulos dos estagios
## de evolucao alcancados (o chamador usa isso pra logar). Efemero.
var last_evolutions: Array[String] = []
## true se o ultimo add_xp() levantou uma criatura caida (Story 3.5): ela
## estava sem Vida, subiu de nivel e voltou com 1. Lido pelo log do combate.
var last_revived: bool = false

func is_alive() -> bool:
	return not vida.is_empty()

func add_attack(attack: AttackData) -> bool:
	if attacks.size() >= MAX_ATTACKS:
		return false
	attacks.append(attack)
	return true

func add_type(t: CreatureType.Type) -> bool:
	if types.size() >= MAX_TYPES or types.has(t):
		return false
	types.append(t)
	return true

## XP total necessario (acumulado) para alcancar o nivel indicado. Repasse
## para o XpCurve, mantido para a bolsa e o add_xp nao mudarem de chamada.
static func xp_required_for_level(target_level: int) -> int:
	return XpCurve.total_for_level(target_level)

## Sobe 1 nivel direto, sem ganhar XP de luta (uso manual/debug e fabrica).
## Ver add_xp() para o fluxo normal do jogo. O XP vai ao piso do nivel novo,
## senao o proximo add_xp gastaria XP so' para cobrir o buraco (revisao 3.5).
func level_up() -> bool:
	if level >= MAX_LEVEL:
		return false
	level += 1
	_apply_level_growth()
	current_xp = maxi(current_xp, xp_required_for_level(level))
	return true

## Adiciona XP e sobe quantos niveis o total acumulado permitir (pode subir
## mais de um nivel de uma vez). Retorna quantos niveis foram ganhos.
func add_xp(amount: int) -> int:
	last_evolutions.clear()
	last_revived = false
	var was_down := vida.is_empty()
	current_xp += amount
	var levels_gained := 0
	while level < MAX_LEVEL and current_xp >= xp_required_for_level(level + 1):
		level += 1
		_apply_level_growth()
		levels_gained += 1
	## Caida que sobe volta com 1 de Vida (GDD), nao com o ganho de Vida maxima
	## que o increase_max soma no atual.
	if was_down and levels_gained > 0:
		vida.current_value = 1
		last_revived = true
	return levels_gained

func _apply_level_growth() -> void:
	## Vida e Vigor iguais para toda especie (Story 3.5, decisao do Project
	## Lead); as energias seguem o GrowthData da especie.
	var balance := BalanceConfig.current()
	vida.increase_max(balance.creature_vida_per_level)
	vigor.increase_max(balance.creature_vigor_per_level)
	energia.mana.increase_max(growth.mana_per_level)
	energia.ki.increase_max(growth.ki_per_level)
	energia.usos.increase_max(growth.usos_per_level)
	energia.runas.increase_max(growth.runas_per_level)
	energia.bruxarias.increase_max(growth.bruxarias_per_level)
	energia.feiticarias.increase_max(growth.feiticarias_per_level)

	if ATTRIBUTE_BONUS_LEVELS.has(level):
		pending_attribute_points += 1

	_check_evolution()

func _check_evolution() -> void:
	if evolution_line == null:
		return
	var target_stage := evolution_line.stage_index_for_level(level)
	while evolution_stage_index < target_stage:
		evolution_stage_index += 1
		_apply_evolution_stage(evolution_line.stages[evolution_stage_index])

func _apply_evolution_stage(stage: EvolutionStageData) -> void:
	species = stage.species_name
	if not stage.types.is_empty():
		types = stage.types.duplicate()
	for attr in stage.attribute_bonuses:
		attributes.add_value(attr, 1)
	if stage.passive_trait != null:
		passive_trait = stage.passive_trait
	last_evolutions.append(stage.stage_label)

## Gasta 1 ponto de atributo pendente, somando +1 ao atributo escolhido
## (respeitando o teto de +5). Retorna false se nao houver ponto disponivel.
func apply_attribute_point(attr: CombatAttributes.AttributeType) -> bool:
	if pending_attribute_points <= 0:
		return false
	pending_attribute_points -= 1
	attributes.add_value(attr, 1)
	return true
