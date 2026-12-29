extends PanelContainer
## Painel de criatura (Story 9.5, UX-DR6): retrato, nome, nível, sexo por ícone,
## esquivas, Vida, Vigor e as energias que a criatura tem, e os efeitos ativos
## com a duração. Só lê a unidade: nada aqui muda regra.

const Loc := preload("res://common/loc.gd")
const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const HudBar := preload("res://scenes/combat/hud/hud_bar.gd")
const HudLayout := preload("res://scenes/combat/hud/hud_layout.gd")
const ArtLibrary := preload("res://common/art_library.gd")
const CreatureSheet := preload("res://scenes/bag_ui/creature_sheet.gd")

const AccessState := preload("res://common/access_state.gd")
const PORTRAIT_SCALE := 2
## Quantos efeitos cabem no painel; o resto vira "+N" (a lista inteira sai na
## inspeção da célula e na dica do painel).
const MAX_EFFECTS := 2
const NAME_WIDTH := 128.0
## Largura das linhas que ocupam o painel todo.
const TEXT_WIDTH := 172.0
## Painel de criatura caída.
const FALLEN_TINT := Color(0.55, 0.55, 0.55)

## Energias da EnergyPool, na ordem da ficha.
const ENERGIES := {
	"mana": AttackData.CostType.MANA, "ki": AttackData.CostType.KI, "usos": AttackData.CostType.USOS,
	"runas": AttackData.CostType.RUNAS, "bruxarias": AttackData.CostType.BRUXARIAS,
	"feiticarias": AttackData.CostType.FEITICARIAS,
}

## Linha extra no pé do painel (reservas do adversário no PvP).
var footer: Label
var _column: VBoxContainer
var _portrait: TextureRect
var _frame: Panel
var _name: Label
var _level: Label
var _sex_icon: Control
var _dodges: Label
## A linha do nível, de onde as esquivas descem quando não cabem.
var _level_line: HBoxContainer
var _health: HudBar
var _vigor: HudBar
var _energy_box: VBoxContainer
## Nome do recurso -> HudBar.
var _energies: Dictionary = {}
var _effects: Label
var _creature: CreatureData
var _sex := CreatureData.Sex.NONE


func _init() -> void:
	custom_minimum_size = Vector2(HudLayout.SIDE_WIDTH, 0)
	theme_type_variation = UiTheme.PANEL_HUD
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", T.SPACE_1 / 2)
	add_child(_column)

	var header := HBoxContainer.new()
	_column.add_child(header)
	var frame := Panel.new()
	frame.custom_minimum_size = Vector2.ONE * (ArtLibrary.FRAME * PORTRAIT_SCALE)
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	header.add_child(frame)
	_frame = frame
	_portrait = TextureRect.new()
	_portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	frame.add_child(_portrait)

	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 0)
	header.add_child(titles)
	_name = _label(&"")
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name.custom_minimum_size = Vector2(NAME_WIDTH, 0)
	titles.add_child(_name)
	var line := HBoxContainer.new()
	titles.add_child(line)
	_level_line = line
	_level = _label(UiTheme.LABEL_HINT)
	line.add_child(_level)
	_sex_icon = Control.new()
	_sex_icon.custom_minimum_size = Vector2(9, 11)
	_sex_icon.draw.connect(_draw_sex)
	line.add_child(_sex_icon)
	_dodges = _label(UiTheme.LABEL_HINT)
	_dodges.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dodges.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(_dodges)

	_health = HudBar.new(UiTheme.BAR_HEALTH)
	_column.add_child(_health)
	_vigor = HudBar.new(UiTheme.BAR_VIGOR)
	_column.add_child(_vigor)
	_energy_box = VBoxContainer.new()
	_energy_box.add_theme_constant_override("separation", T.SPACE_1 / 2)
	_column.add_child(_energy_box)

	_effects = _label(UiTheme.LABEL_HINT)
	_effects.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_effects.custom_minimum_size = Vector2(TEXT_WIDTH, 0)
	_column.add_child(_effects)

	footer = _label(UiTheme.LABEL_HINT)
	footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer.custom_minimum_size = Vector2(TEXT_WIDTH, 0)
	footer.visible = false
	_column.add_child(footer)


func _label(variation: StringName) -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	return label


## Só o painel em si pega o mouse (para a dica); o conteúdo deixa passar.
func _ready() -> void:
	for node in find_children("*", "Control", true, false):
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_unit(unit: CombatUnit) -> void:
	visible = unit != null
	if unit == null:
		_creature = null
		return
	var creature := unit.creature
	## Em rede, com o pé do painel e o texto maior, o retrato cede a altura.
	var crowded := footer.visible and AccessState.text_size != AccessState.TextSize.NORMAL
	_frame.visible = not crowded
	_column.add_theme_constant_override("separation", 0 if crowded else T.SPACE_1 / 2)
	_name.custom_minimum_size.x = NAME_WIDTH if _frame.visible else TEXT_WIDTH
	## Outra criatura no mesmo painel: as barras trocam sem animar.
	var snap := creature != _creature
	_creature = creature
	if snap:
		_portrait.texture = ArtLibrary.creature_icon(creature, PORTRAIT_SCALE)
		_name.text = Loc.t(creature.creature_name)
	_level.text = tr("COMBAT.HUD.LEVEL").format({"n": creature.level})
	_sex = creature.sex
	_sex_icon.visible = _sex != CreatureData.Sex.NONE
	_sex_icon.queue_redraw()
	_dodges.text = tr("COMBAT.HUD.DODGES").format({"n": unit.dodges_remaining, "max": unit.effective_max_dodges()})
	_place_dodges()
	_health.set_value(tr("RESOURCE.VIDA"), creature.vida.current_value, creature.vida.max_value, snap)
	_vigor.set_value(tr("RESOURCE.VIGOR"), creature.vigor.current_value, creature.vigor.max_value, snap)
	_show_energies(creature, snap)
	var effects := effect_texts(unit)
	## Com o texto maior cabe um efeito à vista; os outros saem na dica.
	var limit := MAX_EFFECTS if AccessState.text_size == AccessState.TextSize.NORMAL else 1
	var shown := effects.slice(0, limit)
	if effects.size() > limit:
		shown.append(tr("COMBAT.HUD.FX_MORE").format({"n": effects.size() - limit}))
	## Aí cabe só a contagem; a lista está na dica e na inspeção da célula.
	if crowded and not effects.is_empty():
		shown = [tr("COMBAT.HUD.FX_MORE").format({"n": effects.size()})]
	_effects.text = ", ".join(shown)
	_effects.visible = not shown.is_empty()
	tooltip_text = "\n".join(effects)
	modulate = Color(FALLEN_TINT, modulate.a) if not unit.is_alive() else Color(Color.WHITE, modulate.a)


