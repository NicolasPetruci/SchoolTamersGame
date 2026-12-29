class_name BalanceConfig
extends Resource
## Números de regra de jogo num lugar só (arquitetura: Cross-cutting Concerns >
## Configuration). Os sistemas leem daqui em vez de constantes espalhadas.
## A instância usada pelo jogo é res://data/balance/balance.tres, que é a fonte
## da verdade: os valores estão escritos nela. Os padrões abaixo só valem se o
## .tres não carregar (fallback com aviso); mantê-los iguais ao .tres.
## Valores iniciais = constantes antigas do protótipo (Story 1.1 não muda regra).

const DEFAULT_PATH := "res://data/balance/balance.tres"
## Faixa do bônus de sinergia espécie × classe (GDD: 0 a +3).
const SYNERGY_MIN := 0
const SYNERGY_MAX := 3

@export_group("Combate")
## Duração padrão (turnos) de efeitos aplicados sem duração explícita.
@export var effect_duration_turns: int = 3
## Ações bônus da bolsa (item ou troca) por combate.
@export var bonus_actions_per_combat: int = 3
## Fração de (nível do inimigo × enemy_xp_level_factor) que vira XP de vitória
## (FR31: 10% de nível × 100). Ver XpCurve.victory_xp.
@export var xp_percent_of_enemy_level: float = 0.1
## Multiplicador do nível do inimigo no XP de vitória (Story 3.5).
@export var enemy_xp_level_factor: int = 100
## Multiplicador da "Fraqueza de categoria" do protótipo (vulnerabilidade).
@export var category_weakness_multiplier: float = 1.5
## Fuga tem sucesso com 1d20 > este valor (ou 20 natural).
@export var flee_threshold: int = 10

@export_group("PvP")
## Janela de reação do aluno em rede (Story 8.5, arquitetura P1): estourou,
## conta como recusa. No solo valem os dois tempos de baixo (Story 9.13).
@export var reaction_window_sec: float = 15.0
## Tempo de cada turno (Story 9.13), decidido pelo host: no estouro a criatura
## defende e o turno passa. 0 = sem limite.
@export var pvp_turn_sec: float = 30.0
## Tempo para escolher a substituta na troca obrigatória (Story 9.13): no
## estouro entra a primeira apta. 0 = sem limite.
@export var pvp_forced_swap_sec: float = 30.0
## Nos últimos segundos do turno a tela avisa.
@export var pvp_turn_warning_sec: float = 10.0

@export_group("Reação no solo")
## "Tempo para reagir" em Normal e em Longo (Story 9.13); "Sem limite" não usa
## relógio.
@export var reaction_solo_sec: float = 10.0
@export var reaction_solo_long_sec: float = 20.0
## Nos últimos segundos da janela a tela avisa.
@export var reaction_warning_sec: float = 3.0

@export_group("Arena")
@export var arena_min_width: int = 7
@export var arena_max_width: int = 20
@export var arena_min_height: int = 5
@export var arena_max_height: int = 20
@export var arena_max_corner_cut: int = 4
## Fração aproximada de células que viram buraco.
@export var arena_hole_ratio: float = 0.14

@export_group("Terreno")
@export var rock_height: int = 1
@export var min_obstacles: int = 4
@export var max_obstacles: int = 7
@export var tree_min_hp: int = 1
@export var tree_max_hp: int = 5
## Dado de dano da árvore que cai em cima de uma unidade (1dN).
@export var tree_fall_damage_dice: int = 6

@export_group("Encontros")
## Chance de um encontro selvagem vir em ninhada.
@export var litter_chance: float = 0.3
## Dado do tamanho da ninhada (1dN cópias). 1d4: o teto de 4 sem pesar o 4
## (revisão da Story 1.11; o 1d6 limitado a 4 dava 4 em metade das ninhadas).
@export var litter_die: int = 4
## Teto de inimigos selvagens na grade (FR15); a ninhada também para aqui.
@export var max_wild_enemies: int = 4
## Chance de o encontro juntar criaturas de OUTRAS espécies do pool (grupo
## misto). Provisório: a composição fica para o balanceamento (GDD).
@export var mixed_group_chance: float = 0.2
## Dado dos extras do grupo misto (1dN; só dados reais: 2 = moeda, 4, 6...).
@export var mixed_group_extra_die: int = 2
## Espécies (ids do ContentDB) que aparecem como monstro selvagem no mapa.
@export var wild_species_pool: Array[StringName] = [&"slime", &"lobo_sombrio", &"fera_vermelha"]
## Monstro que já começa no mapa (solo/host).
@export var initial_wild_species: StringName = &"fera_vermelha"
## Chance de um encontro escondido a cada célula NOVA de mato pisada na região
## (Story 5.2). Provisório: a taxa se ajusta jogando.
@export var encounter_chance_per_cell: float = 0.04
## Células de mato pisadas sem encontro, na chegada e depois de cada luta.
@export var encounter_grace_cells: int = 8

