class_name DamageType
extends RefCounted

## Taxonomia de dano do sistema "Son of History" (pagina "Danos & Efeitos" do
## Notion). Substitui o antigo uso de CreatureType como "tipo de dano" dos
## ataques (AttackData.damage_type). CreatureType continua existindo, mas
## agora serve so pra especie/classificacao da criatura (creature.types),
## sem nenhum papel em calculo de dano — ver nota no topo de combat.gd.
enum Category { FISICO, MAGICO, ARCANO }

enum Type {
	## Fisicos — ignoram armadura magica.
	DILACERANTE, CORTANTE, PERFURANTE, IMPACTANTE,
	## Magicos — ignoram armadura fisica. A fonte nao detalhou cada um alem
	## do nome; usados como estao.
	MENTAL, RUNICO, SAGRADO, ALQUIMICO, IMPURO, ENERGIZADO, COSMICO, ESPIRITUAL,
	## Arcanos — ignoram armadura magica; interagem entre si tipo pedra-papel-tesoura
	## (ver ARCANE_MATRIX abaixo).
	PLASMATICO, QUIMICO, IGNEO, ELETRICO, SONORO, AEREO, LUNAR, SANGUINEO,
	ROCHOSO, VEGETAL, HIDRICO, SOLAR, GELIDO,
}

const Loc := preload("res://common/loc.gd")
const CATEGORY_BY_TYPE := {
	Type.DILACERANTE: Category.FISICO,
	Type.CORTANTE: Category.FISICO,
	Type.PERFURANTE: Category.FISICO,
	Type.IMPACTANTE: Category.FISICO,

	Type.MENTAL: Category.MAGICO,
	Type.RUNICO: Category.MAGICO,
	Type.SAGRADO: Category.MAGICO,
	Type.ALQUIMICO: Category.MAGICO,
	Type.IMPURO: Category.MAGICO,
	Type.ENERGIZADO: Category.MAGICO,
	Type.COSMICO: Category.MAGICO,
	Type.ESPIRITUAL: Category.MAGICO,

	Type.PLASMATICO: Category.ARCANO,
	Type.QUIMICO: Category.ARCANO,
	Type.IGNEO: Category.ARCANO,
	Type.ELETRICO: Category.ARCANO,
	Type.SONORO: Category.ARCANO,
	Type.AEREO: Category.ARCANO,
	Type.LUNAR: Category.ARCANO,
	Type.SANGUINEO: Category.ARCANO,
	Type.ROCHOSO: Category.ARCANO,
	Type.VEGETAL: Category.ARCANO,
	Type.HIDRICO: Category.ARCANO,
	Type.SOLAR: Category.ARCANO,
	Type.GELIDO: Category.ARCANO,
}

const NAMES := {
	Type.DILACERANTE: "Dilacerante", Type.CORTANTE: "Cortante",
	Type.PERFURANTE: "Perfurante", Type.IMPACTANTE: "Impactante",
	Type.MENTAL: "Mental", Type.RUNICO: "Runico", Type.SAGRADO: "Sagrado",
	Type.ALQUIMICO: "Alquimico", Type.IMPURO: "Impuro", Type.ENERGIZADO: "Energizado",
	Type.COSMICO: "Cosmico", Type.ESPIRITUAL: "Espiritual",
	Type.PLASMATICO: "Plasmatico", Type.QUIMICO: "Quimico", Type.IGNEO: "Igneo",
	Type.ELETRICO: "Eletrico", Type.SONORO: "Sonoro", Type.AEREO: "Aereo",
	Type.LUNAR: "Lunar", Type.SANGUINEO: "Sanguineo", Type.ROCHOSO: "Rochoso",
	Type.VEGETAL: "Vegetal", Type.HIDRICO: "Hidrico", Type.SOLAR: "Solar", Type.GELIDO: "Gelido",
}

## So os tipos Arcanos entram na matriz pedra-papel-tesoura abaixo.
const ARCANE_TYPES: Array = [
	Type.PLASMATICO, Type.QUIMICO, Type.IGNEO, Type.ELETRICO, Type.SONORO,
	Type.AEREO, Type.LUNAR, Type.SANGUINEO, Type.ROCHOSO, Type.VEGETAL,
	Type.HIDRICO, Type.SOLAR, Type.GELIDO,
]

enum ArcaneRelation { IGUALDADE, RESISTE, FRAQUEZA, ANULA }

static func category_of(type: Type) -> Category:
	return CATEGORY_BY_TYPE.get(type, Category.FISICO)

static func type_name(type: Type) -> String:
	return Loc.t(NAMES.get(type, "?"))

static func category_name(category: Category) -> String:
	match category:
		Category.FISICO: return Loc.t("Fisico")
		Category.MAGICO: return Loc.t("Magico")
		Category.ARCANO: return Loc.t("Arcano")
		_: return "?"

