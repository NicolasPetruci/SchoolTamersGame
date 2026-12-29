class_name RollText
extends RefCounted
## Texto das rolagens (Story 1.6): transforma o registro de
## CombatEvents.roll_made na conta mostrada no popup do dado e no log de
## rolagens, sempre por chave de tradução (data/localization/ui.csv).
##
## Formato do épico: "d20 (14) + Combate 3 = 17 vs CE 15: acerto!".

const Loc := preload("res://common/loc.gd")
## Quantas rolagens o log guarda.
const HISTORY_LIMIT := 20


static func format(roll: Dictionary) -> String:
	## O aluno (Story 2.4) não é CombatUnit: o nome vem em actor_name.
	var actor: String = roll.get("actor_name", "") if roll.get("actor") == null else _name_of(roll.get("actor"))
	var natural: int = roll.get("natural", 0)
	var outcome: StringName = roll.get("outcome", &"")
	var expr := expression(natural, roll.get("terms", []))
	var total: int = roll.get("total", natural)
	match roll.get("kind", &""):
		&"initiative":
			var key := "ROLL.INITIATIVE"
			if CombatRules.is_critical(natural):
				key = "ROLL.INITIATIVE_20"
			elif CombatRules.is_fumble(natural):
				key = "ROLL.INITIATIVE_1"
			return _t(key).format({"actor": actor, "expr": expr, "total": total})
		&"trial_points":
			## Story 7.2: a maestria da Provação, rolada no mapa.
			return _t("ROLL.TRIAL_POINTS").format({"actor": actor, "natural": natural})
		&"scroll_drop":
			## Story 7.4: o Pergaminho da alfa, rolado no mapa.
			var scroll_key := "ROLL.SCROLL_DROP" if outcome == &"scroll" else "ROLL.SCROLL_NONE"
			return _t(scroll_key).format({"actor": actor, "natural": natural, "chance": roll.get("against", {}).get("value", 0)})
		&"egg_drop":
			## Story 5.3: a conta não diz o sexo de ninguém.
			var egg_key := "ROLL.EGG_DROP" if outcome == &"egg" else "ROLL.EGG_NONE"
			return _t(egg_key).format({"actor": actor, "natural": natural, "chance": roll.get("against", {}).get("value", 0)})
		&"charm":
			## Story 5.4: o teste de Carisma do Apaziguar.
			return _t("ROLL.CHARM").format({"actor": actor, "expr": expr, "total": total, "dc": roll.get("against", {}).get("value", 0), "result": _result_text(outcome)})
		&"flee":
			match outcome:
				&"fumble":
					return _t("ROLL.FUMBLE").format({"actor": actor})
				&"critical":
					return _t("ROLL.FLEE_CRITICAL").format({"actor": actor})
			var threshold: int = roll.get("against", {}).get("value", 0)
			var flee_result := _t("ROLL.RESULT_FLED") if outcome == &"fled" else _t("ROLL.RESULT_FLEE_FAILED")
			return _t("ROLL.FLEE").format({"actor": actor, "natural": natural, "threshold": threshold, "result": flee_result})
		&"opposed":
			var defense: Dictionary = roll.get("against", {})
			return _t("ROLL.OPPOSED").format({
				"actor": actor, "expr": expr, "total": total,
				## Story 2.5: a Defesa Rápida é do aluno (sem CombatUnit).
				"defender": defense.get("actor_name", "") if defense.get("actor") == null else _name_of(defense.get("actor")),
				"def_expr": expression(defense.get("natural", 0), defense.get("terms", [])),
				"def_total": defense.get("total", 0),
				"result": _result_text(outcome),
			})
	# kind == hit
	var target := _name_of(roll.get("target"))
	match outcome:
		&"critical":
			return _t("ROLL.CRITICAL").format({"actor": actor})
		&"fumble":
			return _t("ROLL.FUMBLE").format({"actor": actor})
		&"no_dodges":
			return _t("ROLL.NO_DODGES").format({"actor": actor, "expr": expr, "total": total, "target": target})
		&"auto_hit":
			return _t("ROLL.AUTO_HIT").format({"actor": actor, "expr": expr, "total": total, "target": target})
	var ce: int = roll.get("against", {}).get("value", 0)
	return _t("ROLL.HIT").format({"actor": actor, "expr": expr, "total": total, "ce": ce, "result": _result_text(outcome)})


## "d20 (14) + Combate 3 − Altura 5": valor negativo vira "−" com o número sem sinal.
static func expression(natural: int, terms: Array) -> String:
	var parts := PackedStringArray(["d20 (%d)" % natural])
	for term in terms:
		var value: int = term.value
		parts.append("%s %s %d" % ["−" if value < 0 else "+", term_label(term.label), absi(value)])
	return " ".join(parts)


static func term_label(label: StringName) -> String:
	match label:
		&"HEIGHT":
			return _t("ROLL.TERM_HEIGHT")
		&"BLESSING":
			return _t("ROLL.TERM_BLESSING")
		&"HINDER":
			return _t("ROLL.TERM_HINDER")
		&"SYNERGY":
			return _t("ROLL.TERM_SYNERGY")
	return _t("ATTR." + String(label))


## Põe o texto no começo do histórico e corta no limite (mais nova primeiro).
static func push_history(history: Array, text: String, limit: int = HISTORY_LIMIT) -> void:
	history.push_front(text)
	while history.size() > limit:
		history.pop_back()


static func _result_text(outcome: StringName) -> String:
	match outcome:
		&"hit":
			return _t("ROLL.RESULT_HIT")
		&"defense_fumble":
			return _t("ROLL.RESULT_DEFENSE_FUMBLE")
		&"perfect_block":
			return _t("ROLL.RESULT_PERFECT_BLOCK")
		&"nullified":
			return _t("ROLL.RESULT_NULLIFIED")
		&"charmed":
			return _t("ROLL.RESULT_CHARMED")
		&"not_charmed":
			return _t("ROLL.RESULT_NOT_CHARMED")
		&"charm_critical":
			return _t("ROLL.RESULT_CHARM_20")
		&"charm_fumble":
			return _t("ROLL.RESULT_CHARM_1")
	return _t("ROLL.RESULT_MISS")


static func _name_of(unit) -> String:
	if unit == null:
		return ""
	return Loc.t(unit.creature.creature_name)


static func _t(key: String) -> String:
	return String(TranslationServer.translate(key))
