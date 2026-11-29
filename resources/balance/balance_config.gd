class_name BalanceConfig
extends Resource
## Números de regra de jogo num lugar só (arquitetura: Cross-cutting Concerns >
## Configuration). Os sistemas leem daqui em vez de constantes espalhadas.
## A instância usada pelo jogo é res://data/balance/balance.tres, que é a fonte
## da verdade: os valores estão escritos nela. Os padrões abaixo só valem se o
## .tres não carregar (fallback com aviso); mantê-los iguais ao .tres.
## Valores iniciais = constantes antigas do protótipo (Story 1.1 não muda regra).

const DEFAULT_PATH := "res://data/balance/balance.tres"

@export_group("Combate")
## Duração padrão (turnos) de efeitos aplicados sem duração explícita.
@export var effect_duration_turns: int = 3
## Ações bônus da bolsa (item ou troca) por combate.
@export var bonus_actions_per_combat: int = 3
## Fração do XP do nível do inimigo que vira XP de vitória.
@export var xp_percent_of_enemy_level: float = 0.1
## Multiplicador da "Fraqueza de categoria" do protótipo (vulnerabilidade).
@export var category_weakness_multiplier: float = 1.5
## Fuga tem sucesso com 1d20 > este valor (ou 20 natural).
@export var flee_threshold: int = 10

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
## Chance de um encontro selvagem vir em ninhada (1d6 cópias).
@export var litter_chance: float = 0.3

static var _current: BalanceConfig


## Instância ativa (carregada na primeira chamada e mantida em cache).
static func current() -> BalanceConfig:
	if _current == null:
		_current = load(DEFAULT_PATH) as BalanceConfig
		if _current == null:
			## Sem o .tres o jogo segue com os padrões do script.
			push_warning("BalanceConfig: %s nao carregou; usando valores padrao" % DEFAULT_PATH)
			_current = BalanceConfig.new()
	return _current