func _show_energies(creature: CreatureData, snap: bool) -> void:
	var wanted: Array[String] = []
	for key: String in ENERGIES:
		if (creature.energia.get(key) as Stat).max_value > 0:
			wanted.append(key)
	for key: String in _energies.keys():
		if not wanted.has(key):
			_energy_box.remove_child(_energies[key])
			_energies[key].queue_free()
			_energies.erase(key)
	for key: String in wanted:
		var fresh := not _energies.has(key)
		if fresh:
			var bar := HudBar.new(UiTheme.BAR_ENERGY)
			_energy_box.add_child(bar)
			_energies[key] = bar
		var stat := creature.energia.get(key) as Stat
		_energies[key].set_value(CreatureSheet.cost_name(ENERGIES[key]), stat.current_value, stat.max_value, snap or fresh)


## Efeitos ativos com a duração em turnos, também usados na inspeção da célula.
static func effect_texts(unit: CombatUnit) -> Array[String]:
	var out: Array[String] = []
	var negative: Variant = unit.active_negative_effect
	if negative != null:
		out.append(_timed(EffectCatalog.name_of(negative["kind"]), negative["turns_left"]))
	if unit.stunned_turns > 0 and negative == null:
		out.append(_timed(_t("COMBAT.HUD.FX_STUNNED"), unit.stunned_turns))
	if unit.poison_turns > 0 and negative == null:
		out.append(_timed(_t("COMBAT.HUD.FX_POISON"), unit.poison_turns))
	if unit.is_defending:
		out.append(_t("COMBAT.HUD.FX_DEFENDING"))
	for guard in unit.active_guards:
		out.append(_timed(EffectCatalog.name_of(guard["kind"]), guard["turns_left"]))
	if unit.regen_turns > 0:
		out.append(_timed(_t("COMBAT.HUD.FX_REGEN"), unit.regen_turns))
	for entry: Array in unit.modifier_list():
		out.append(_timed("%s %+d" % [CreatureSheet.attribute_name(entry[0]), entry[1]], entry[2]))
	return out


static func _timed(effect: String, turns: int) -> String:
	return _t("COMBAT.HUD.FX_TIMED").format({"name": effect, "n": turns})


static func _t(key: String) -> String:
	return String(TranslationServer.translate(key))


## ♂ ou ♀ desenhado: o sexo sai pela forma, sem palavra nenhuma.
func _draw_sex() -> void:
	var color := T.TEXT_LIGHT
	if _sex == CreatureData.Sex.MALE:
		_sex_icon.draw_arc(Vector2(3.5, 7), 3.0, 0, TAU, 16, color, 1.0)
		_sex_icon.draw_line(Vector2(5.5, 5), Vector2(8.5, 2), color, 1.0)
		_sex_icon.draw_rect(Rect2(5, 1, 4, 1), color)
		_sex_icon.draw_rect(Rect2(8, 1, 1, 4), color)
	elif _sex == CreatureData.Sex.FEMALE:
		_sex_icon.draw_arc(Vector2(4.5, 3.5), 3.0, 0, TAU, 16, color, 1.0)
		_sex_icon.draw_rect(Rect2(4, 6, 1, 5), color)
		_sex_icon.draw_rect(Rect2(2, 8, 5, 1), color)


# --- API de teste ---

func name_text() -> String:
	return _name.text


func sex_shown() -> CreatureData.Sex:
	return _sex if _sex_icon.visible else CreatureData.Sex.NONE


func health_bar() -> HudBar:
	return _health


func energy_bars() -> Array:
	return _energies.values()


func effects_text() -> String:
	return _effects.text


## Num idioma mais longo as esquivas vão para a linha de baixo, senão o painel
## passa da zona dele. Não é um contêiner de fluxo: sem largura definida ele se
## mede empilhado e o painel fica alto demais.
func _place_dodges() -> void:
	var room := TEXT_WIDTH - (_frame.custom_minimum_size.x + T.SPACE_1 if _frame.visible else 0.0)
	var need := _level.get_minimum_size().x + _dodges.get_minimum_size().x + T.SPACE_2
	if _sex_icon.visible:
		need += _sex_icon.custom_minimum_size.x + T.SPACE_1
	var target: Control = _level_line.get_parent() if need > room else _level_line
	if _dodges.get_parent() != target:
		_dodges.reparent(target, false)
