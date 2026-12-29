class_name CombatEffects
extends RefCounted
## Os 64 efeitos do SoH no combate (Story 1.8, FR10): 20 Guardas, 26
## Controles de Grupo, 18 Efeitos Especiais e os 7 tipos antigos do
## EffectData. Aplicação, resistência por CD e reversão na expiração.
##
## Todo o estado fica no CombatUnit (active_guards, active_negative_effect,
## temp_defenses, modificadores, veneno, regeneração, atordoamento): nenhum
## efeito altera campo de definição do CreatureData. Vida, vigor e energias
## atuais mudam como recurso (cura, roubo, Revigor, Energização).
##
## Uma instância por CombatController. Textos e ordem de rolagens iguais aos
## do protótipo (as mecânicas são interpretações provisórias do autor: não
## "corrigir" sem confirmar).

## Referência fraca: o controlador guarda esta instância, e uma referência
## forte de volta formaria um ciclo (nenhum dos dois seria liberado).
var _controller_ref: WeakRef
var _controller: CombatController:
	get:
		var controller: CombatController = _controller_ref.get_ref()
		assert(controller != null, "CombatEffects usado depois do seu CombatController ser liberado")
		return controller


func _init(controller: CombatController) -> void:
	_controller_ref = weakref(controller)


func _log(text: String) -> void:
	_controller._say(text)


func _refresh_grid_ui() -> void:
	_controller._changed()


## Aplica um efeito da lista compartilhada (Guarda/Efeito Negativo/Controle)
## com um valor final ja resolvido (chamador rola o dado se for o caso).
## Usado tanto pela habilidade especial da criatura quanto por itens.
## duration_turns e' opcional (-1 = BalanceConfig.effect_duration_turns; o
## padrao de parametro precisa ser constante em GDScript) — quem chama
## pode passar um valor vindo de EffectLevelScaling pra escalar por nivel
## (ver AbilityData.use_level_scaling / CombatController._handle_ability).
func apply_effect(user_name: String, source_label: String, effect_type: EffectData.EffectType, magnitude: int, target: CombatUnit, duration_turns: int = -1) -> void:
	if duration_turns == -1:
		duration_turns = BalanceConfig.current().effect_duration_turns
	match effect_type:
		EffectData.EffectType.CURA:
			target.creature.vida.modify(magnitude)
			_log(Loc.t("%s usa %s e cura %d de vida em %s.") % [user_name, source_label, magnitude, Loc.t(target.creature.creature_name)])
		EffectData.EffectType.BUFF_ATAQUE:
			target.apply_modifier(CombatAttributes.AttributeType.COMBATE, magnitude, duration_turns)
			_log(Loc.t("%s usa %s: +%d de Combate em %s por %d turnos.") % [user_name, source_label, magnitude, Loc.t(target.creature.creature_name), duration_turns])
		EffectData.EffectType.DEBUFF_ATAQUE:
			target.apply_modifier(CombatAttributes.AttributeType.COMBATE, -magnitude, duration_turns)
			_log(Loc.t("%s usa %s: -%d de Combate em %s por %d turnos.") % [user_name, source_label, magnitude, Loc.t(target.creature.creature_name), duration_turns])
		EffectData.EffectType.BUFF_DEFESA:
			target.apply_modifier(CombatAttributes.AttributeType.RESISTENCIA, magnitude, duration_turns)
			_log(Loc.t("%s usa %s: +%d de Resistencia em %s por %d turnos.") % [user_name, source_label, magnitude, Loc.t(target.creature.creature_name), duration_turns])
		EffectData.EffectType.DEBUFF_DEFESA:
			target.apply_modifier(CombatAttributes.AttributeType.RESISTENCIA, -magnitude, duration_turns)
			_log(Loc.t("%s usa %s: -%d de Resistencia em %s por %d turnos.") % [user_name, source_label, magnitude, Loc.t(target.creature.creature_name), duration_turns])
		EffectData.EffectType.ATORDOAR:
			target.stunned_turns += 1
			_log(Loc.t("%s usa %s e atordoa %s.") % [user_name, source_label, Loc.t(target.creature.creature_name)])
		EffectData.EffectType.ENVENENAR:
			target.poison_turns += duration_turns
			target.poison_damage = magnitude
			_log(Loc.t("%s usa %s e envenena %s.") % [user_name, source_label, Loc.t(target.creature.creature_name)])

	_refresh_grid_ui()

## --- EffectCatalog (Guardas/Controles de Grupo/Efeitos Especiais) ---
## Ponto de entrada unico pra quem aplica um efeito do catalogo novo (habilidade
## especial com has_catalog_reference, ou ataque com has_bonus_effect). As 3
## listas (64 efeitos) tem mecanica agora.
func apply_catalog_effect(caster: CombatUnit, target: CombatUnit, kind: EffectCatalog.Kind, magnitude: int, duration_turns: int) -> void:
	match EffectCatalog.group_of(kind):
		EffectCatalog.Group.GUARDA:
			_apply_guard(caster, target, kind, magnitude, duration_turns)
		EffectCatalog.Group.CONTROLE_DE_GRUPO:
			if _is_instant_group_control(kind):
				_apply_instant_group_control(caster, target, kind, magnitude)
			else:
				_apply_group_control(caster, target, kind, magnitude, duration_turns)
		EffectCatalog.Group.EFEITO_ESPECIAL:
			_apply_special_effect(caster, target, kind, magnitude, duration_turns)
		_:
			pass