## Listas literais tiradas da pagina "Danos & Efeitos", da perspectiva de
## quem DEFENDE (ex: Plasmatico Resiste a [...] = um defensor Plasmatico
## resiste a ataques desses tipos). NAO forcei simetria entre linhas — a
## fonte tem assimetrias entre como um tipo trata o outro e vice-versa, e
## isso foi mantido de proposito.
##
## A fonte tambem tinha 4 conflitos DENTRO da mesma linha (o mesmo tipo
## atacante listado em duas categorias de relacao pro mesmo defensor):
##   - Plasmatico: Lunar aparece em Resiste E em Anula.
##   - Sanguineo: Lunar aparece em Fraqueza E em Igualdade.
##   - Solar: Rochoso aparece em Fraqueza E em Igualdade.
##   - Solar: Solar(self) aparece em Igualdade E em Resiste.
## Resolvidos com uma prioridade fixa (a mais forte vence):
##   Anula > Resiste > Fraqueza > Igualdade.
## Isso e' uma decisao de implementacao, nao uma correcao da fonte — o
## Notion original provavelmente tem um erro de digitacao em algum desses
## pares e vale conferir/ajustar depois.
const _RAW_RELATIONS := {
	Type.PLASMATICO: {
		ArcaneRelation.RESISTE: [Type.IGNEO, Type.HIDRICO, Type.ROCHOSO, Type.LUNAR, Type.VEGETAL, Type.ELETRICO, Type.SANGUINEO, Type.QUIMICO, Type.GELIDO],
		ArcaneRelation.FRAQUEZA: [Type.AEREO, Type.SOLAR],
		ArcaneRelation.ANULA: [Type.LUNAR],
		ArcaneRelation.IGUALDADE: [Type.PLASMATICO, Type.SONORO],
	},
	Type.QUIMICO: {
		ArcaneRelation.FRAQUEZA: [Type.ROCHOSO, Type.SOLAR, Type.PLASMATICO, Type.QUIMICO, Type.GELIDO],
		ArcaneRelation.IGUALDADE: [Type.IGNEO, Type.LUNAR, Type.ELETRICO, Type.SONORO],
		ArcaneRelation.RESISTE: [Type.HIDRICO, Type.AEREO, Type.VEGETAL, Type.SANGUINEO],
	},
	Type.IGNEO: {
		ArcaneRelation.ANULA: [Type.LUNAR],
		ArcaneRelation.FRAQUEZA: [Type.HIDRICO, Type.ROCHOSO, Type.AEREO, Type.PLASMATICO],
		ArcaneRelation.IGUALDADE: [Type.SONORO, Type.QUIMICO, Type.SOLAR, Type.ELETRICO],
		ArcaneRelation.RESISTE: [Type.VEGETAL, Type.SANGUINEO, Type.IGNEO, Type.GELIDO],
	},
	Type.ELETRICO: {
		ArcaneRelation.ANULA: [Type.LUNAR],
		ArcaneRelation.FRAQUEZA: [Type.ROCHOSO, Type.VEGETAL, Type.PLASMATICO],
		ArcaneRelation.IGUALDADE: [Type.SOLAR, Type.IGNEO, Type.QUIMICO],
		ArcaneRelation.RESISTE: [Type.HIDRICO, Type.AEREO, Type.ELETRICO, Type.SANGUINEO, Type.SONORO, Type.GELIDO],
	},
	Type.SONORO: {
		ArcaneRelation.FRAQUEZA: [Type.ROCHOSO, Type.ELETRICO, Type.SOLAR],
		ArcaneRelation.IGUALDADE: [Type.QUIMICO, Type.LUNAR, Type.IGNEO, Type.SONORO, Type.PLASMATICO, Type.SANGUINEO, Type.VEGETAL],
		ArcaneRelation.RESISTE: [Type.AEREO, Type.GELIDO],
	},
	Type.AEREO: {
		ArcaneRelation.ANULA: [Type.AEREO],
		ArcaneRelation.FRAQUEZA: [Type.SONORO, Type.QUIMICO, Type.ROCHOSO, Type.ELETRICO, Type.GELIDO],
		ArcaneRelation.IGUALDADE: [Type.HIDRICO],
		ArcaneRelation.RESISTE: [Type.SOLAR, Type.LUNAR, Type.VEGETAL, Type.PLASMATICO, Type.SANGUINEO, Type.IGNEO],
	},
	Type.LUNAR: {
		ArcaneRelation.ANULA: [Type.SOLAR, Type.IGNEO, Type.ELETRICO, Type.PLASMATICO],
		ArcaneRelation.FRAQUEZA: [Type.AEREO, Type.GELIDO],
		ArcaneRelation.IGUALDADE: [Type.QUIMICO, Type.ROCHOSO, Type.VEGETAL, Type.SONORO],
		ArcaneRelation.RESISTE: [Type.HIDRICO, Type.LUNAR, Type.SANGUINEO],
	},
	Type.SANGUINEO: {
		ArcaneRelation.ANULA: [Type.HIDRICO],
		ArcaneRelation.FRAQUEZA: [Type.IGNEO, Type.ROCHOSO, Type.AEREO, Type.SOLAR, Type.LUNAR, Type.ELETRICO, Type.PLASMATICO, Type.QUIMICO, Type.GELIDO],
		ArcaneRelation.IGUALDADE: [Type.LUNAR, Type.SONORO],
		ArcaneRelation.RESISTE: [Type.SANGUINEO],
	},
	Type.ROCHOSO: {
		ArcaneRelation.FRAQUEZA: [Type.HIDRICO, Type.PLASMATICO, Type.VEGETAL],
		ArcaneRelation.IGUALDADE: [Type.SOLAR, Type.LUNAR],
		ArcaneRelation.RESISTE: [Type.AEREO, Type.ELETRICO, Type.SONORO, Type.QUIMICO, Type.ROCHOSO, Type.IGNEO, Type.SANGUINEO, Type.GELIDO],
	},
	Type.VEGETAL: {
		ArcaneRelation.FRAQUEZA: [Type.IGNEO, Type.AEREO, Type.PLASMATICO, Type.QUIMICO, Type.GELIDO],
		ArcaneRelation.IGUALDADE: [Type.SONORO, Type.SANGUINEO, Type.LUNAR],
		ArcaneRelation.RESISTE: [Type.HIDRICO, Type.ROCHOSO, Type.SOLAR, Type.VEGETAL, Type.ELETRICO],
	},
	Type.HIDRICO: {
		ArcaneRelation.ANULA: [Type.SANGUINEO],
		ArcaneRelation.FRAQUEZA: [Type.LUNAR, Type.VEGETAL, Type.ELETRICO, Type.PLASMATICO, Type.QUIMICO, Type.SONORO, Type.GELIDO],
		ArcaneRelation.IGUALDADE: [Type.AEREO],
		ArcaneRelation.RESISTE: [Type.IGNEO, Type.ROCHOSO, Type.SOLAR, Type.HIDRICO],
	},
	Type.SOLAR: {
		ArcaneRelation.ANULA: [Type.LUNAR],
		ArcaneRelation.FRAQUEZA: [Type.ROCHOSO, Type.AEREO, Type.VEGETAL],
		ArcaneRelation.IGUALDADE: [Type.SOLAR, Type.ROCHOSO, Type.IGNEO],
		ArcaneRelation.RESISTE: [Type.PLASMATICO, Type.SANGUINEO, Type.QUIMICO, Type.SONORO, Type.SOLAR, Type.GELIDO],
	},
	Type.GELIDO: {
		ArcaneRelation.FRAQUEZA: [Type.SONORO, Type.PLASMATICO, Type.ELETRICO, Type.SOLAR, Type.ROCHOSO, Type.IGNEO],
		ArcaneRelation.IGUALDADE: [Type.GELIDO],
		ArcaneRelation.RESISTE: [Type.HIDRICO, Type.SANGUINEO, Type.VEGETAL, Type.AEREO, Type.QUIMICO, Type.LUNAR],
	},
}

