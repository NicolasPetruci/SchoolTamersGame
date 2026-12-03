@tool
class_name AttackData
extends Resource

enum AttackKind { MAGIA, TECNICA }
enum CostType { NENHUM, VIGOR, MANA, KI, USOS, RUNAS, BRUXARIAS, FEITICARIAS }

@export var attack_name: String = ""
@export_multiline var description: String = ""
@export var kind: AttackKind = AttackKind.TECNICA

## Atributo usado para acerto/dano deste ataque.
@export var attribute_used: CombatAttributes.AttributeType = CombatAttributes.AttributeType.COMBATE

@export var cost_type: CostType = CostType.VIGOR
@export var cost_amount: int = 0

## Dano rolado como 1dX (ex: 6 = 1d6) somado ao atributo usado.
@export var damage_dice: int = 6
@export var range_squares: int = 1

## Se marcado, este ataque nao usa alvo unico: ao ser usado, acerta
## imediatamente TODAS as unidades inimigas vivas dentro de range_squares de
## quem ataca (raio, nao precisa de celula-alvo), sem checagem de esquiva e
## sem ser bloqueado por quem estiver "no meio" — ver CombatController.use_area_attack.
@export var is_area_effect: bool = false

## Se marcado, este ataque tem um DamageType associado (taxonomia "Danos &
## Efeitos" — ver resources/damage_type/damage_type.gd). So o tipo Arcano
## tem a matriz pedra-papel-tesoura (+ o bonus de "mesmo tipo" contra as
## arcane_affinities da propria criatura); Fisico/Magico interagem com as
## Defesas do alvo (DefenseData) em vez de matriz de tipo. Ataque basico
## nunca usa isso (sempre neutro) — ver combat.gd.
@export var has_damage_type: bool = false
@export var damage_type: DamageType.Type = DamageType.Type.DILACERANTE:
	set(value):
		damage_type = value
		notify_property_list_changed()

## Categoria calculada do damage_type acima — so leitura, pra referencia
## rapida de quem esta criando o ataque (ex: saber se ignora armadura fisica
## ou magica sem precisar decorar a taxonomia).
@export var damage_category_reference: String:
	get:
		if not has_damage_type:
			return ""
		var category := DamageType.category_of(damage_type)
		var note := ""
		match category:
			DamageType.Category.FISICO: note = "ignora armadura magica"
			DamageType.Category.MAGICO: note = "ignora armadura fisica"
			DamageType.Category.ARCANO: note = "ignora armadura magica; usa a matriz arcana pedra-papel-tesoura"
		return "%s (%s)" % [DamageType.category_name(category), note]
	set(_value):
		pass

## Efeito extra (Guarda/Controle de Grupo/Efeito Especial do EffectCatalog)
## que este ataque aplica alem do dano, se marcado. Ex: um ataque "Mordida
## Venenosa" pode ter has_bonus_effect=true e bonus_effect=ENVENENADO.
@export var has_bonus_effect: bool = false
@export var bonus_effect: EffectCatalog.Kind = EffectCatalog.Kind.ENVENENADO:
	set(value):
		bonus_effect = value
		notify_property_list_changed()

## Magnitude "base" do bonus_effect (o que ela significa depende do efeito —
## pontos de atributo, dano por turno, etc). Ignorada se
## bonus_effect_use_level_scaling estiver marcado (nesse caso vem de
## EffectLevelScaling a partir do nivel de quem ataca).
@export var bonus_effect_magnitude: int = 1

## Se true, magnitude/duracao do bonus_effect (quando aplicavel) vem da
## escala por nivel (EffectLevelScaling) em vez dos valores fixos acima.
@export var bonus_effect_use_level_scaling: bool = true

## Definicao completa do bonus_effect selecionado acima — so leitura, texto
## de referencia (duracao, CD, teste de resistencia) pra quem esta criando o
## ataque. Ver EffectCatalog.describe().
@export_multiline var bonus_effect_description: String:
	get:
		if not has_bonus_effect:
			return ""
		return EffectCatalog.describe(bonus_effect)
	set(_value):
		pass