## As 20 Guardas do EffectCatalog. A fonte so trazia nome/tipo/duracao, entao
## a MECANICA de cada uma (o que ela realmente faz) e' uma interpretacao
## pra ficar jogavel — ajustavel depois. Todas empilham livremente (regra
## do sistema: positivos sem limite).
func _apply_guard(caster: CombatUnit, target: CombatUnit, kind: EffectCatalog.Kind, magnitude: int, duration_turns: int) -> void:
	var name := EffectCatalog.name_of(kind)
	match kind:
		EffectCatalog.Kind.SOBREVIDA:
			target.add_guard(kind, duration_turns, magnitude)
			_log(Loc.t("%s usa %s: %s sobrevive com 1 de vida na proxima vez que levaria um golpe fatal (%d turnos).") % [Loc.t(caster.creature.creature_name), name, Loc.t(target.creature.creature_name), duration_turns])

		EffectCatalog.Kind.PURIFICACAO:
			var had_negative := target.active_negative_effect != null
			if had_negative:
				_undo_negative(target, target.active_negative_effect)
			target.active_negative_effect = null
			if had_negative:
				_log(Loc.t("%s usa %s e purifica o efeito negativo de %s.") % [Loc.t(caster.creature.creature_name), name, Loc.t(target.creature.creature_name)])
			else:
				_log(Loc.t("%s usa %s em %s (sem efeito negativo pra purificar agora).") % [Loc.t(caster.creature.creature_name), name, Loc.t(target.creature.creature_name)])

		EffectCatalog.Kind.ENERGIZACAO:
			var percent := clampf(magnitude / 100.0, 0.0, 1.0)
			CombatController.refund_all_energy(target.creature, percent)
			_log(Loc.t("%s usa %s e recupera energia de %s (%d%%).") % [Loc.t(caster.creature.creature_name), name, Loc.t(target.creature.creature_name), magnitude])

		EffectCatalog.Kind.SOBREMANA:
			## Reserva temporaria (interpretacao provisoria — ver CombatUnit.reserve_total).
			target.add_guard(kind, duration_turns, magnitude)
			_log(Loc.t("%s usa %s: %s ganha uma reserva de %d de mana por %d turnos.") % [Loc.t(caster.creature.creature_name), name, Loc.t(target.creature.creature_name), magnitude, duration_turns])

		EffectCatalog.Kind.REVIGOR:
			target.creature.vigor.modify(magnitude)
			_log(Loc.t("%s usa %s e recupera %d de vigor em %s.") % [Loc.t(caster.creature.creature_name), name, magnitude, Loc.t(target.creature.creature_name)])

		EffectCatalog.Kind.CAMUFLAGEM:
			## O +1 no maximo vem de CombatUnit.effective_max_dodges(); aqui so'
			## libera a esquiva extra ja nesta rodada.
			target.dodges_remaining += 1
			target.add_guard(kind, duration_turns, magnitude)
			_log(Loc.t("%s usa %s: %s ganha +1 esquiva por %d turnos.") % [Loc.t(caster.creature.creature_name), name, Loc.t(target.creature.creature_name), duration_turns])

		EffectCatalog.Kind.RESISTENCIA_MAGICA:
			_apply_temp_defense(target, kind, DefenseData.Kind.MAGICA, duration_turns)
			_log(Loc.t("%s usa %s: %s resiste a dano Magico por %d turnos.") % [Loc.t(caster.creature.creature_name), name, Loc.t(target.creature.creature_name), duration_turns])

		EffectCatalog.Kind.RESISTENCIA_FISICA:
			_apply_temp_defense(target, kind, DefenseData.Kind.FISICA, duration_turns)
			_log(Loc.t("%s usa %s: %s resiste a dano Fisico por %d turnos.") % [Loc.t(caster.creature.creature_name), name, Loc.t(target.creature.creature_name), duration_turns])

		EffectCatalog.Kind.RESISTENCIA_ARCANA:
			_apply_temp_defense(target, kind, DefenseData.Kind.ARCANA, duration_turns)
			_log(Loc.t("%s usa %s: %s resiste a dano Arcano por %d turnos.") % [Loc.t(caster.creature.creature_name), name, Loc.t(target.creature.creature_name), duration_turns])

		EffectCatalog.Kind.INVISIBILIDADE:
			target.add_guard(kind, duration_turns, magnitude)
			_log(Loc.t("%s usa %s: %s fica fora da mira de inimigos por %d turnos.") % [Loc.t(caster.creature.creature_name), name, Loc.t(target.creature.creature_name), duration_turns])

		EffectCatalog.Kind.RESSURREICAO:
			target.add_guard(kind, duration_turns, magnitude)
			_log(Loc.t("%s usa %s: se %s cair em combate nos proximos %d turnos, volta com metade da vida.") % [Loc.t(caster.creature.creature_name), name, Loc.t(target.creature.creature_name), duration_turns])

		EffectCatalog.Kind.REFORCO_FISICO, EffectCatalog.Kind.REFORCO_MAGICO, EffectCatalog.Kind.REFORCO_ARCANO:
			target.add_guard(kind, duration_turns, magnitude)
			var category_label := Loc.t("Fisico")
			if kind == EffectCatalog.Kind.REFORCO_MAGICO:
				category_label = Loc.t("Magico")
			elif kind == EffectCatalog.Kind.REFORCO_ARCANO:
				category_label = Loc.t("Arcano")
			_log(Loc.t("%s usa %s: dano %s de %s +%d%% por %d turnos.") % [Loc.t(caster.creature.creature_name), name, category_label, Loc.t(target.creature.creature_name), magnitude, duration_turns])

		EffectCatalog.Kind.REGENERACAO:
			target.regen_turns += duration_turns
			target.regen_amount = magnitude
			_log(Loc.t("%s usa %s: %s regenera %d de vida por turno, por %d turnos.") % [Loc.t(caster.creature.creature_name), name, Loc.t(target.creature.creature_name), magnitude, duration_turns])

		EffectCatalog.Kind.SOBREVIGOR:
			## Reserva temporaria (interpretacao provisoria — ver CombatUnit.reserve_total).
			target.add_guard(kind, duration_turns, magnitude)
			_log(Loc.t("%s usa %s: %s ganha uma reserva de %d de vigor por %d turnos.") % [Loc.t(caster.creature.creature_name), name, Loc.t(target.creature.creature_name), magnitude, duration_turns])

		EffectCatalog.Kind.PROTECAO:
			target.add_guard(kind, duration_turns, magnitude)
			_log(Loc.t("%s usa %s: %s fica protegido contra roubo de recursos por %d turnos.") % [Loc.t(caster.creature.creature_name), name, Loc.t(target.creature.creature_name), duration_turns])

		EffectCatalog.Kind.CURA:
			target.creature.vida.modify(magnitude)
			_log(Loc.t("%s usa %s e cura %d de vida em %s.") % [Loc.t(caster.creature.creature_name), name, magnitude, Loc.t(target.creature.creature_name)])

		EffectCatalog.Kind.ACELERACAO:
			## Somado em CombatUnit.effective_movement(), nunca no CreatureData.
			target.add_guard(kind, duration_turns, magnitude)
			_log(Loc.t("%s usa %s: +%d de movimento em %s por %d turnos.") % [Loc.t(caster.creature.creature_name), name, magnitude, Loc.t(target.creature.creature_name), duration_turns])

		EffectCatalog.Kind.ABENCOAR:
			target.add_guard(kind, duration_turns, magnitude)
			_log(Loc.t("%s usa %s: +%d de acerto em %s por %d turnos.") % [Loc.t(caster.creature.creature_name), name, magnitude, Loc.t(target.creature.creature_name), duration_turns])

		_:
			_log(Loc.t("%s tenta usar %s em %s, mas essa Guarda ainda nao tem mecanica implementada.") % [Loc.t(caster.creature.creature_name), name, Loc.t(target.creature.creature_name)])

	_refresh_grid_ui()

