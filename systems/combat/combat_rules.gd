class_name CombatRules
extends RefCounted
## Regras puras de combate (GDD FR2-FR4): acerto, esquiva, defesa, críticos e
## iniciativa. Sem nó, sem log e sem dado: quem chama rola e passa os
## números, para que as regras possam ser testadas com valores fixos.
##
## Quem chama rola o dado só quando a regra precisa dele (ex.: o d20 de
## defesa só existe se o alvo tem esquiva e está defendendo). Assim a
## sequência de rolagens de um combate não muda e o mesmo seed reproduz a luta.

const HEIGHT_TO_HIT_MODIFIER := 5
const NATURAL_CRITICAL := 20
const NATURAL_FUMBLE := 1


## 20 natural do atacante (ou do defensor, que bloqueia). As consequências
## ficam com cada ação: no ataque, dano ×2 sem gastar o custo; na fuga, foge.
static func is_critical(natural: int) -> bool:
	return natural == NATURAL_CRITICAL


## 1 natural. As consequências ficam com cada ação: ataque único dá
## contra-ataque e gasta o custo; ataque em área só falha e gasta o custo;
## defesa deixa o golpe acertar; fuga dá ataque garantido ao inimigo.
static func is_fumble(natural: int) -> bool:
	return natural == NATURAL_FUMBLE


## Altura só conta entre células coladas: atacar de baixo para cima dá -5,
## de cima para baixo dá +5.
static func height_to_hit_modifier(attacker_height: int, target_height: int, adjacent: bool) -> int:
	if not adjacent:
		return 0
	var diff := target_height - attacker_height
	if diff > 0:
		return -HEIGHT_TO_HIT_MODIFIER
	elif diff < 0:
		return HEIGHT_TO_HIT_MODIFIER
	return 0


## Iniciativa = 1d20 + Sentidos.
static func initiative(natural: int, sentidos: int) -> int:
	return natural + sentidos


## Ordena por iniciativa, do maior para o menor. `get_initiative` lê a
## iniciativa de cada elemento.
static func sort_by_initiative(items: Array, get_initiative: Callable) -> Array:
	var ordered := items.duplicate()
	ordered.sort_custom(func(a, b): return get_initiative.call(a) > get_initiative.call(b))
	return ordered


## Decide se um ataque acerta.
## - attack_bonus: atributo + altura + Abençoar (o chamador soma).
## - defense_natural: d20 do defensor; só é lido quando `defending` é true e
##   o alvo ainda tem esquiva.
## Devolve {hit, dodge_used, reason}; reason é um de &"no_dodges",
## &"defense_fumble", &"perfect_block", &"opposed" ou &"dodge_class".
static func resolve_hit(natural: int, attack_bonus: int, dodges_remaining: int, dodge_class: int, defending: bool, defense_natural: int, resistencia: int) -> Dictionary:
	if dodges_remaining <= 0:
		return {"hit": true, "dodge_used": false, "reason": &"no_dodges"}

	var atk_roll := natural + attack_bonus
	if defending:
		if is_fumble(defense_natural):
			return {"hit": true, "dodge_used": true, "reason": &"defense_fumble"}
		if is_critical(defense_natural):
			return {"hit": false, "dodge_used": true, "reason": &"perfect_block"}
		return {"hit": atk_roll >= defense_natural + resistencia, "dodge_used": true, "reason": &"opposed"}
	return {"hit": atk_roll >= dodge_class, "dodge_used": true, "reason": &"dodge_class"}