@export_group("Progressão")
## Curva de XP das criaturas (Story 3.5, A10): chegar ao nível N custa
## fator × N × (N − 1) de XP acumulada. Ver XpCurve.
@export var creature_xp_curve_factor: int = 50
## Vida e Vigor máximos ganhos a cada nível, iguais para toda espécie (GDD;
## decisão do Project Lead, 2026-12-06). As energias seguem o GrowthData.
@export var creature_vida_per_level: int = 2
@export var creature_vigor_per_level: int = 1

@export_group("Aluno")
## Dado dos pontos de atributo do aluno, na criação e a cada nível (1dN; FR25).
@export var student_attribute_die: int = 4
## Nível máximo do aluno (GDD: 1 a 15).
@export var student_max_level: int = 15
## Curva de XP do aluno (Story 4.5): chegar ao nível N custa fator × N × (N − 1) de XP acumulada.
@export var student_xp_curve_factor: int = 30
## Vida, Vigor e Energia máximos ganhos a cada nível do aluno (Story 4.5), iguais para toda classe.
@export var student_vida_per_level: int = 2
@export var student_vigor_per_level: int = 1
@export var student_energy_per_level: int = 1
## CD do Apaziguar (Story 5.4): base + nível do alvo × este fator, arredondado
## para baixo.
@export var charm_dc_base: int = 12
@export var charm_dc_per_level: float = 0.5

@export_group("Aulas")
## XP por comparecer à aula de XP, qualquer que seja o resultado (Story 4.5).
@export var lesson_xp_attend: int = 10
## XP a mais por pergunta certa do quiz.
@export var lesson_xp_per_correct: int = 10
## XP da luta de treino vencida (não vencendo, vale só o comparecimento).
@export var lesson_xp_training_win: int = 40
## Chance do evento da semana cair no (dia, período) de uma aula (0.0 a 1.0).
@export var school_event_lesson_chance: float = 0.5

@export_group("Advertências")
## Advertências por aula perdida (Story 4.6, FR37).
@export var warnings_per_absence: int = 1
## Advertências por atividade obrigatória que não é aula e foi perdida.
@export var warnings_per_quota: int = 2
## Na advertência de número `warnings_limit` começa a punição (FR38).
@export var warnings_limit: int = 10
## Faixas de cor do contador: abaixo do primeiro, calma; daí até o segundo, alerta; depois, perigo.
@export var warnings_notice_low: int = 5
@export var warnings_notice_high: int = 8
## Dias de punição, cada um com 1 aula obrigatória.
@export var detention_days: int = 10
## Preço de resgate de uma criatura confiscada, em pontos de Provação (Story 7.2).
@export var seized_creature_trial_points: int = 10

@export_group("Provação")
## Dado dos pontos de Provação ganhos na maestria (1dN; FR58).
@export var trial_mastery_die: int = 20
## Preço de uma skill comprada com pontos de Provação (FR58).
@export var skill_unlock_trial_points: int = 15
## Chance (por cento, rolada em 1d100) de a alfa derrotada deixar um Pergaminho de
## Conhecimento (FR60; [ASSUMPTION] de valor).
@export_range(0, 100) var trial_scroll_chance_percent: int = 50

@export_group("Confronto")
## O confronto final (Story 10.5). Os três índices são o tamanho do time do
## jogador (1, 2 e 3 criaturas): o nível dos herdeiros é o de referência do
## time mais este ajuste, entre o piso e o teto, e a Vida deles é esta parte
## (por cento) da que o nível daria. Ajustados com tools/sim_confronto.gd.
@export var confront_level_offset: Array[int] = [-4, -2, -2]
@export var confront_vida_percent: Array[int] = [35, 60, 80]
@export var confront_min_level: int = 1
@export var confront_max_level: int = 12