## Concede uma Defesa temporaria (Resistencia Fisica/Magica/Arcana) e registra
## a Guarda pra revert_expired_guard remove-la na expiracao.
func _apply_temp_defense(target: CombatUnit, kind: EffectCatalog.Kind, defense_kind: DefenseData.Kind, duration_turns: int) -> void:
	var defense := DefenseData.new()
	defense.kind = defense_kind
	target.temp_defenses.append(defense)
	target.add_guard(kind, duration_turns, 0)

func _remove_one_temp_defense(unit: CombatUnit, defense_kind: DefenseData.Kind) -> void:
	for i in unit.temp_defenses.size():
		if unit.temp_defenses[i].kind == defense_kind:
			unit.temp_defenses.remove_at(i)
			return

## Chamado do CombatController._finish_turn logo apos tick_guards_end_of_turn() pra cada Guarda
## que acabou de expirar. Quase todas sao so um flag/bonus consultado ao vivo
## (has_guard()/guard_magnitude_sum() e os efetivos de CombatUnit —
## Camuflagem/Aceleracao/Sobremana/Sobrevigor NAO tocam o CreatureData, entao
## nao ha nada a desfazer). So as Resistencias guardam uma defesa temporaria
## no CombatUnit que precisa sair junto.
func revert_expired_guard(unit: CombatUnit, guard: Dictionary) -> void:
	var kind: int = guard["kind"]
	match kind:
		EffectCatalog.Kind.RESISTENCIA_MAGICA:
			_remove_one_temp_defense(unit, DefenseData.Kind.MAGICA)
		EffectCatalog.Kind.RESISTENCIA_FISICA:
			_remove_one_temp_defense(unit, DefenseData.Kind.FISICA)
		EffectCatalog.Kind.RESISTENCIA_ARCANA:
			_remove_one_temp_defense(unit, DefenseData.Kind.ARCANA)
		_:
			pass
	_log(Loc.t("O efeito de %s em %s termina.") % [EffectCatalog.name_of(kind), Loc.t(unit.creature.creature_name)])

const Loc := preload("res://common/loc.gd")
## --- Controles de Grupo (26, negativos) ---
## Regra do sistema: no maximo 1 negativo ativo por alvo — aplicar um novo
## SUBSTITUI o anterior. 10 deles tem duracao "Ataque Direto"/instantanea na
## fonte (roubos, execucoes, justica/impureza, penetracao/perfuracao) e por
## isso resolvem na hora sem ocupar o slot de efeito persistente; os outros
## 16 usam active_negative_effect (com resistencia por CD+atributo ou
## bloqueio por Guarda especifica, como a fonte descreve em "Necessario X").
const INSTANT_GROUP_CONTROLS: Array = [
	EffectCatalog.Kind.ROUBO_DE_ENERGIA, EffectCatalog.Kind.ROUBO_DE_VIDA, EffectCatalog.Kind.ROUBO_DE_VIGOR,
	EffectCatalog.Kind.ROUBO_DE_RESISTENCIAS, EffectCatalog.Kind.EXECUCAO_VERDADEIRA, EffectCatalog.Kind.EXECUCAO_FALSA,
	EffectCatalog.Kind.JUSTICA, EffectCatalog.Kind.IMPUREZA, EffectCatalog.Kind.PENETRACAO, EffectCatalog.Kind.PERFURACAO,
]

func _is_instant_group_control(kind: EffectCatalog.Kind) -> bool:
	return INSTANT_GROUP_CONTROLS.has(kind)

## 1d20 + soma dos atributos indicados >= cd conta como RESISTIU (efeito nao
## aplica). Loga o resultado nos dois casos.
func _roll_resistance(target: CombatUnit, cd: int, attrs: Array, kind: EffectCatalog.Kind) -> bool:
	var roll := Dice.roll(20)
	var total := roll
	for attr in attrs:
		total += target.get_attribute(attr)
	var resisted := total >= cd
	if resisted:
		_log(Loc.t("%s resiste a %s! (%d contra CD %d)") % [Loc.t(target.creature.creature_name), EffectCatalog.name_of(kind), total, cd])
	return resisted

