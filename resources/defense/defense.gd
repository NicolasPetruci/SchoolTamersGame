class_name DefenseData
extends Resource

## Uma das 5 Defesas da pagina "Danos & Efeitos". Uma criatura/equipamento
## pode ter varias (CreatureData.defenses e' um Array[DefenseData]).
enum Kind {
	ESPECIAL,    ## Anula ate 6 tipos de Efeitos/Controles de Grupo (blocked_effects).
	ESPECIFICA,  ## Substitui 1 das 3 Defesas Comuns; anula 1-3 tipos de Dano (blocked_damage_types) + efeito associado.
	ARCANA,      ## Resiste a Danos Arcanos (reduz pela metade), imune aos controles de grupo deles.
	FISICA,      ## Resiste a Danos Fisicos (reduz pela metade; duas Defesas Fisicas = duas reducoes).
	MAGICA,      ## Resiste a Danos Magicos (reduz pela metade), imune aos efeitos deles.
}

const Loc := preload("res://common/loc.gd")
const MAX_ESPECIAL_EFFECTS := 6
const MAX_ESPECIFICA_TYPES := 3

@export var kind: Kind = Kind.FISICA

## So usado quando kind == ESPECIFICA: quais tipos de dano essa defesa anula
## completamente (ate 3).
@export var blocked_damage_types: Array[DamageType.Type] = []

## So usado quando kind == ESPECIAL: quais Guardas/Controles de Grupo essa
## defesa anula (ate 6). Guarda o "Kind" combinado do EffectCatalog.
@export var blocked_effects: Array[EffectCatalog.Kind] = []

static func kind_name(kind: Kind) -> String:
	match kind:
		Kind.ESPECIAL: return Loc.t("Defesa Especial")
		Kind.ESPECIFICA: return Loc.t("Defesa Especifica")
		Kind.ARCANA: return Loc.t("Defesa Arcana")
		Kind.FISICA: return Loc.t("Defesa Fisica")
		Kind.MAGICA: return Loc.t("Defesa Magica")
		_: return "?"
