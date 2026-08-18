class_name EffectData
extends Resource

## Lista unica de efeitos, reaproveitada por habilidades de criatura e por
## itens. Cada efeito pertence a um grupo:
## - Guarda: efeito positivo (cura, fortalecer).
## - Efeito Negativo: prejudica o alvo (enfraquecer, envenenar).
## - Controle: restringe as acoes do alvo (atordoar).
enum EffectType {
	CURA,
	BUFF_ATAQUE,
	BUFF_DEFESA,
	DEBUFF_ATAQUE,
	DEBUFF_DEFESA,
	ATORDOAR,
	ENVENENAR,
}

enum Group { GUARDA, NEGATIVO, CONTROLE }

const GROUP_BY_TYPE := {
	EffectType.CURA: Group.GUARDA,
	EffectType.BUFF_ATAQUE: Group.GUARDA,
	EffectType.BUFF_DEFESA: Group.GUARDA,
	EffectType.DEBUFF_ATAQUE: Group.NEGATIVO,
	EffectType.DEBUFF_DEFESA: Group.NEGATIVO,
	EffectType.ENVENENAR: Group.NEGATIVO,
	EffectType.ATORDOAR: Group.CONTROLE,
}

@export var effect_type: EffectType = EffectType.CURA

## Se true, "magnitude" e o numero de lados do dado (ex: 20 = rola 1d20 no uso).
## Se false, "magnitude" e um valor fixo (pontos de atributo, dano por turno etc).
@export var uses_dice: bool = true
@export var magnitude: int = 20

func get_group() -> Group:
	return GROUP_BY_TYPE.get(effect_type, Group.NEGATIVO)

static func group_name(g: Group) -> String:
	match g:
		Group.GUARDA: return "Guarda"
		Group.NEGATIVO: return "Efeito Negativo"
		Group.CONTROLE: return "Controle"
		_: return "?"

static func type_name(t: EffectType) -> String:
	match t:
		EffectType.CURA: return "Cura"
		EffectType.BUFF_ATAQUE: return "Fortalecer Ataque"
		EffectType.BUFF_DEFESA: return "Fortalecer Defesa"
		EffectType.DEBUFF_ATAQUE: return "Enfraquecer Ataque"
		EffectType.DEBUFF_DEFESA: return "Enfraquecer Defesa"
		EffectType.ATORDOAR: return "Atordoar"
		EffectType.ENVENENAR: return "Envenenar"
		_: return "?"