## "Necessario qualquer Guarda": QUALQUER Guarda ativa bloqueia e e' consumida.
func _consume_any_guard_to_resist(target: CombatUnit, kind: EffectCatalog.Kind) -> bool:
	if target.active_guards.is_empty():
		return false
	var blocking: Dictionary = target.active_guards[0]
	target.remove_guard_at(0)
	_log(Loc.t("%s usa %s pra resistir a %s!") % [Loc.t(target.creature.creature_name), EffectCatalog.name_of(blocking["kind"]), EffectCatalog.name_of(kind)])
	return true

## "Necessario X": so a Guarda X especifica bloqueia (e e' consumida).
func _consume_guard_to_resist(target: CombatUnit, required_guard: EffectCatalog.Kind, kind: EffectCatalog.Kind) -> bool:
	if not target.has_guard(required_guard):
		return false
	target.remove_one_guard(required_guard)
	_log(Loc.t("%s usa %s pra resistir a %s!") % [Loc.t(target.creature.creature_name), EffectCatalog.name_of(required_guard), EffectCatalog.name_of(kind)])
	return true

## Testa se o alvo resiste a um Controle de Grupo PERSISTENTE (os instantaneos
## fazem sua propria checagem em _apply_instant_group_control). Retorna true
## se resistiu (efeito nao aplica).
func _resist_group_control(target: CombatUnit, kind: EffectCatalog.Kind) -> bool:
	var lvl := target.creature.level
	match kind:
		EffectCatalog.Kind.MUDEZ, EffectCatalog.Kind.RADIOATIVO, EffectCatalog.Kind.PROVOCAR, EffectCatalog.Kind.ENVENENADO:
			return _consume_any_guard_to_resist(target, kind)
		EffectCatalog.Kind.EPIDEMIA:
			return _consume_guard_to_resist(target, EffectCatalog.Kind.PURIFICACAO, kind)
		EffectCatalog.Kind.TRAICAO:
			return _roll_resistance(target, 10 + lvl, [CombatAttributes.AttributeType.CARISMA], kind)
		EffectCatalog.Kind.PESADELO, EffectCatalog.Kind.SONHO:
			return _roll_resistance(target, 10 + lvl, [CombatAttributes.AttributeType.FORTUNA], kind)
		EffectCatalog.Kind.CEGUEIRA, EffectCatalog.Kind.SURDEZ:
			return _roll_resistance(target, 5 + lvl, [CombatAttributes.AttributeType.SENTIDOS], kind)
		EffectCatalog.Kind.AFOGADO:
			return _roll_resistance(target, 15 + lvl, [CombatAttributes.AttributeType.MAGIA, CombatAttributes.AttributeType.PERICIA], kind)
		EffectCatalog.Kind.QUEIMADURA:
			return _roll_resistance(target, 5 + lvl, [CombatAttributes.AttributeType.MAGIA, CombatAttributes.AttributeType.CONHECIMENTO], kind)
		EffectCatalog.Kind.CONGELADO:
			return _roll_resistance(target, 10 + lvl, [CombatAttributes.AttributeType.MAGIA, CombatAttributes.AttributeType.COMBATE], kind)
		EffectCatalog.Kind.SUFOCADO:
			return _roll_resistance(target, 10 + lvl, [CombatAttributes.AttributeType.MAGIA, CombatAttributes.AttributeType.SENTIDOS], kind)
		EffectCatalog.Kind.AMALDICOAR:
			return _roll_resistance(target, 15 + lvl, [CombatAttributes.AttributeType.COMBATE, CombatAttributes.AttributeType.MAGIA], kind)
		_:
			return false

## CD "Classe de Esquiva Inimiga" usa o dodge_class de quem CASTOU, nao um
## calculo por nivel — usado por Seducao/Execucao Falsa.
func _resist_group_control_vs_caster(caster: CombatUnit, target: CombatUnit, kind: EffectCatalog.Kind) -> bool:
	match kind:
		EffectCatalog.Kind.SEDUCAO:
			return _roll_resistance(target, caster.creature.dodge_class, [CombatAttributes.AttributeType.CARISMA], kind)
		EffectCatalog.Kind.EXECUCAO_FALSA:
			return _roll_resistance(target, caster.creature.dodge_class, [
				CombatAttributes.AttributeType.COMBATE, CombatAttributes.AttributeType.MAGIA,
				CombatAttributes.AttributeType.CONHECIMENTO, CombatAttributes.AttributeType.PERICIA,
				CombatAttributes.AttributeType.RESISTENCIA, CombatAttributes.AttributeType.CARISMA,
				CombatAttributes.AttributeType.FORTUNA, CombatAttributes.AttributeType.SENTIDOS,
			], kind)
		_:
			return false

## "Ate fim do combate" na fonte vira uma duracao bem longa (nao ha' um
## conceito de "combate infinito" no sistema de turnos, entao uso um teto alto).
const GROUP_CONTROL_INDEFINITE_TURNS := 999

func _resolve_group_control_duration(kind: EffectCatalog.Kind, scaled_duration: int) -> int:
	if EffectCatalog.DATA[kind]["duration"] == "Ate fim do combate":
		return GROUP_CONTROL_INDEFINITE_TURNS
	return scaled_duration