## Matriz final ja resolvida: ARCANE_MATRIX[defensor][atacante] = ArcaneRelation.
## Construida uma vez, na ordem de prioridade Igualdade < Fraqueza < Resiste < Anula
## (cada passo sobrescreve o anterior nos pares em conflito).
static var ARCANE_MATRIX: Dictionary = _build_matrix()

static func _build_matrix() -> Dictionary:
	var matrix := {}
	for defender in ARCANE_TYPES:
		var row := {}
		for attacker in ARCANE_TYPES:
			row[attacker] = ArcaneRelation.IGUALDADE
		matrix[defender] = row

	for order in [ArcaneRelation.FRAQUEZA, ArcaneRelation.RESISTE, ArcaneRelation.ANULA]:
		for defender in _RAW_RELATIONS.keys():
			var attackers: Array = _RAW_RELATIONS[defender].get(order, [])
			for attacker in attackers:
				matrix[defender][attacker] = order

	return matrix

## relacao do ponto de vista de quem DEFENDE, levando um ataque do tipo attacker_type.
static func get_arcane_relation(defender_type: Type, attacker_type: Type) -> ArcaneRelation:
	if not ARCANE_MATRIX.has(defender_type) or not ARCANE_MATRIX[defender_type].has(attacker_type):
		return ArcaneRelation.IGUALDADE
	return ARCANE_MATRIX[defender_type][attacker_type]

static func relation_name(relation: ArcaneRelation) -> String:
	match relation:
		ArcaneRelation.IGUALDADE: return Loc.t("Igualdade")
		ArcaneRelation.RESISTE: return Loc.t("Resiste")
		ArcaneRelation.FRAQUEZA: return Loc.t("Fraqueza")
		ArcaneRelation.ANULA: return Loc.t("Anula")
		_: return "?"
