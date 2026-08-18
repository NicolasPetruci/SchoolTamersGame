class_name CreatureType
extends RefCounted

## As 11 tipagens de especie do guia (guia_tipagens_criaturas_rpg.md).
enum Type {
	BESTAS,
	HUMANOIDES,
	MORTOS_VIVOS,
	DEMONIOS,
	CELESTIAIS,
	DRACONICOS,
	FADAS,
	ELEMENTAIS,
	GOLENS,
	ESPIRITUAIS,
	SINTETICOS,
}

enum Relation { NORMAL, VANTAGEM, RESISTENCIA, IMUNE }

const NAMES := {
	Type.BESTAS: "Bestas",
	Type.HUMANOIDES: "Humanoides",
	Type.MORTOS_VIVOS: "Mortos-Vivos",
	Type.DEMONIOS: "Demonios",
	Type.CELESTIAIS: "Celestiais",
	Type.DRACONICOS: "Draconicos",
	Type.FADAS: "Fadas",
	Type.ELEMENTAIS: "Elementais",
	Type.GOLENS: "Golens",
	Type.ESPIRITUAIS: "Espirituais",
	Type.SINTETICOS: "Sinteticos",
}

## MATRIX[atacante][defensor] = Relation. Transcrita diretamente da Matriz de
## Combate 11x11 (secao 3) do guia — essa e a fonte usada como oficial quando
## ela divergia da prosa das secoes 2/4 (ver aviso no chat).
const MATRIX := [
	# BESTAS ataca:
	[Relation.NORMAL, Relation.VANTAGEM, Relation.NORMAL, Relation.NORMAL, Relation.RESISTENCIA, Relation.RESISTENCIA, Relation.VANTAGEM, Relation.RESISTENCIA, Relation.NORMAL, Relation.IMUNE, Relation.NORMAL],
	# HUMANOIDES ataca:
	[Relation.VANTAGEM, Relation.NORMAL, Relation.NORMAL, Relation.NORMAL, Relation.NORMAL, Relation.NORMAL, Relation.RESISTENCIA, Relation.RESISTENCIA, Relation.VANTAGEM, Relation.IMUNE, Relation.NORMAL],
	# MORTOS_VIVOS ataca:
	[Relation.VANTAGEM, Relation.VANTAGEM, Relation.NORMAL, Relation.RESISTENCIA, Relation.RESISTENCIA, Relation.NORMAL, Relation.NORMAL, Relation.NORMAL, Relation.RESISTENCIA, Relation.NORMAL, Relation.IMUNE],
	# DEMONIOS ataca:
	[Relation.NORMAL, Relation.VANTAGEM, Relation.NORMAL, Relation.NORMAL, Relation.VANTAGEM, Relation.RESISTENCIA, Relation.RESISTENCIA, Relation.NORMAL, Relation.NORMAL, Relation.NORMAL, Relation.RESISTENCIA],
	# CELESTIAIS ataca:
	[Relation.NORMAL, Relation.NORMAL, Relation.VANTAGEM, Relation.VANTAGEM, Relation.NORMAL, Relation.NORMAL, Relation.NORMAL, Relation.NORMAL, Relation.NORMAL, Relation.NORMAL, Relation.NORMAL],
	# DRACONICOS ataca:
	[Relation.RESISTENCIA, Relation.VANTAGEM, Relation.NORMAL, Relation.RESISTENCIA, Relation.RESISTENCIA, Relation.NORMAL, Relation.NORMAL, Relation.RESISTENCIA, Relation.VANTAGEM, Relation.NORMAL, Relation.NORMAL],
	# FADAS ataca:
	[Relation.RESISTENCIA, Relation.RESISTENCIA, Relation.NORMAL, Relation.RESISTENCIA, Relation.NORMAL, Relation.VANTAGEM, Relation.IMUNE, Relation.VANTAGEM, Relation.RESISTENCIA, Relation.NORMAL, Relation.RESISTENCIA],
	# ELEMENTAIS ataca:
	[Relation.VANTAGEM, Relation.RESISTENCIA, Relation.NORMAL, Relation.IMUNE, Relation.NORMAL, Relation.RESISTENCIA, Relation.RESISTENCIA, Relation.NORMAL, Relation.VANTAGEM, Relation.NORMAL, Relation.VANTAGEM],
	# GOLENS ataca:
	[Relation.NORMAL, Relation.RESISTENCIA, Relation.RESISTENCIA, Relation.NORMAL, Relation.NORMAL, Relation.NORMAL, Relation.VANTAGEM, Relation.IMUNE, Relation.NORMAL, Relation.VANTAGEM, Relation.NORMAL],
	# ESPIRITUAIS ataca:
	[Relation.VANTAGEM, Relation.VANTAGEM, Relation.IMUNE, Relation.NORMAL, Relation.IMUNE, Relation.NORMAL, Relation.RESISTENCIA, Relation.NORMAL, Relation.IMUNE, Relation.NORMAL, Relation.NORMAL],
	# SINTETICOS ataca:
	[Relation.NORMAL, Relation.NORMAL, Relation.VANTAGEM, Relation.RESISTENCIA, Relation.NORMAL, Relation.NORMAL, Relation.RESISTENCIA, Relation.NORMAL, Relation.NORMAL, Relation.VANTAGEM, Relation.NORMAL],
]

static func get_relation(attacker: Type, defender: Type) -> Relation:
	return MATRIX[attacker][defender]

static func get_multiplier(relation: Relation) -> float:
	match relation:
		Relation.VANTAGEM: return 1.5
		Relation.RESISTENCIA: return 0.5
		Relation.IMUNE: return 0.0
		_: return 1.0

## Testa um unico tipo de ataque contra todos os tipos do defensor, multiplicando
## o modificador de cada par (defensor com 2 tipos = os dois contam). Qualquer
## par Imune (0x) zera o dano total. Sem tipos no defensor = sem modificador.
static func get_type_vs_defenders_multiplier(attack_type: Type, defender_types: Array) -> float:
	if defender_types.is_empty():
		return 1.0
	var multiplier := 1.0
	for d in defender_types:
		multiplier *= get_multiplier(get_relation(attack_type, d))
	return multiplier

static func type_name(t: Type) -> String:
	return NAMES.get(t, "?")