## Os 16 Controles de Grupo com duracao persistente (multi-turno). Reaproveita
## a infraestrutura que ja existe pra cada "sabor" de mecanica: atordoar
## (stunned_turns), veneno (poison_turns/poison_damage), debuff de atributo
## (apply_modifier) — active_negative_effect e' so o "marcador" que garante a
## regra de 1-por-vez e permite Purificacao limpar.
func _apply_group_control(caster: CombatUnit, target: CombatUnit, kind: EffectCatalog.Kind, magnitude: int, duration_turns: int) -> void:
	var resisted := false
	match kind:
		EffectCatalog.Kind.SEDUCAO:
			resisted = _resist_group_control_vs_caster(caster, target, kind)
		_:
			resisted = _resist_group_control(target, kind)
	if resisted:
		return

	duration_turns = _resolve_group_control_duration(kind, duration_turns)
	var name := EffectCatalog.name_of(kind)

	if target.active_negative_effect != null:
		_log(Loc.t("%s substitui o efeito anterior (%s) em %s.") % [name, EffectCatalog.name_of(target.active_negative_effect["kind"]), Loc.t(target.creature.creature_name)])
		_undo_negative(target, target.active_negative_effect)
	target.active_negative_effect = {"kind": kind, "turns_left": duration_turns, "magnitude": magnitude, "source": caster}

	match kind:
		EffectCatalog.Kind.TRAICAO, EffectCatalog.Kind.PESADELO, EffectCatalog.Kind.CONGELADO, EffectCatalog.Kind.SONHO:
			target.stunned_turns += duration_turns
			_log(Loc.t("%s usa %s em %s: perde os proximos %d turno(s).") % [Loc.t(caster.creature.creature_name), name, Loc.t(target.creature.creature_name), duration_turns])

		EffectCatalog.Kind.MUDEZ:
			_log(Loc.t("%s usa %s em %s: fica silenciado (so ataque basico/defender/fugir) por %d turnos.") % [Loc.t(caster.creature.creature_name), name, Loc.t(target.creature.creature_name), duration_turns])

		EffectCatalog.Kind.CEGUEIRA:
			_log(Loc.t("%s usa %s em %s: fica cego (todo ataque acerta) por %d turnos.") % [Loc.t(caster.creature.creature_name), name, Loc.t(target.creature.creature_name), duration_turns])

		EffectCatalog.Kind.AFOGADO, EffectCatalog.Kind.RADIOATIVO, EffectCatalog.Kind.QUEIMADURA, EffectCatalog.Kind.EPIDEMIA, EffectCatalog.Kind.SUFOCADO, EffectCatalog.Kind.ENVENENADO:
			target.poison_turns = duration_turns
			target.poison_damage = magnitude
			_log(Loc.t("%s usa %s em %s: %d de dano por turno, por %d turnos.") % [Loc.t(caster.creature.creature_name), name, Loc.t(target.creature.creature_name), magnitude, duration_turns])

		EffectCatalog.Kind.SURDEZ:
			target.apply_modifier(CombatAttributes.AttributeType.SENTIDOS, -magnitude, duration_turns)
			_log(Loc.t("%s usa %s em %s: -%d de Sentidos por %d turnos.") % [Loc.t(caster.creature.creature_name), name, Loc.t(target.creature.creature_name), magnitude, duration_turns])

		EffectCatalog.Kind.SEDUCAO:
			target.apply_modifier(CombatAttributes.AttributeType.COMBATE, -magnitude, duration_turns)
			_log(Loc.t("%s seduz %s: -%d de Combate por %d turnos.") % [Loc.t(caster.creature.creature_name), Loc.t(target.creature.creature_name), magnitude, duration_turns])

		EffectCatalog.Kind.AMALDICOAR:
			target.apply_modifier(CombatAttributes.AttributeType.COMBATE, -magnitude, duration_turns)
			target.apply_modifier(CombatAttributes.AttributeType.MAGIA, -magnitude, duration_turns)
			_log(Loc.t("%s amaldicoa %s: -%d de Combate e Magia por %d turnos.") % [Loc.t(caster.creature.creature_name), Loc.t(target.creature.creature_name), magnitude, duration_turns])

		EffectCatalog.Kind.PROVOCAR:
			_log(Loc.t("%s provoca %s: ele e' forcado a atacar %s por %d turnos.") % [Loc.t(caster.creature.creature_name), Loc.t(target.creature.creature_name), Loc.t(caster.creature.creature_name), duration_turns])

		_:
			pass

	_refresh_grid_ui()