@export_group("Ovos")
## Aluguel de uma incubadora (FR28; [ASSUMPTION] de valor), cobrado ao alugar
## (Story 4.9, `Hatchery.rent_paid`).
@export var incubator_rent_cost: int = 50
## Preço de um adorno de ovo (FR29; [ASSUMPTION] de valor), vendido na loja do
## Teo (Story 4.9). A tecla de debug H continua dando um de graça.
@export var adornment_price: int = 30

@export_group("Economia")
## Saldo de quem começa (ou de um save sem economia): a mesada do primeiro mês
## (Story 4.9; [ASSUMPTION] de valor).
@export var starting_coins: int = 200
## Creditada quando o mês vira.
@export var monthly_allowance: int = 200
## Parte da mesada que vem em cada carta dos pais (Story 4.10, FR53).
@export_range(0.0, 1.0) var parents_letter_percent: float = 0.25
## Pães caseiros do embarque (Story 4.10).
@export var farewell_bread_amount: int = 3
## Estoque da loja do Teo: id do item (ContentDB) -> preço, na ordem de exibição.
@export var shop_prices: Dictionary = {
	&"sanduiche": 8,
	&"prato_do_dia": 18,
	&"suco_de_frutas": 8,
	&"cha_gelado": 18,
	&"pocao_pequena": 20,
	&"pocao_de_vigor": 20,
	&"pocao_de_energia": 25,
	&"mapa_vila_allegria": 10,
}
## Seção da loja de cada item de `shop_prices` (food, drinks, potions, maps). O
## tipo do item não basta: sanduíche e Poção de Cura são os dois cura de Vida.
## Item sem seção aparece nos itens básicos.
@export var shop_categories: Dictionary = {
	&"sanduiche": &"food",
	&"prato_do_dia": &"food",
	&"suco_de_frutas": &"drinks",
	&"cha_gelado": &"drinks",
	&"pocao_pequena": &"potions",
	&"pocao_de_vigor": &"potions",
	&"pocao_de_energia": &"potions",
	&"mapa_vila_allegria": &"maps",
}
## Adornos vendidos (itens básicos), todos por `adornment_price`. Lista explícita
## porque nem todo adorno futuro vai à venda.
@export var shop_adornments: Array[StringName] = [&"amuleto_draconico", &"entalhe_de_bestas", &"ninho_de_palha_de_golens", &"pena_espiritual"]
## Venda (Story 9.11): fração do MENOR preço de compra do item que a loja paga,
## arredondada para baixo. Até 1, para comprar e vender nunca dar lucro.
@export_range(0.0, 1.0) var sell_price_factor: float = 0.5

@export_group("Sinergia")
## Bônus de acerto da criatura do jogador pela classe do aluno (FR22; GDD M2,
## valores [ASSUMPTION] a validar no balanceamento). Formato:
## {&"<id da espécie>": {&"<id da classe>": bônus}}. A chave é o species_id do
## ContentDB, que não muda na evolução. Espécie ou classe fora da tabela = 0.
## As 4 espécies de ovo inicial estão aqui (Story 3.1).
@export var species_class_synergy: Dictionary = {
	&"dragao_do_fim_filhote": {&"mago": 3, &"espadachim": 2, &"curandeiro": 0, &"defensor": 1},
	&"lobo_negro_do_mar": {&"mago": 0, &"espadachim": 3, &"curandeiro": 1, &"defensor": 2},
	&"serpente_basilisco": {&"mago": 2, &"espadachim": 0, &"curandeiro": 3, &"defensor": 1},
	&"tartaruga_de_cristal": {&"mago": 1, &"espadachim": 0, &"curandeiro": 2, &"defensor": 3},
}

@export_group("Exploração")
## Raio (células) que a névoa da região abre em volta do aluno (Story 5.1).
@export var fog_reveal_radius: int = 7

## Dias para um ninho colhido ter ovo de novo (Story 5.3; [ASSUMPTION]).
@export var nest_refill_days: int = 7
## Chance de cada criatura do encontro escondido ser fêmea (Story 5.3).
@export_range(0.0, 1.0) var wild_female_chance: float = 0.5