## Os 10 Controles de Grupo "instantaneos" (duracao Ataque Direto/1 na fonte)
## — nao ocupam o slot de efeito negativo persistente, resolvem na hora.
func _apply_instant_group_control(caster: CombatUnit, target: CombatUnit, kind: EffectCatalog.Kind, magnitude: int) -> void:
	match kind:
		EffectCatalog.Kind.ROUBO_DE_ENERGIA:
			if _consume_guard_to_resist(target, EffectCatalog.Kind.PROTECAO, kind):
				return
			var stolen := 0
			for stat in [target.creature.energia.mana, target.creature.energia.ki, target.creature.energia.usos, target.creature.energia.runas, target.creature.energia.bruxarias, target.creature.energia.feiticarias]:
				var to_steal := magnitude
				## Reserva de Sobremana conta como mana disponivel: sai primeiro,
				## mesma regra do gasto (ver CombatController.spend_resource).
				if stat == target.creature.energia.mana:
					var from_reserve := to_steal - target.consume_reserve(EffectCatalog.Kind.SOBREMANA, to_steal)
					stolen += from_reserve
					to_steal -= from_reserve
				var amount := mini(stat.current_value, to_steal)
				stat.modify(-amount)
				stolen += amount
			_log(Loc.t("%s rouba %d de energia de %s!") % [Loc.t(caster.creature.creature_name), stolen, Loc.t(target.creature.creature_name)])

		EffectCatalog.Kind.ROUBO_DE_VIDA:
			if _consume_guard_to_resist(target, EffectCatalog.Kind.PROTECAO, kind):
				return
			var amount := mini(target.creature.vida.current_value, magnitude)
			target.creature.vida.modify(-amount)
			caster.creature.vida.modify(amount)
			_log(Loc.t("%s rouba %d de vida de %s!") % [Loc.t(caster.creature.creature_name), amount, Loc.t(target.creature.creature_name)])

		EffectCatalog.Kind.ROUBO_DE_VIGOR:
			if _consume_guard_to_resist(target, EffectCatalog.Kind.PROTECAO, kind):
				return
			## Reserva de Sobrevigor sai primeiro (mesma regra do gasto); o
			## ladrao recebe tudo no vigor base dele.
			var from_reserve := magnitude - target.consume_reserve(EffectCatalog.Kind.SOBREVIGOR, magnitude)
			var from_base := mini(target.creature.vigor.current_value, magnitude - from_reserve)
			target.creature.vigor.modify(-from_base)
			var amount := from_reserve + from_base
			caster.creature.vigor.modify(amount)
			_log(Loc.t("%s rouba %d de vigor de %s!") % [Loc.t(caster.creature.creature_name), amount, Loc.t(target.creature.creature_name)])

		EffectCatalog.Kind.ROUBO_DE_RESISTENCIAS:
			if _consume_guard_to_resist(target, EffectCatalog.Kind.PROTECAO, kind) or _consume_guard_to_resist(target, EffectCatalog.Kind.PURIFICACAO, kind):
				return
			if target.temp_defenses.is_empty():
				_log(Loc.t("%s tenta roubar uma resistencia de %s, mas ele nao tem nenhuma temporaria pra roubar.") % [Loc.t(caster.creature.creature_name), Loc.t(target.creature.creature_name)])
			else:
				var stolen_defense: DefenseData = target.temp_defenses.pop_back()
				caster.temp_defenses.append(stolen_defense)
				_log(Loc.t("%s rouba a %s de %s!") % [Loc.t(caster.creature.creature_name), DefenseData.kind_name(stolen_defense.kind), Loc.t(target.creature.creature_name)])

		EffectCatalog.Kind.EXECUCAO_VERDADEIRA:
			if _consume_guard_to_resist(target, EffectCatalog.Kind.PURIFICACAO, kind):
				return
			_log(Loc.t("%s executa %s!") % [Loc.t(caster.creature.creature_name), Loc.t(target.creature.creature_name)])
			_controller.deal_damage(target, target.creature.vida.current_value)

		EffectCatalog.Kind.EXECUCAO_FALSA:
			if _resist_group_control_vs_caster(caster, target, kind):
				return
			_log(Loc.t("%s finge um golpe fraco em %s, mas e' letal de verdade!") % [Loc.t(caster.creature.creature_name), Loc.t(target.creature.creature_name)])
			_controller.deal_damage(target, target.creature.vida.current_value)

		EffectCatalog.Kind.JUSTICA:
			if _consume_guard_to_resist(target, EffectCatalog.Kind.PURIFICACAO, kind):
				return
			_controller.deal_damage(target, magnitude)
			_log(Loc.t("%s invoca Justica contra %s (%d de dano extra)!") % [Loc.t(caster.creature.creature_name), Loc.t(target.creature.creature_name), magnitude])

		EffectCatalog.Kind.IMPUREZA:
			if _consume_guard_to_resist(target, EffectCatalog.Kind.PURIFICACAO, kind):
				return
			target.poison_turns = maxi(target.poison_turns, 1)
			target.poison_damage = magnitude
			_log(Loc.t("%s corrompe %s com Impureza!") % [Loc.t(caster.creature.creature_name), Loc.t(target.creature.creature_name)])

		EffectCatalog.Kind.PENETRACAO, EffectCatalog.Kind.PERFURACAO:
			if _consume_guard_to_resist(target, EffectCatalog.Kind.PURIFICACAO, kind):
				return
			_controller.deal_damage(target, magnitude)
			_log(Loc.t("%s causa %d de dano extra em %s com %s (ignora defesas)!") % [Loc.t(caster.creature.creature_name), magnitude, Loc.t(target.creature.creature_name), EffectCatalog.name_of(kind)])

		_:
			pass

	_refresh_grid_ui()

## --- Efeitos Especiais (18, negativos) ---
## Mesma arquitetura dos Controles de Grupo persistentes (active_negative_effect,
## 1 por vez, reaproveita stun/veneno/debuff de atributo) — so' 3 mecanicas
## novas: silencio (INUTILIZACAO, ver CombatController.SILENCE_NEGATIVE_KINDS), acerto
## automatico (ILUSORIO/FLUTUAR, ver AUTO_HIT_NEGATIVE_KINDS) e vulnerabilidade
## de dano (as 3 Fraquezas, ver CombatController.vulnerability_multiplier).
func _resist_special_effect(target: CombatUnit, kind: EffectCatalog.Kind) -> bool:
	var lvl := target.creature.level
	match kind:
		EffectCatalog.Kind.DESCARGA:
			return _consume_guard_to_resist(target, EffectCatalog.Kind.PURIFICACAO, kind) or _consume_guard_to_resist(target, EffectCatalog.Kind.PROTECAO, kind)
		EffectCatalog.Kind.SANGRAMENTO:
			return _consume_guard_to_resist(target, EffectCatalog.Kind.REGENERACAO, kind) or _consume_guard_to_resist(target, EffectCatalog.Kind.PURIFICACAO, kind)
		EffectCatalog.Kind.FRAQUEZA_ARCANA, EffectCatalog.Kind.FRAQUEZA_MAGICA, EffectCatalog.Kind.FRAQUEZA_FISICA:
			return _consume_any_guard_to_resist(target, kind)
		EffectCatalog.Kind.ABALADO:
			return _consume_any_guard_to_resist(target, kind) or _roll_resistance(target, 15 + lvl, [CombatAttributes.AttributeType.CARISMA], kind)
		EffectCatalog.Kind.INUTILIZACAO:
			return _roll_resistance(target, 5 + lvl, [CombatAttributes.AttributeType.RESISTENCIA, CombatAttributes.AttributeType.PERICIA], kind)
		EffectCatalog.Kind.LOUCURA:
			return _roll_resistance(target, 10 + lvl, [CombatAttributes.AttributeType.CONHECIMENTO], kind)
		EffectCatalog.Kind.PRISAO:
			return _roll_resistance(target, 5 + lvl, [CombatAttributes.AttributeType.RESISTENCIA, CombatAttributes.AttributeType.COMBATE, CombatAttributes.AttributeType.MAGIA, CombatAttributes.AttributeType.PERICIA], kind)
		EffectCatalog.Kind.LENTIDAO:
			return _roll_resistance(target, 5 + lvl, [CombatAttributes.AttributeType.SENTIDOS, CombatAttributes.AttributeType.RESISTENCIA], kind)
		EffectCatalog.Kind.ANEMICO:
			return _roll_resistance(target, 15 + lvl, [CombatAttributes.AttributeType.CONHECIMENTO], kind)
		EffectCatalog.Kind.EMBURRECIDO:
			return _roll_resistance(target, 15 + lvl, [CombatAttributes.AttributeType.RESISTENCIA], kind)
		EffectCatalog.Kind.AMEDRONTADO:
			return _roll_resistance(target, 10 + lvl, [CombatAttributes.AttributeType.CARISMA], kind)
		EffectCatalog.Kind.ILUSORIO:
			return _roll_resistance(target, 15 + lvl, [CombatAttributes.AttributeType.SENTIDOS, CombatAttributes.AttributeType.CARISMA], kind)
		EffectCatalog.Kind.NECROSE:
			return _roll_resistance(target, 15 + lvl, [CombatAttributes.AttributeType.RESISTENCIA, CombatAttributes.AttributeType.FORTUNA], kind)
		EffectCatalog.Kind.ATORDOAMENTO:
			return _roll_resistance(target, 5 + lvl, [CombatAttributes.AttributeType.RESISTENCIA, CombatAttributes.AttributeType.SENTIDOS], kind)
		EffectCatalog.Kind.DESLEIXO:
			return _roll_resistance(target, 5 + lvl, [CombatAttributes.AttributeType.SENTIDOS, CombatAttributes.AttributeType.COMBATE, CombatAttributes.AttributeType.MAGIA], kind)
		EffectCatalog.Kind.FLUTUAR:
			return _roll_resistance(target, 10 + lvl, [CombatAttributes.AttributeType.RESISTENCIA, CombatAttributes.AttributeType.MAGIA], kind)
		_:
			return false

func _apply_special_effect(caster: CombatUnit, target: CombatUnit, kind: EffectCatalog.Kind, magnitude: int, duration_turns: int) -> void:
	if _resist_special_effect(target, kind):
		return

	duration_turns = _resolve_group_control_duration(kind, duration_turns)
	var name := EffectCatalog.name_of(kind)

	if target.active_negative_effect != null:
		_log(Loc.t("%s substitui o efeito anterior (%s) em %s.") % [name, EffectCatalog.name_of(target.active_negative_effect["kind"]), Loc.t(target.creature.creature_name)])
		_undo_negative(target, target.active_negative_effect)
	target.active_negative_effect = {"kind": kind, "turns_left": duration_turns, "magnitude": magnitude, "source": caster}

	match kind:
		EffectCatalog.Kind.DESCARGA, EffectCatalog.Kind.PRISAO, EffectCatalog.Kind.ATORDOAMENTO:
			target.stunned_turns += duration_turns
			_log(Loc.t("%s usa %s em %s: perde os proximos %d turno(s).") % [Loc.t(caster.creature.creature_name), name, Loc.t(target.creature.creature_name), duration_turns])

		EffectCatalog.Kind.SANGRAMENTO, EffectCatalog.Kind.ANEMICO, EffectCatalog.Kind.NECROSE:
			target.poison_turns = duration_turns
			target.poison_damage = magnitude
			_log(Loc.t("%s usa %s em %s: %d de dano por turno, por %d turnos.") % [Loc.t(caster.creature.creature_name), name, Loc.t(target.creature.creature_name), magnitude, duration_turns])

		EffectCatalog.Kind.LOUCURA, EffectCatalog.Kind.AMEDRONTADO, EffectCatalog.Kind.DESLEIXO:
			target.apply_modifier(CombatAttributes.AttributeType.COMBATE, -magnitude, duration_turns)
			_log(Loc.t("%s usa %s em %s: -%d de Combate por %d turnos.") % [Loc.t(caster.creature.creature_name), name, Loc.t(target.creature.creature_name), magnitude, duration_turns])

		EffectCatalog.Kind.EMBURRECIDO:
			target.apply_modifier(CombatAttributes.AttributeType.PERICIA, -magnitude, duration_turns)
			_log(Loc.t("%s usa %s em %s: -%d de Pericia por %d turnos.") % [Loc.t(caster.creature.creature_name), name, Loc.t(target.creature.creature_name), magnitude, duration_turns])

		EffectCatalog.Kind.ABALADO:
			target.apply_modifier(CombatAttributes.AttributeType.RESISTENCIA, -magnitude, duration_turns)
			_log(Loc.t("%s usa %s em %s: -%d de Resistencia por %d turnos.") % [Loc.t(caster.creature.creature_name), name, Loc.t(target.creature.creature_name), magnitude, duration_turns])

		EffectCatalog.Kind.LENTIDAO:
			## Subtraido em CombatUnit.effective_movement() enquanto este for o
			## active_negative_effect — Purificacao/substituicao/fim da luta
			## devolvem o movimento sozinhos, o CreatureData nunca muda.
			_log(Loc.t("%s usa %s em %s: -%d de movimento por %d turnos.") % [Loc.t(caster.creature.creature_name), name, Loc.t(target.creature.creature_name), magnitude, duration_turns])

		EffectCatalog.Kind.INUTILIZACAO:
			_log(Loc.t("%s usa %s em %s: fica incapaz de usar tecnicas com custo por %d turnos.") % [Loc.t(caster.creature.creature_name), name, Loc.t(target.creature.creature_name), duration_turns])

		EffectCatalog.Kind.ILUSORIO, EffectCatalog.Kind.FLUTUAR:
			_log(Loc.t("%s usa %s em %s: qualquer ataque acerta em cheio por %d turnos.") % [Loc.t(caster.creature.creature_name), name, Loc.t(target.creature.creature_name), duration_turns])

		EffectCatalog.Kind.FRAQUEZA_ARCANA, EffectCatalog.Kind.FRAQUEZA_MAGICA, EffectCatalog.Kind.FRAQUEZA_FISICA:
			_log(Loc.t("%s usa %s em %s: +50%% de dano recebido daquela categoria por %d turnos.") % [Loc.t(caster.creature.creature_name), name, Loc.t(target.creature.creature_name), duration_turns])

		_:
			pass

	_refresh_grid_ui()