@export_group("Amizade")
## Pontos por resposta (FR46). Linha = saldo de atitudes (afinidades menos
## aversões) de -2 a +2; colunas x, y, z = resposta negativa, neutra e positiva.
@export var friendship_points: Array[Vector3i] = [
	Vector3i(-4, -2, 1),
	Vector3i(-2, -1, 1),
	Vector3i(-1, 0, 1),
	Vector3i(-1, 1, 2),
	Vector3i(-1, 2, 4),
]
## Com quantos NPCs uma conversa vale pontos no toque de recolher e em cada um
## dos outros períodos (FR48); por NPC é sempre uma por dia.
@export var friendship_talks_night: int = 3
@export var friendship_talks_day: int = 1
## Nível de amizade a partir do qual a aversão de raça do NPC some (FR47).
@export var friendship_aversion_fade_level: int = 5
## Pontos que travam cada nível, do 1 ao 6 (FR47): chegando lá, só a missão de
## grau faz o nível subir.
@export var friendship_thresholds: Array[int] = [4, 6, 8, 10, 12, 14]
## Desconto (%) do serviço shop_discount na loja do Teo (Story 6.3).
@export_range(0, 99) var friendship_shop_discount_percent: int = 10

@export_group("PvP")
## Intervalo entre as buscas de sala (Story 8.2): menor que isto martela o Steam.
@export var matchmaking_search_interval_sec: float = 5.0
## A cada tanto sem achar, a procura aceita mais uma liga de distância (FR61).
@export var matchmaking_widen_after_sec: float = 20.0
## Quanto uma sala que não deu para entrar fica de lado.
@export var matchmaking_retry_room_sec: float = 30.0
## Pontuação (Story 8.6, FR62): a vitória soma 1d(este) + as vitórias seguidas.
@export var pvp_win_die: int = 10
## A derrota tira 1d(este).
@export var pvp_loss_die: int = 20
## Para subir de liga são precisos estes pontos (a promoção os gasta)...
@export var pvp_promotion_points: int = 100
## ...e esta sequência de vitórias, ao mesmo tempo.
@export var pvp_promotion_streak: int = 3
## Quem sai no meio de uma partida perde estes pontos e a sequência (Story 8.7).
@export var pvp_desertion_penalty: int = 20

@export_group("Debug")
## Combate de debug (tecla C): criatura do jogador contra a do inimigo.
@export var debug_player_species: StringName = &"slime"
@export var debug_enemy_species: StringName = &"lobo_sombrio"

static var _current: BalanceConfig


## Bônus de acerto da espécie `species_id` com a classe `class_id` (FR22).
## 0 quando falta a espécie, a classe ou a linha. Aceita chave StringName ou
## String (o Inspector cria String). Valor não numérico vale 0 e valor fora de
## 0..3 é limitado à faixa; os dois avisam no log uma vez por par.
func synergy_bonus(species_id: StringName, class_id: StringName) -> int:
	if species_id == &"" or class_id == &"":
		return 0
	var row = _get_either(species_class_synergy, species_id)
	if not row is Dictionary:
		return 0
	var value = _get_either(row, class_id)
	if value == null:
		return 0
	if not (value is int or value is float):
		_warn_synergy_once(species_id, class_id, "Sinergia nao numerica (%s x %s); usando 0" % [species_id, class_id])
		return 0
	var clamped := clampi(int(value), SYNERGY_MIN, SYNERGY_MAX)
	if clamped != int(value):
		_warn_synergy_once(species_id, class_id, "Sinergia fora da faixa (%s x %s = %d); usando %d" % [species_id, class_id, int(value), clamped])
	return clamped


## Pares (espécie|classe) que já avisaram: o acerto roda a cada ataque.
var _synergy_warned: Dictionary = {}


static func _get_either(table: Dictionary, key: StringName) -> Variant:
	if table.has(key):
		return table[key]
	return table.get(String(key))


func _warn_synergy_once(species_id: StringName, class_id: StringName, message: String) -> void:
	var pair := "%s|%s" % [species_id, class_id]
	if _synergy_warned.has(pair):
		return
	_synergy_warned[pair] = true
	Log.warn("balance", message)


## CD do teste de Carisma contra um alvo de nível `level` (FR23).
func charm_dc(level: int) -> int:
	return charm_dc_base + floori(level * charm_dc_per_level)


## Instância ativa (carregada na primeira chamada e mantida em cache).
static func current() -> BalanceConfig:
	if _current == null:
		_current = load(DEFAULT_PATH) as BalanceConfig
		if _current == null:
			## Sem o .tres o jogo segue com os padrões do script.
			push_warning("BalanceConfig: %s nao carregou; usando valores padrao" % DEFAULT_PATH)
			_current = BalanceConfig.new()
	return _current