## Desfaz o mecanismo por baixo de um Controle de Grupo/Efeito Especial
## persistente que acabou de expirar (chamado do CombatController._finish_turn). Os "de veneno"
## encerram poison_turns na forca (caso o marcador expire antes/depois do
## proprio contador por qualquer motivo de sincronia). Lentidao nao precisa de
## nada aqui: e' derivada de active_negative_effect em
## CombatUnit.effective_movement(), entao some sozinha quando o marcador sai.
func revert_expired_negative_effect(unit: CombatUnit, negative: Dictionary) -> void:
	var kind: int = negative["kind"]
	match kind:
		EffectCatalog.Kind.AFOGADO, EffectCatalog.Kind.RADIOATIVO, EffectCatalog.Kind.QUEIMADURA, EffectCatalog.Kind.EPIDEMIA, EffectCatalog.Kind.SUFOCADO, EffectCatalog.Kind.ENVENENADO, EffectCatalog.Kind.IMPUREZA, EffectCatalog.Kind.SANGRAMENTO, EffectCatalog.Kind.ANEMICO, EffectCatalog.Kind.NECROSE:
			unit.poison_turns = 0
		_:
			pass
	_log(Loc.t("O efeito de %s em %s termina.") % [EffectCatalog.name_of(kind), Loc.t(unit.creature.creature_name)])


const _STUN_NEGATIVES := [
	EffectCatalog.Kind.TRAICAO, EffectCatalog.Kind.PESADELO, EffectCatalog.Kind.CONGELADO, EffectCatalog.Kind.SONHO,
	EffectCatalog.Kind.DESCARGA, EffectCatalog.Kind.PRISAO, EffectCatalog.Kind.ATORDOAMENTO,
]
const _POISON_NEGATIVES := [
	EffectCatalog.Kind.AFOGADO, EffectCatalog.Kind.RADIOATIVO, EffectCatalog.Kind.QUEIMADURA, EffectCatalog.Kind.EPIDEMIA,
	EffectCatalog.Kind.SUFOCADO, EffectCatalog.Kind.ENVENENADO, EffectCatalog.Kind.IMPUREZA,
	EffectCatalog.Kind.SANGRAMENTO, EffectCatalog.Kind.ANEMICO, EffectCatalog.Kind.NECROSE,
]
## Atributos que cada negativo de debuff baixa (mesmos de _apply_group_control
## e _apply_special_effect).
const _MODIFIER_NEGATIVES := {
	EffectCatalog.Kind.SURDEZ: [CombatAttributes.AttributeType.SENTIDOS],
	EffectCatalog.Kind.SEDUCAO: [CombatAttributes.AttributeType.COMBATE],
	EffectCatalog.Kind.AMALDICOAR: [CombatAttributes.AttributeType.COMBATE, CombatAttributes.AttributeType.MAGIA],
	EffectCatalog.Kind.LOUCURA: [CombatAttributes.AttributeType.COMBATE],
	EffectCatalog.Kind.AMEDRONTADO: [CombatAttributes.AttributeType.COMBATE],
	EffectCatalog.Kind.DESLEIXO: [CombatAttributes.AttributeType.COMBATE],
	EffectCatalog.Kind.EMBURRECIDO: [CombatAttributes.AttributeType.PERICIA],
	EffectCatalog.Kind.ABALADO: [CombatAttributes.AttributeType.RESISTENCIA],
}

## Desfaz o mecanismo de um negativo que sai antes da hora (substituído por
## outro ou purificado; AC3 da Story 1.8): o atordoamento que ele ainda daria,
## o veneno e o debuff de atributo dele. Sem log (quem chama já registra).
## Lentidão, Mudez, Cegueira etc. são lidas do marcador e somem com ele.
func _undo_negative(unit: CombatUnit, negative: Dictionary) -> void:
	var kind: int = negative["kind"]
	if kind in _STUN_NEGATIVES:
		unit.stunned_turns = maxi(0, unit.stunned_turns - maxi(0, negative["turns_left"]))
	elif kind in _POISON_NEGATIVES:
		unit.poison_turns = 0
		unit.poison_damage = 0
	elif _MODIFIER_NEGATIVES.has(kind):
		for attr in _MODIFIER_NEGATIVES[kind]:
			unit.remove_modifier(attr, -negative["magnitude"])
