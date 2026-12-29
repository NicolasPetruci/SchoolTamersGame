extends Node
## Story 10.9: o jogador automático. Joga pelas cenas de verdade (cliques nos
## lugares, botões das telas, cenas, lutas), salva pela tela e recarrega do disco
## todo dia, e confere as regras que nunca podem quebrar. Os atalhos (o que um
## jogador não faz) ficam TODOS na seção "Atalhos", no fim.

const CombatScript := preload("res://scenes/combat/combat.gd")
const CutsceneScript := preload("res://scenes/cutscene/cutscene_player.gd")
const DialogueBoxScript := preload("res://scenes/dialogue/dialogue_box.gd")
const EndingCardScript := preload("res://scenes/common/ending_card.gd")
const LetterScript := preload("res://scenes/mail/letter_ui.gd")
const DocumentScript := preload("res://scenes/lore/document_ui.gd")
const CreatureChoiceScript := preload("res://scenes/school/creature_choice_ui.gd")
const LevelUpScript := preload("res://scenes/student/student_level_up_ui.gd")
const NpcActorScript := preload("res://scenes/common/npc_actor.gd")
const MissionObjectScript := preload("res://scenes/common/mission_object.gd")
const RegionNpcScript := preload("res://scenes/region/region_npc.gd")
const NestScript := preload("res://scenes/region/region_nest.gd")
const PlaceScript := preload("res://scenes/school/school_place.gd")
const ExplorationScript := preload("res://systems/exploration/exploration.gd")
const WarningServiceScript := preload("res://systems/calendar/warning_service.gd")

const MapData := preload("res://resources/region/region_map_data.gd")
const HUB := "res://scenes/school/school_hub.tscn"
const REGION := "res://scenes/region/region.tscn"
const MENU := "res://scenes/main_menu/main_menu.tscn"
const CREATION := "res://scenes/character_creation/character_creation.tscn"
const SLOT := 1
## A foto do último save, para conferir depois de uma interrupção.
const SNAPSHOT := "user://month_last_save.json"
## Dias de jogo livre depois do fecho (inclui a virada do mês).
const FREE_DAYS := 4
const MAX_DAY := 75
## Trava por dia: quadros de jogo (a 10 por segundo) antes de desistir.
const DAY_FRAMES := 20000
## Voltas seguidas sem o mapa ficar livre antes de chamar de travamento.
const SETTLE_FRAMES := 3000
const FIGHT_TURNS := 40

## Cada perfil: o que o jogador faz. `fights`: "vence", "perde" ou "honesta".
const PROFILES := {
	"cuidadoso": {"attend": true, "travel_every": 3, "egg": "guarda", "wild": "honesta", "story_fights": "vence", "social": true, "watch": true, "steps": 14},
	"descuidado": {"attend": false, "travel_every": 4, "egg": "aceita", "wild": "perde", "story_fights": "perde_uma", "social": false, "watch": false, "steps": 14},
	"explorador": {"attend": false, "travel_every": 1, "egg": "guarda", "wild": "misto", "story_fights": "vence", "social": true, "watch": false, "steps": 50},
	"sem_ovo": {"attend": true, "travel_every": 2, "egg": "recusa", "wild": "honesta", "story_fights": "vence", "social": false, "watch": false, "steps": 20},
	"ovo_chocado": {"attend": true, "travel_every": 1, "egg": "choca", "wild": "vence", "story_fights": "vence", "social": false, "watch": false, "steps": 20},
}

var profile_name := "cuidadoso"
var profile: Dictionary
var seed_value := 1
## "month" (o mês) ou "resume" (continuar um save já no disco).
var mode := "month"
var resume_days := 4
var kill_at := ""
## Save antigo do projeto posto no slot antes de continuar (res://...).
var fixture := ""
var rng := RandomNumberGenerator.new()

var _frame := 0
var _day_frame := 0
var _stage := "início"
var _trail: Array[String] = []
var _fails: Array[String] = []
var _warns: Array[String] = []
var _intent: Array = []
var _beat_days := {}
var _events := {}
var _counts := {"saves": 0, "reloads": 0, "fights": 0, "wins": 0, "losses": 0, "flees": 0, "trips": 0, "forced": 0}
var _prev := {}
var _done := false
var _combat_seen: Node = null
var _combat_turns := 0
var _combat_goal := ""
var _turn_key := ""
var _ai_commands := 0
var _lost_story := 0
var _concluded_day := 0
var _talked_day := {}
var _result_missing := {}


func progress() -> String:
	return "%s quadro %d" % [_stage, _frame / 200]


func trail() -> String:
	return " > ".join(_trail.slice(-12))


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		var parts := arg.split("=")
		if parts.size() != 2:
			continue
		match parts[0]:
			"profile":
				profile_name = parts[1]
			"seed":
				seed_value = int(parts[1])
			"mode":
				mode = parts[1]
			"days":
				resume_days = int(parts[1])
			"kill":
				kill_at = parts[1]
			"fixture":
				fixture = parts[1]
	if not PROFILES.has(profile_name):
		print("BOT FAIL perfil desconhecido %s" % profile_name)
		get_tree().quit(2)
		return
	profile = PROFILES[profile_name]
	## O roteiro apaga e sobrescreve saves: nunca nos do usuário.
	if not OS.get_user_data_dir().replace("\\", "/").contains("/month_"):
		print("BOT FAIL recusado: rode com APPDATA próprio (pasta month_*), user:// = %s" % OS.get_user_data_dir())
		get_tree().quit(2)
		return
	rng.seed = seed_value * 7919 + profile_name.hash()
	Dice.world.seed = seed_value * 1009 + 5
	_run.call_deferred()


func _process(_delta: float) -> void:
	_frame += 1
	if _done:
		return
	if _frame - _day_frame > DAY_FRAMES:
		_fail("trava de tempo do dia em '%s'" % _stage)
		_finish()


func _run() -> void:
	if mode == "resume":
		await _resume_run()
	else:
		await _month_run()
	_finish()


func _month_run() -> void:
	await _new_game()
	var day := -1
	while not _done:
		await _settle()
		var calendar := GameState.player.calendar
		if calendar.day != day:
			day = calendar.day
			_day_frame = _frame
			_stage = "dia %d" % day
			await _check_day()
			if day >= MAX_DAY:
				_fail("o fecho não veio até o dia %d" % MAX_DAY)
				return
			if _concluded_day > 0 and day >= _concluded_day + FREE_DAYS:
				_check_story()
				return
		await _play_period()


## Depois de uma interrupção (ou com um save antigo posto na pasta): o que está
## no disco abre inteiro, é o último save (ou o novo) e o jogo segue.
func _resume_run() -> void:
	_stage = "retomada"
	if fixture != "":
		_place_fixture()
	await _go_menu()
	_check_disk()
	await _continue_from_menu()
	await _settle()
	var start := GameState.player.calendar.day
	var day := -1
	while not _done:
		await _settle()
		var calendar := GameState.player.calendar
		if calendar.day != day:
			day = calendar.day
			_day_frame = _frame
			_stage = "retomada, dia %d" % day
			await _check_day()
			if day >= start + resume_days:
				return
		await _play_period()


## O .tres do protótipo vai como estava (slot_0.tres); um .json entra no lugar do
## slot; um PlayerData antigo é gravado pelo serviço, como o jogo o importaria.
func _place_fixture() -> void:
	var dir: String = SaveManager.service.dir
	DirAccess.make_dir_recursive_absolute(dir)
	if fixture.ends_with(".json"):
		_put(SaveManager.service.json_path(SLOT), FileAccess.get_file_as_string(fixture))
		return
	var loaded := ResourceLoader.load(fixture, "", ResourceLoader.CACHE_MODE_IGNORE)
	if loaded is PlayerData:
		var player: PlayerData = loaded
		Hatchery.ensure_state(player)
		if not SaveManager.service.write(SLOT, player, Vector2.ZERO):
			_fail("fixture %s não grava" % fixture)
		return
	_put(SaveManager.service.legacy_path(SLOT), FileAccess.get_file_as_string(fixture))


func _put(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


## O save do slot, antes de o jogo tocar nele, contra a última foto do roteiro.
func _check_disk() -> void:
	## A lista de arquivos vem antes: ler o slot já pode promover o .tmp.
	var left := DirAccess.get_files_at(SaveManager.service.dir) if DirAccess.dir_exists_absolute(SaveManager.service.dir) else PackedStringArray()
	var info := SaveManager.slot_info(SLOT)
	print("BOT DISK estado=%s backup=%s restos=%s" % [info.state, info.has_backup, left])
	if not FileAccess.file_exists(SNAPSHOT):
		return
	var snapshot: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SNAPSHOT))
	if info.state != SaveService.STATE_OK:
		if not info.has_backup:
			_fail("o save anterior se perdeu: %s" % info)
			return
		## O jogador aperta "Usar o backup" na tela de espaços.
		print("BOT BACKUP usado")
		SaveManager.restore_backup(SLOT)
	var file = JSON.parse_string(FileAccess.get_file_as_string(SaveManager.service.json_path(SLOT)))
	if not file is Dictionary:
		_fail("arquivo salvo ilegível depois da interrupção")
		return
	var loaded: Dictionary = file["player"]
	## Morto no meio da gravação: as moedas dizem de que volta é o arquivo.
	var coins := int(loaded["economy"]["coins"])
	if coins > 100000:
		print("BOT DISK gravação %d" % (coins - 100000))
		snapshot["economy"]["coins"] = loaded["economy"]["coins"]
	_compare("depois da interrupção", snapshot, loaded)


func _finish() -> void:
	if _done:
		return
	_done = true
	_report()
	get_tree().quit(1 if not _fails.is_empty() else 0)


func _report() -> void:
	var data := GameState.player
	var result := {
		"perfil": profile_name, "seed": seed_value, "modo": mode,
		"dia": data.calendar.day if data != null else 0,
		"fechou_no_dia": _concluded_day,
		"beats": _beat_days,
		"eventos": _events,
		"contagem": _counts,
		"falhas": _fails,
		"avisos": _warns,
		"beats_ausentes": _result_missing,
	}
	if data != null:
		result["moedas"] = Economy.coins(data)
		result["criaturas"] = _creatures(data).size()
		result["ovos"] = data.hatchery.eggs.size()
	print("BOT RESULT %s" % JSON.stringify(result))


func _fail(text: String) -> void:
	_fails.append(text)
	print("BOT FAIL [%s] %s | %s" % [_stage, text, trail()])


func _note(text: String) -> void:
	_trail.append(text)
	if _trail.size() > 60:
		_trail.pop_front()


func _event(name: String) -> void:
	if not _events.has(name):
		_events[name] = GameState.player.calendar.day if GameState.player != null else 1


# --- Jogo novo ---

func _new_game() -> void:
	_stage = "criação"
	await _go_menu()
	await _press_text(_scene(), "MENU.NEW_GAME")
	await _until(func() -> bool: return _scene_is(CREATION), "tela de criação")
	var creation := _scene()
	creation.set_student_name("Aluno %d" % seed_value)
	creation.set_appearance(rng.randi_range(0, 3))
	await _next(creation)
	var races := ContentDB.race_ids() if ContentDB.has_method("race_ids") else []
	var race_id: StringName = races[rng.randi_range(0, races.size() - 1)]
	creation.select_race(race_id)
	var race := ContentDB.race(race_id)
	var taken: Array = []
	for i in race.choice_plus_count:
		for attr in _attribute_order():
			if not taken.has(attr):
				creation.set_plus_choice(i, attr)
				if creation.step_error() != "CREATION.ERR_PLUS_COUNT" or i + 1 < race.choice_plus_count:
					taken.append(attr)
					break
	for i in race.choice_minus_count:
		var order := _attribute_order()
		order.reverse()
		for attr in order:
			if not taken.has(attr):
				creation.set_minus_choice(i, attr)
				taken.append(attr)
				break
	if creation.step_error() != "":
		_fail("criação presa na raça %s: %s" % [race_id, creation.step_error()])
		_finish()
		return
	await _next(creation)
	var classes: Array[StringName] = [&"mago", &"espadachim", &"curandeiro", &"defensor"]
	creation.select_class(classes[seed_value % classes.size()])
	await _next(creation)
	await _next(creation)
	creation.select_ambition(seed_value % 3)
	await _next(creation)
	creation._next.pressed.emit()
	await _until(func() -> bool: return _scene_is(HUB), "pátio depois da história do começo")
	await _settle()
	var data := GameState.player
	if data.inventory.tamed_creatures.size() != 1:
		_fail("o ovo inicial não nasceu na hora: time %d, ovos %d" % [data.inventory.tamed_creatures.size(), data.hatchery.eggs.size()])
	if not data.calendar.fired_beats.has(&"embarque") or not data.calendar.fired_beats.has(&"ovo_inicial"):
		_fail("embarque/ovo_inicial não marcados: %s" % [data.calendar.fired_beats])


func _attribute_order() -> Array:
	return CombatAttributes.AttributeType.values()


func _next(creation: Node) -> void:
	await _frames(2)
	if creation.step_error() != "":
		_fail("criação presa no passo %d: %s" % [creation.step, creation.step_error()])
		_finish()
		return
	creation._next.pressed.emit()
	await _frames(2)


func _go_menu() -> void:
	get_tree().change_scene_to_file(MENU)
	await _until(func() -> bool: return _scene_is(MENU), "título")
	await _frames(2)


func _continue_from_menu() -> void:
	await _press_text(_scene(), "MENU.CONTINUE")
	await _until(func() -> bool: return _slots() != null, "tela de espaços")
	var button: Button = _slots().slot_button(SLOT)
	if button.disabled:
		_fail("slot %d não carrega: %s" % [SLOT, SaveManager.slot_info(SLOT)])
		_finish()
		return
	button.pressed.emit()
	await _until(func() -> bool: return _scene_is(HUB) and _scene().player != null, "hub carregado")


# --- Um período do dia ---

func _play_period() -> void:
	if not _scene_is(HUB):
		if _scene_is(REGION):
			await _leave_region()
			return
		if _scene_is(MENU):
			await _continue_from_menu()
			return
		_fail("cena inesperada: %s" % (_scene().scene_file_path if _scene() != null else "nenhuma"))
		_finish()
		return
	var data := GameState.player
	var calendar := data.calendar
	var day := calendar.day
	var period := calendar.period
	## Roubo e volta do segundo ovo.
	if EggTheft.happened(data):
		_event("roubo_%s" % data.hatchery.theft)
		if data.hatchery.theft_returned:
			_event("ovo_devolvido")
	var lesson := LessonService.current_lesson(calendar)
	if lesson != null and _wants_lesson(lesson):
		await _attend()
		return
	## Uma vez por dia, a vida na escola.
	if not _talked_day.has(day):
		_talked_day[day] = true
		await _school_life()
		if GameState.player.calendar.day != day or GameState.player.calendar.period != period:
			return
	if _wants_travel(day, period):
		if await _travel():
			return
	await _rest_or_sleep()


func _wants_lesson(lesson: ScheduledLesson) -> bool:
	if lesson.mandatory:
		## O descuidado ainda falta a uma obrigatória de vez em quando.
		return profile_name != "descuidado" or rng.randf() < 0.8
	if profile["attend"]:
		return true
	return profile_name == "explorador" and rng.randf() < 0.4


func _wants_travel(day: int, period: int) -> bool:
	var data := GameState.player
	if data.calendar.last_exploration_day == day or period == CalendarState.Period.NOITE:
		return false
	if ExplorationScript.leave_error(data) != "":
		return false
	if _agatha_needs_trip():
		return true
	## A primeira saída da história.
	if day >= 8 and data.calendar.last_exploration_day == 0:
		return true
	return day >= 8 and day % int(profile["travel_every"]) == 0


func _agatha_needs_trip() -> bool:
	if profile["egg"] == "recusa":
		return false
	var entry := Quests.entry_of(StoryRules.SECOND_EGG_QUEST)
	return entry != null and entry.state == QuestState.State.ACTIVE \
			and not QuestRules.is_ready(ContentDB.quest(StoryRules.SECOND_EGG_QUEST), entry)


func _attend() -> void:
	var day := GameState.player.calendar.day
	var period := GameState.player.calendar.period
	_note("aula")
	_intent = ["CLASSROOMS.ATTEND"]
	if not await _click_place(&"classrooms"):
		_fail("as salas não abriram com aula agora")
		await _rest_or_sleep()
		return
	await _settle()
	_intent = []
	_event("aula")
	if GameState.player.calendar.day == day and GameState.player.calendar.period == period:
		_fail("a aula não gastou o período")
		await _rest_or_sleep()


func _rest_or_sleep() -> void:
	var calendar := GameState.player.calendar
	var day := calendar.day
	var period := calendar.period
	var rest := false
	if period != CalendarState.Period.NOITE:
		if profile["attend"] and _lesson_later_today(calendar):
			rest = true
		## O cuidadoso e o de ovo chocado vão à noite do dia 28 ao confronto.
		elif day >= 28 and profile_name != "sem_ovo" and _concluded_day == 0:
			rest = true
		elif profile["social"] and day % 5 == 1:
			rest = true
	_note("descansa" if rest else "dorme")
	_intent = ["DORM.REST"] if rest else ["DORM.SLEEP"]
	if not await _click_place(&"dorm"):
		_fail("o dormitório não abriu")
		_finish()
		return
	await _settle()
	_intent = []
	calendar = GameState.player.calendar
	if calendar.day == day and calendar.period == period:
		_fail("dormir/descansar não passou o tempo")
		_finish()


func _lesson_later_today(calendar: CalendarState) -> bool:
	for lesson in calendar.lessons:
		if lesson.day == calendar.day and lesson.period > calendar.period and lesson.status == ScheduledLesson.Status.PENDENTE:
			return true
	return false


# --- Vida na escola ---

func _school_life() -> void:
	var day := GameState.player.calendar.day
	await _talk_agatha()
	await _use_incubator()
	if profile["social"]:
		if day % 2 == 0:
			await _talk_around()
		if day % 4 == 1:
			await _visit_shop(&"shop")
		if day % 5 == 2:
			await _visit_stable()
		if day % 3 == 0:
			await _open_notebook()
		await _visit_documents()


func _npc_actor(id: StringName) -> Node:
	if _scene() == null:
		return null
	for child in _scene().get_children():
		if child is NpcActorScript and child.npc.id == id and not child.is_queued_for_deletion():
			return child
	return null


func _talk_agatha() -> void:
	if not _scene_is(HUB) or profile["egg"] == "recusa":
		return
	var entry := Quests.entry_of(StoryRules.SECOND_EGG_QUEST)
	var quest := ContentDB.quest(StoryRules.SECOND_EGG_QUEST)
	var ready_now: bool = entry != null and entry.state == QuestState.State.ACTIVE and QuestRules.is_ready(quest, entry)
	var can_offer: bool = (entry == null or entry.state == QuestState.State.AVAILABLE) and Quests.can_offer(quest)
	if not ready_now and not can_offer:
		return
	var actor := _npc_actor(&"agatha_belvedere")
	if actor == null:
		return
	_note("fala com Agatha")
	if await _click(actor):
		await _settle()
	var after := Quests.entry_of(StoryRules.SECOND_EGG_QUEST)
	if after != null and after.state == QuestState.State.COMPLETED:
		_event("segundo_ovo_recebido")


func _talk_around() -> void:
	if not _scene_is(HUB):
		return
	var actors: Array = []
	for child in _scene().get_children():
		if (child is NpcActorScript or child is MissionObjectScript) and not child.is_queued_for_deletion():
			actors.append(child)
	if actors.is_empty():
		return
	for i in mini(3, actors.size()):
		var actor = actors[rng.randi_range(0, actors.size() - 1)]
		if not is_instance_valid(actor) or not _scene_is(HUB):
			continue
		_note("fala no hub")
		if await _click(actor):
			await _settle()


func _visit_documents() -> void:
	if not _scene_is(HUB):
		return
	for id: StringName in _scene().PLACES:
		if not _scene_is(HUB):
			return
		var place: Node = _scene().place_node(id)
		if place == null or not place.has_method("has_glint") or not place.has_glint() or id in [&"classrooms", &"shop", &"dorm"]:
			continue
		_intent = ["LORE_ACTION"]
		if await _click(place):
			await _settle()
			_event("documento")
		_intent = []


func _visit_shop(place: StringName) -> void:
	if not _scene_is(HUB):
		return
	_note("loja")
	if not await _click_place(place):
		return
	await _shop_session(_scene().shop_ui)


func _shop_session(shop: Node) -> void:
	await _frames(2)
	if not shop.is_open():
		return
	var rows: Array = shop.rows()
	for i in 2:
		rows = shop.rows()
		if rows.is_empty():
			break
		var row: Button = rows[rng.randi_range(0, rows.size() - 1)]
		if is_instance_valid(row) and not row.disabled:
			var before := Economy.coins(GameState.player)
			row.pressed.emit()
			await _frames(2)
			if Economy.coins(GameState.player) < before:
				_event("compra")
	## Vende um, quando há o que vender.
	if rng.randf() < 0.5:
		shop.sell_tab().pressed.emit()
		await _frames(2)
		var sell: Array = shop.rows()
		if not sell.is_empty():
			(sell[0] as Button).pressed.emit()
			await _frames(2)
			if shop.confirm_button().is_visible_in_tree():
				var coins := Economy.coins(GameState.player)
				shop.confirm_button().pressed.emit()
				await _frames(2)
				if Economy.coins(GameState.player) > coins:
					_event("venda")
	shop.exit_button().pressed.emit()
	await _frames(2)
	if shop.is_open():
		_fail("a loja não fechou")
		shop.close()


func _use_incubator() -> void:
	if not _scene_is(HUB) or GameState.player.hatchery.eggs.is_empty():
		return
	if WarningServiceScript.is_punished(GameState.player.calendar):
		return
	var eggs: Array[EggState] = GameState.player.hatchery.eggs
	var wanted: Array[EggState] = []
	for egg in eggs:
		## Quem guarda o segundo ovo não o põe na incubadora.
		if egg.story_id == StoryRules.SECOND_EGG and profile["egg"] != "choca":
			continue
		if Hatchery.is_ready(egg) or egg.incubator_type == EggState.NO_INCUBATOR:
			wanted.append(egg)
	if wanted.is_empty():
		return
	_note("incubadora")
	if not await _click_place(&"incubators"):
		return
	var screen: Node = _scene().incubator_ui
	await _frames(2)
	for egg in wanted:
		if not screen.is_open() or not eggs.has(egg):
			break
		var index := eggs.find(egg)
		var rows: Array = screen.rows()
		if index >= rows.size():
			_fail("a incubadora não lista o ovo %d" % index)
			break
		(rows[index] as Button).pressed.emit()
		await _frames(2)
		await _settle_incubator(screen)
	if screen.is_open():
		screen.back_button().pressed.emit()
		await _frames(2)
	if screen.is_open():
		screen.close()
	await _settle()


## Depois de escolher o ovo: escolher a incubadora, ou acompanhar o nascimento.
func _settle_incubator(screen: Node) -> void:
	for i in 600:
		if not screen.is_open():
			return
		if _cutscene() != null:
			_drive_cutscene(_cutscene())
		elif screen.is_choosing_incubator():
			var type := EggFactory.incubator_type_for(screen._egg.species_id)
			var rows: Array = screen.rows()
			var rented: bool = GameState.player.hatchery.rented_incubators.has(type)
			(rows[type] as Button).pressed.emit()
			await _frames(2)
			## Alugou agora: o segundo clique põe o ovo.
			if screen.is_choosing_incubator() and not rented and GameState.player.hatchery.rented_incubators.has(type):
				(screen.rows()[type] as Button).pressed.emit()
				await _frames(2)
			if screen.is_choosing_incubator():
				screen.back_button().pressed.emit()
				await _frames(2)
				return
			if screen.is_choosing_adornment():
				screen.skip_adornment()
			return
		elif screen.is_naming():
			var before := _creatures(GameState.player).size()
			screen.confirm_name()
			await _frames(2)
			if _creatures(GameState.player).size() != before + 1:
				_fail("o ovo não virou criatura: %s" % screen.message_text())
				return
			_event("nascimento_na_incubadora")
			for j in 600:
				if _cutscene() == null:
					return
				_drive_cutscene(_cutscene())
				await _frames(1)
			_fail("cena de boas-vindas não acaba")
			return
		elif not screen.is_hatching():
			return
		await _frames(1)
	_fail("a incubadora travou")


func _visit_stable() -> void:
	if not _scene_is(HUB):
		return
	_note("estábulo")
	if not await _click_place(&"stable"):
		return
	var screen: Node = _scene().stable_ui
	await _frames(2)
	var inventory := GameState.player.inventory
	var total := _creatures(GameState.player).size()
	if inventory.tamed_creatures.size() > 1:
		screen.select_creature(inventory.tamed_creatures[-1])
		await _frames(2)
		screen.move_chosen_to_front()
		await _frames(2)
	if inventory.tamed_creatures.size() < 3 and not inventory.stable_creatures.is_empty():
		screen.select_creature(inventory.stable_creatures[0])
		await _frames(2)
		screen.take_chosen()
		await _frames(2)
	if _creatures(GameState.player).size() != total:
		_fail("o estábulo perdeu ou duplicou criatura")
	screen.close()
	await _frames(2)


func _open_notebook() -> void:
	if _scene() == null or not _scene().has_method("_can_open_notebook"):
		return
	_note("caderno")
	_push_action(&"open_notebook")
	await _frames(2)
	var notebook: Node = _scene().notebook_ui
	if not notebook.is_open():
		_warns.append("caderno não abriu no dia %d" % GameState.player.calendar.day)
		return
	for tab in notebook.TAB_COUNT:
		notebook.select_tab(tab)
		await _frames(1)
	notebook.close()
	await _frames(2)


# --- Região ---

func _travel() -> bool:
	var day := GameState.player.calendar.day
	_note("cais")
	_intent = ["COMMON.YES"]
	if not await _click_place(&"dock"):
		_fail("o cais não abriu")
		_intent = []
		return false
	await _frames(2)
	await _settle()
	_intent = []
	if not _scene_is(REGION):
		return GameState.player.calendar.day != day
	_counts["trips"] += 1
	_event("primeira_saida_feita")
	await _explore()
	await _leave_region()
	return true


func _explore() -> void:
	var day := GameState.player.calendar.day
	if kill_at == "viagem":
		_kill_point("viagem")
	await _talk_region()
	await _walk(int(profile["steps"]))
	if not _scene_is(REGION):
		return
	for child in _scene().get_children():
		if not _scene_is(REGION) or GameState.player.calendar.day != day:
			return
		if is_instance_valid(child) and child is NestScript and child.full:
			if await _click(child):
				_event("ninho")
				await _settle()
	if profile["social"] or profile_name == "ovo_chocado":
		if _scene_is(REGION) and rng.randf() < 0.6:
			for child in _scene().get_children():
				if child is RegionNpcScript and child.place_id == &"stall":
					_note("barraca")
					_intent = ["QUEST.BUTTON.SHOP"]
					if await _click(child):
						await _settle()
						await _shop_session(_scene().shop_ui)
					_intent = []
		if _scene_is(REGION):
			await _open_notebook()


## Moradores e NPCs da vila: missões, o segundo ovo e a Provação.
func _talk_region() -> void:
	var targets: Array = []
	var quest := ContentDB.quest(StoryRules.SECOND_EGG_QUEST)
	for child in _scene().get_children():
		if child is RegionNpcScript and child.place_id != &"stall":
			if quest.talk_targets.has(child.place_id) and _agatha_needs_trip() or profile["social"]:
				targets.append(child)
		elif (child is NpcActorScript or child is MissionObjectScript):
			var wanted: bool = child is NpcActorScript and quest.talk_targets.has(child.npc.id) and _agatha_needs_trip()
			if wanted or profile["social"]:
				targets.append(child)
	for target in targets:
		if not _scene_is(REGION):
			return
		if not is_instance_valid(target) or target.is_queued_for_deletion():
			continue
		_note("fala na vila")
		if await _click(target):
			await _settle()


## Passos no mato, com os encontros que o jogo sortear.
func _walk(steps: int) -> void:
	if not _scene_is(REGION):
		return
	var cells: Array = _scene().map.cells_of(MapData.BUSH)
	for i in steps:
		if not _scene_is(REGION):
			return
		_walk_to(cells[rng.randi_range(0, cells.size() - 1)])
		await _frames(2)
		await _settle()


func _leave_region() -> void:
	if not _scene_is(REGION):
		return
	await _settle()
	if not _scene_is(REGION):
		return
	_note("volta")
	var point: Node = null
	for child in _scene().get_children():
		if child is PlaceScript and child.place_id == &"dock_return":
			point = child
	_intent = ["COMMON.YES"]
	if point == null or not await _click(point):
		_fail("o ponto de volta não abriu")
		_finish()
		return
	await _frames(2)
	await _settle()
	_intent = []
	## O confronto da noite do dia 28 começa na chegada: o cartão leva ao título.
	if not _scene_is(HUB) and not (_concluded_day > 0 and _scene_is(MENU)):
		_fail("a volta não chegou ao hub")
		_finish()


# --- Deixar o mapa livre: cada tela que apareceu, na ordem de cima para baixo ---

func _settle() -> void:
	var quiet := 0
	var spent := 0
	while not _done:
		if _handle_screen():
			quiet = 0
		else:
			quiet += 1
		if quiet >= 4:
			return
		spent += 1
		if spent > SETTLE_FRAMES:
			_fail("travado: %s" % _screen_dump())
			_finish()
			break
		await get_tree().process_frame
	## Depois de encerrar, ninguém segue jogando.
	if _done:
		await get_tree().create_timer(999.0).timeout


## true se há algo na frente do mapa (e fez o que o jogador faria).
func _handle_screen() -> bool:
	var scene := _scene()
	if scene == null:
		return true
	if get_tree().get_first_node_in_group(&"travel_transition") != null:
		return true
	var combat := _find_combat(get_tree().root)
	if combat != null:
		_drive_combat(combat)
		return true
	var cutscene := _cutscene()
	if cutscene != null:
		_drive_cutscene(cutscene)
		return true
	var card := _find_script(get_tree().root, EndingCardScript)
	if card != null:
		_drive_card(card)
		return true
	for dialog in get_tree().get_nodes_in_group(&"overworld_dialog"):
		if dialog is ChoiceDialog and dialog.is_open() and not dialog.is_queued_for_deletion():
			_choose(dialog)
			return true
	var quiz := _find_quiz(get_tree().root)
	if quiz != null:
		_drive_quiz(quiz)
		return true
	var letter := _find_script(get_tree().root, LetterScript)
	if letter != null and letter.is_open():
		var buttons: Array = letter.buttons()
		var index := 1 if letter.step() == LetterScript.Step.CONFIRM else 0
		_note("carta")
		_event("carta")
		(buttons[mini(index, buttons.size() - 1)] as Button).pressed.emit()
		return true
	var choice := _find_script(get_tree().root, CreatureChoiceScript)
	if choice != null and choice.is_open():
		_note("escolhe a criatura que volta")
		_event("escolha_da_criatura")
		if choice.is_confirming():
			choice.confirm_button().pressed.emit()
		else:
			(choice.creature_buttons()[0] as Button).pressed.emit()
		return true
	var level_up := _find_script(get_tree().root, LevelUpScript)
	if level_up != null and level_up.is_open():
		level_up.apply_suggestion()
		level_up.confirm_button().pressed.emit()
		return true
	var document := _find_script(get_tree().root, DocumentScript)
	if document != null and document.is_open():
		document.close_button().pressed.emit()
		return true
	var talk := _find_script(get_tree().root, DialogueBoxScript)
	if talk != null and talk.is_open():
		if talk.is_choosing():
			(talk.buttons()[rng.randi_range(0, talk.buttons().size() - 1)] as Button).pressed.emit()
		else:
			talk.advance()
		return true
	if scene.scene_file_path == HUB:
		if scene.player == null or not scene._arrival_done:
			return true
		if scene._flow_busy() or is_instance_valid(scene._beat_dialog):
			return true
		if scene._has_queue_work(GameState.player):
			return true
		if scene._overworld_ui.has_banner():
			return true
	elif scene.scene_file_path == REGION:
		if scene.in_combat or scene._traveling:
			return true
		if (scene._talk_flow != null and scene._talk_flow.is_busy()) or (scene._quest_flow != null and scene._quest_flow.is_busy()):
			return true
		if scene._overworld_ui.has_banner():
			return true
	return false


func _screen_dump() -> String:
	var parts: Array[String] = ["cena %s" % (_scene().scene_file_path if _scene() != null else "-")]
	var fight := _find_combat(get_tree().root)
	if fight != null:
		var unit = fight.current_unit
		parts.append("luta rodada=%d turnos=%d fase=%s vez=%s minha=%s resolvida=%s flee_bag=%s menu=%d pend=%s" % [
			fight.round_number, _combat_turns, fight.controller.phase(),
			unit.creature.creature_name if unit != null else "-", unit != null and fight._is_own(unit),
			fight._victory_resolved, is_instance_valid(fight._forced_bag), fight.main_action_menu.get_child_count(),
			fight.pending_mode])
	for node in get_tree().get_nodes_in_group(&"blocks_player_movement"):
		var script: Script = node.get_script()
		parts.append("%s %s" % [node.name, script.resource_path if script != null else "-"])
	var scene := _scene()
	if scene != null and scene.scene_file_path == HUB:
		var calendar := GameState.player.calendar
		parts.append("fila=%s pendentes=%s chegada=%s aula=%s conversa=%s beat=%s faixa=%s dia=%d/%d" % [
			scene._has_queue_work(GameState.player), calendar.pending_beats, scene._arrival_done,
			scene._lesson_flow.is_busy(), scene._talk_flow.is_busy(), is_instance_valid(scene._beat_dialog),
			scene._overworld_ui.has_banner(), calendar.day, calendar.period])
	return ", ".join(parts)


func _choose(dialog: ChoiceDialog) -> void:
	var texts: Array[String] = []
	for button: Button in dialog.buttons():
		texts.append(button.text)
	var index := _pick(dialog.text(), texts)
	_note("diálogo '%s' -> %s" % [dialog.text().left(40).replace("\n", " "), texts[index]])
	var button: Button = dialog.buttons()[index]
	button.pressed.emit()


func _pick(text: String, texts: Array[String]) -> int:
	var find := func(key: String) -> int: return texts.find(tr(key))
	for key in _intent:
		if key == "LORE_ACTION":
			var later: int = find.call("DOCS.LATER")
			if later > 0:
				return 0
		var wanted: int = find.call(key)
		if wanted >= 0:
			return wanted
	if find.call("TRIAL.BUTTON.ACCEPT") >= 0:
		return find.call("TRIAL.BUTTON.ACCEPT")
	if find.call("TRIAL.BUTTON.TRIAL") >= 0:
		## Uma vez por semana a oferta volta; o descuidado nunca repete.
		if _agatha_needs_trip() or profile_name == "descuidado":
			return find.call("TRIAL.BUTTON.TALK")
		return find.call("TRIAL.BUTTON.TRIAL")
	if find.call("QUEST.BUTTON.ACCEPT") >= 0:
		if profile["egg"] == "recusa" and text.contains(tr("QUEST.AGATHA_OVO.OFFER")):
			_event("recusou_o_ovo")
			return find.call("QUEST.BUTTON.NOT_NOW")
		return find.call("QUEST.BUTTON.ACCEPT") if profile["social"] or text.contains(tr("QUEST.AGATHA_OVO.OFFER")) \
				else find.call("QUEST.BUTTON.NOT_NOW")
	for key in ["QUEST.BUTTON.DELIVER", "QUEST.BUTTON.START", "FRIEND.BUTTON.GIVE", "FRIEND.BUTTON.FIGHT", "FRIEND.BUTTON.TIME"]:
		if find.call(key) >= 0:
			if key == "FRIEND.BUTTON.TIME" and texts[0] == tr("FRIEND.BUTTON.NOT_NOW"):
				return 0
			return find.call(key)
	if find.call("EVENT.GO_EVENT") >= 0:
		_event("evento")
		return find.call("EVENT.GO_LESSON") if profile["attend"] else find.call("EVENT.GO_EVENT")
	if find.call("EVENT.JOIN") >= 0:
		_event("evento")
		return find.call("EVENT.JOIN") if profile_name != "descuidado" else find.call("EVENT.SKIP")
	if find.call("WARNING.SKIP_ANYWAY") >= 0:
		return find.call("WARNING.SKIP_ANYWAY")
	for key in ["COMMON.OK", "STORY.CONTINUE", "DOCS.LATER", "COMMON.NO", "COMMON.CANCEL", "FRIEND.BUTTON.NOT_NOW"]:
		if find.call(key) >= 0:
			return find.call(key)
	if texts.size() > 1:
		_warns.append("diálogo sem regra no roteiro: %s %s" % [text.left(60), texts])
	return texts.size() - 1


func _drive_quiz(quiz: QuizUi) -> void:
	if quiz.continue_button().visible:
		quiz.continue_button().pressed.emit()
		return
	var answers: Array = quiz.answers()
	if answers.is_empty() or (answers[0] as Button).disabled:
		return
	var right := quiz.right_index()
	var chance := 0.9 if profile["attend"] else 0.4
	var index := right if rng.randf() < chance else (right + 1) % answers.size()
	(answers[index] as Button).pressed.emit()


func _cutscene() -> Node:
	for node in get_tree().get_nodes_in_group(&"overworld_dialog"):
		if node is CutsceneScript and node.is_running() and not node.is_waiting():
			return node
	return _egg_wait()


## A cena do ovo inicial pede a escolha: a tela do ovo está por cima.
func _egg_wait() -> Node:
	var scene := _scene()
	if scene == null or scene.scene_file_path != CREATION or scene.egg_choice() == null:
		return null
	_drive_egg(scene.egg_choice())
	return null


func _drive_egg(screen: Node) -> void:
	if screen.is_naming():
		screen.confirm_button().pressed.emit()
		return
	var cards: Array = screen.cards()
	(cards[seed_value % cards.size()] as Button).pressed.emit()


func _drive_cutscene(cutscene: Node) -> void:
	if kill_at == "cena" and cutscene.current_op() == "say" and GameState.player != null:
		_kill_point("cena")
	var box: Node = cutscene.box()
	if box.is_choosing():
		var op: String = cutscene.current_op()
		var index := 0
		if op == "decide":
			var options: Array = cutscene._track["steps"][cutscene._track["index"]]["options"]
			for i in options.size():
				var accepts: bool = StringName(options[i]["id"]) == &"aceitar"
				if accepts == (profile["egg"] != "recusa"):
					index = i
			if profile["egg"] == "recusa":
				_event("recusou_o_ovo")
		box.choose(index)
		return
	if box.is_waiting_line() and (profile["watch"] or cutscene.current_op() == "decide"):
		box.advance()
		return
	if not profile["watch"]:
		cutscene.skip_button().pressed.emit()


func _drive_card(card: Node) -> void:
	if _concluded_day > 0:
		return
	_stage = "cartão do fim"
	_event("cartao_do_fim")
	card.button().pressed.emit()
	if not Confrontation.is_concluded(GameState.player):
		_fail("o cartão não concluiu a v1.0")
	_concluded_day = GameState.player.calendar.day - 1
	var slots := _slots()
	if slots != null:
		_fail("o cartão não conseguiu gravar no espaço em uso: %s" % card.status_text())


# --- Luta ---

func _find_combat(node: Node) -> Node:
	if node is CanvasLayer and node.get_script() == CombatScript and not node.is_queued_for_deletion():
		return node
	for child in node.get_children():
		var found := _find_combat(child)
		if found != null:
			return found
	return null


func _drive_combat(combat: Node) -> void:
	if combat != _combat_seen:
		_combat_seen = combat
		_combat_turns = 0
		_turn_key = ""
		_counts["fights"] += 1
		combat.resolved.connect(_on_combat_resolved)
		var story: bool = combat.arena_place in [&"provacao", &"confronto"]
		_combat_goal = _goal(combat, story)
		_note("luta (%s, %s)" % [combat.arena_place, _combat_goal])
		if _combat_goal == "vence":
			_weaken(combat, CombatScript.TEAM_ENEMY)
		elif _combat_goal == "perde":
			_weaken(combat, CombatScript.TEAM_PLAYER)
		if combat.arena_place == &"provacao":
			_event("provacao_luta")
		elif combat.arena_place == &"confronto":
			_event("confronto_luta")
	if kill_at == "luta" and _combat_turns >= 2:
		_kill_point("luta")
	if is_instance_valid(combat.level_up_banner) and not combat.level_up_banner.is_queued_for_deletion():
		combat.level_up_banner.close()
		return
	if combat._reaction_prompt_open():
		combat._reaction_prompt.decline()
		return
	## A criatura caiu: a bolsa obrigatória espera a próxima.
	if combat._awaiting_forced_swap:
		for bag in combat.get_children():
			if bag.get(&"forced_swap") == true and not bag.is_queued_for_deletion():
				for creature: CreatureData in combat.player_bench:
					if combat.state.is_eligible_substitute(creature, combat.local_side):
						_event("troca_obrigatoria")
						bag.creature_swap_requested.emit(creature)
						return
		return
	## Os diálogos de espera: o jogador aperta para adiantar.
	combat.skip_wait()
	var unit = combat.current_unit
	if unit == null or not combat._is_own(unit) or combat.controller.phase() != CombatController.Phase.AWAITING_COMMAND \
			or combat._victory_resolved:
		return
	var key := "%d:%d" % [combat.round_number, combat.turn_index]
	if key != _turn_key:
		_turn_key = key
		_combat_turns += 1
		_ai_commands = 0
		combat.controller.ai.begin_turn()
	if _combat_turns > FIGHT_TURNS:
		_force_end(combat)
		return
	if _combat_goal == "perde":
		combat._request(&"defend")
		return
	if _combat_goal == "foge":
		for button in combat.main_action_menu.get_children():
			if button is Button and button.text == tr("COMBAT.HUD.FLEE") and not button.is_queued_for_deletion():
				button.pressed.emit()
				return
	_ai_commands += 1
	if _ai_commands > 6:
		combat._request(&"defend")
		return
	if not combat.controller.submit(combat.controller.ai.next_command(unit)):
		combat._request(&"defend")


func _goal(combat: Node, story: bool) -> String:
	if story:
		if profile["story_fights"] == "perde_uma":
			if _lost_story == 0 and combat.arena_place == &"confronto":
				_lost_story += 1
				return "perde"
			return "perde" if combat.arena_place == &"provacao" else "vence"
		return "vence"
	match profile["wild"]:
		"vence":
			return "vence"
		"perde":
			return "perde" if rng.randf() < 0.5 else "vence"
		"misto":
			var roll := rng.randf()
			return "foge" if roll < 0.2 else ("vence" if roll < 0.7 else "honesta")
	return "honesta"


func _on_combat_resolved(result: int) -> void:
	_counts[["wins", "flees", "losses"][result]] += 1
	if _combat_seen != null and is_instance_valid(_combat_seen) and _combat_seen.arena_place in [&"provacao", &"confronto"]:
		_event("%s_%s" % [_combat_seen.arena_place, ["vencido", "fugiu", "perdido"][result]])


# --- Conferências do dia ---

func _check_day() -> void:
	_check_rules()
	if not _scene_is(HUB):
		return
	await _save_and_reload()
	_check_rules()


func _state() -> Dictionary:
	return JSON.parse_string(JSON.stringify(SaveSerializer.player_to_dict(GameState.player)))


## Salva pela tela do dormitório e reabre o jogo pelo título.
func _save_and_reload() -> void:
	_intent = ["DORM.SAVE"]
	if not await _click_place(&"dorm"):
		_fail("o dormitório não abriu para salvar")
		return
	for i in 30:
		if _slots() != null:
			break
		_handle_screen()
		await _frames(1)
	_intent = []
	var slots := _slots()
	if slots == null:
		_fail("a tela de salvar não abriu: %s" % _screen_dump())
		return
	var snapshot := _state()
	## Só a partir do terceiro dia, com save e backup anteriores no disco.
	if kill_at == "gravacao" and GameState.player.calendar.day >= 3:
		_keep_snapshot(snapshot)
		await _kill_saving()
	var button: Button = slots.slot_button(SLOT)
	if button.hold_required:
		button.hold(true)
		for i in 40:
			if slots.status_label().text != "":
				break
			await _frames(1)
	else:
		button.pressed.emit()
	await _frames(1)
	if slots.status_label().text != tr("SAVE.SAVED"):
		_fail("não salvou: '%s'" % slots.status_label().text)
	_counts["saves"] += 1
	slots.back_button().pressed.emit()
	await _frames(2)
	var file = JSON.parse_string(FileAccess.get_file_as_string(SaveManager.service.json_path(SLOT)))
	if not file is Dictionary:
		_fail("arquivo salvo ilegível")
		return
	_compare("gravado", snapshot, file["player"])
	_keep_snapshot(snapshot)
	## Partida nova: nada da memória sobra.
	GameState.player = null
	GameState.pending_student = null
	GameState.pending_starter = null
	GameState.travel_arrival = &""
	GameState.pending_week_banner = 0
	SaveManager.current_slot = 0
	SaveManager.pending_load_data = null
	await _go_menu()
	await _continue_from_menu()
	_counts["reloads"] += 1
	_compare("recarregado", snapshot, _state())
	await _settle()


func _keep_snapshot(snapshot: Dictionary) -> void:
	var keep := FileAccess.open(SNAPSHOT, FileAccess.WRITE)
	keep.store_string(JSON.stringify(snapshot))
	keep.close()


func _compare(label: String, a: Variant, b: Variant, path: String = "") -> void:
	if a is Dictionary and b is Dictionary:
		for key in a:
			if not b.has(key):
				_fail("%s: sumiu %s/%s" % [label, path, key])
			else:
				_compare(label, a[key], b[key], "%s/%s" % [path, key])
		for key in b:
			if not a.has(key):
				_fail("%s: apareceu %s/%s = %s" % [label, path, key, str(b[key]).left(80)])
	elif a is Array and b is Array:
		if a.size() != b.size():
			_fail("%s: %s mudou de %s para %s" % [label, path, str(a).left(120), str(b).left(120)])
			return
		for i in a.size():
			_compare(label, a[i], b[i], "%s/%d" % [path, i])
	elif typeof(a) != typeof(b) or a != b:
		_fail("%s: %s mudou de %s para %s" % [label, path, a, b])


func _creatures(data: PlayerData) -> Array:
	return data.inventory.tamed_creatures + data.inventory.stable_creatures + data.inventory.seized_creatures


## As regras que nunca podem quebrar.
func _check_rules() -> void:
	var data := GameState.player
	var calendar := data.calendar
	var config := BalanceConfig.current()
	var day := calendar.day
	if day < int(_prev.get("day", 1)):
		_fail("o dia voltou: %d depois de %d" % [day, _prev["day"]])
	if calendar.period < 0 or calendar.period > 2:
		_fail("período %d" % calendar.period)
	## A indenização (Story 6.4) pode deixar o saldo negativo: só ela.
	if Economy.coins(data) < 0:
		_event("saldo_negativo")
	if calendar.warnings < 0 or calendar.warnings > config.warnings_limit:
		_fail("advertências %d" % calendar.warnings)
	if data.inventory.tamed_creatures.size() > 3:
		_fail("time com %d" % data.inventory.tamed_creatures.size())
	var creatures := _creatures(data)
	var seen: Array = []
	for creature: CreatureData in creatures:
		if seen.has(creature):
			_fail("criatura repetida: %s" % creature.creature_name)
		seen.append(creature)
		if creature.vida.current_value < 0 or creature.vida.current_value > creature.vida.max_value:
			_fail("vida fora da faixa: %s %d/%d" % [creature.creature_name, creature.vida.current_value, creature.vida.max_value])
	if creatures.size() < int(_prev.get("creatures", 0)):
		_fail("criaturas sumiram: %d de %d" % [creatures.size(), _prev["creatures"]])
	var second := 0
	for creature: CreatureData in creatures:
		if creature.story_id == StoryRules.SECOND_EGG:
			second += 1
	for egg: EggState in data.hatchery.eggs:
		if egg.days_left < 0:
			_fail("ovo com %d dias" % egg.days_left)
		if egg.story_id == StoryRules.SECOND_EGG:
			second += 1
	if data.hatchery.stolen != null:
		if data.hatchery.stolen.story_id == StoryRules.SECOND_EGG:
			second += 1
		if data.hatchery.theft_returned:
			_fail("ovo devolvido e ainda guardado como roubado")
	if second > 1:
		_fail("o segundo ovo está duplicado (%d)" % second)
	if int(_prev.get("second", 0)) == 1 and second == 0:
		_fail("o segundo ovo sumiu")
	var types := {}
	for egg: EggState in data.hatchery.eggs:
		if egg.incubator_type != EggState.NO_INCUBATOR:
			if types.has(egg.incubator_type):
				_fail("dois ovos na mesma incubadora")
			types[egg.incubator_type] = true
	for list: Array in [calendar.fired_beats, calendar.pending_beats]:
		var ids: Array = []
		for id in list:
			if ids.has(id):
				_fail("beat repetido: %s" % id)
			ids.append(id)
	for id in calendar.pending_beats:
		if calendar.fired_beats.has(id):
			_fail("beat %s visto e pendente" % id)
	var before: Array = _prev.get("fired", [])
	for i in before.size():
		if i >= calendar.fired_beats.size() or calendar.fired_beats[i] != before[i]:
			_fail("os beats vistos mudaram de ordem ou sumiram: %s -> %s" % [before, calendar.fired_beats])
			break
	for id in calendar.fired_beats:
		if not _beat_days.has(String(id)):
			_beat_days[String(id)] = day
		var beat := StoryDirector.beat_data(id)
		if beat != null:
			if day < beat.day:
				_fail("beat %s antes do dia dele (%d)" % [id, day])
			for required in beat.requires_beats:
				if not calendar.fired_beats.has(required) or calendar.fired_beats.find(required) > calendar.fired_beats.find(id):
					_fail("beat %s antes do requisito %s" % [id, required])
	_check_theft(data)
	if CalendarRules.month_of(day) > 1:
		_event("virada_de_mes")
	if _concluded_day > 0:
		_event("jogo_livre")
	if calendar.warnings > 0:
		_event("advertencia")
	if calendar.detention_until > 0:
		_event("detencao")
	_prev = {"day": day, "creatures": creatures.size(), "second": second, "fired": calendar.fired_beats.duplicate()}


## O roubo leva o ovo; a vitória no confronto o devolve.
func _check_theft(data: PlayerData) -> void:
	if not EggTheft.happened(data):
		return
	if data.hatchery.theft_returned:
		if data.hatchery.stolen != null:
			_fail("o roubo foi devolvido e o ovo continua retido")
		return
	## Sem o ovo do jogador para levar, o roubo é o dos ovos da Agatha.
	if data.hatchery.theft == &"proprio":
		if data.hatchery.stolen == null:
			_fail("roubo sem ovo retido")
		for egg: EggState in data.hatchery.eggs:
			if egg.story_id == StoryRules.SECOND_EGG:
				_fail("o ovo roubado continua com o jogador")


## Os 12 beats do design narrativo, pelos ids que o jogo marca. O que falta
## precisa de motivo; sem motivo é falha.
func _check_story() -> void:
	var fired: Array = GameState.player.calendar.fired_beats
	var missing := {}
	for id: StringName in [&"embarque", &"ovo_inicial", &"provocacao", &"primeira_aula", &"nascimento",
			&"primeira_saida", &"chegada_vila", &"pedido_agatha", &"noite_sadal", &"provacao", &"sumicos",
			&"arrombamento", &"pista_shaula", &"pista_icaro", &"pista_guto", &"confronto_final", &"fim_v1"]:
		if not fired.has(id):
			var entry := Quests.entry_of(StoryRules.SECOND_EGG_QUEST)
			if id == &"pedido_agatha" and entry != null and entry.state == QuestState.State.COMPLETED:
				missing[String(id)] = "a missão foi aceita pela conversa e entregue antes da tarde do dia 9"
			else:
				_fail("o beat %s não aconteceu" % id)
	_result_missing = missing
	if EggTheft.happened(GameState.player) and not GameState.player.hatchery.theft_returned:
		_fail("o ovo roubado não voltou depois do fecho")


# --- Ajudantes ---

func _scene() -> Node:
	return get_tree().current_scene


func _scene_is(path: String) -> bool:
	return _scene() != null and _scene().is_node_ready() and _scene().scene_file_path == path


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _until(check: Callable, what: String) -> void:
	for i in SETTLE_FRAMES:
		if check.call():
			return
		_handle_screen()
		await get_tree().process_frame
	_fail("nunca chegou: %s (%s)" % [what, _screen_dump()])
	_finish()
	await get_tree().create_timer(999.0).timeout


func _find_script(node: Node, script: Script) -> Node:
	## Há mais de uma cópia de algumas telas (o caderno tem a sua): vale a aberta.
	if node.get_script() == script and not node.is_queued_for_deletion() \
			and (not node.has_method(&"is_open") or node.is_open()):
		return node
	for child in node.get_children():
		var found := _find_script(child, script)
		if found != null:
			return found
	return null


func _find_quiz(node: Node) -> QuizUi:
	if node is QuizUi and not node.is_queued_for_deletion():
		return node if node.is_open() else null
	for child in node.get_children():
		var found := _find_quiz(child)
		if found != null:
			return found
	return null


func _slots() -> SaveSlotsUI:
	return _find_slots(get_tree().root)


func _find_slots(node: Node) -> SaveSlotsUI:
	if node is SaveSlotsUI and not node.is_queued_for_deletion():
		return node
	for child in node.get_children():
		var found := _find_slots(child)
		if found != null:
			return found
	return null


func _press_text(root_node: Node, key: String) -> void:
	await _frames(2)
	for button: Button in root_node.find_children("*", "Button", true, false):
		if button.text == tr(key):
			button.pressed.emit()
			await _frames(2)
			return
	_fail("botão %s não está na tela" % key)
	_finish()


func _click_place(id: StringName) -> bool:
	if not _scene_is(HUB):
		return false
	return await _click(_scene().place_node(id))


## O clique do jogador no lugar, com as guardas do jogo (perto, mapa livre).
func _click(node: Node2D) -> bool:
	await _settle()
	if not is_instance_valid(node) or not node.is_inside_tree():
		return false
	_walk_near(node)
	if not node._allowed() or not node._player_near():
		_note("lugar recusou o clique: livre=%s perto=%s %s" % [node._allowed(), node._player_near(), _screen_dump()])
		return false
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	node._on_input_event(get_viewport(), click, 0)
	await _frames(1)
	return true


func _push_action(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	get_viewport().push_input(event)


# --- Atalhos: o que um jogador não faz. Tudo o que o roteiro trapaceia está aqui ---

## Andar: o avatar aparece ao lado do alvo, sem percorrer o caminho.
func _walk_near(node: Node2D) -> void:
	_scene().player.position = node.position + Vector2(0, 20)


## Andar no mato: o avatar aparece na célula (o jogo a conta como um passo).
func _walk_to(cell: Vector2i) -> void:
	_scene().player.position = IsoGrid.to_world(cell.x, cell.y)


## Vencer ou perder: um lado fica com 1 de Vida e a luta segue pelas regras.
func _weaken(combat: Node, team: int) -> void:
	for unit: CombatUnit in combat.units:
		if unit.team == team:
			unit.creature.vida.current_value = 1
	if team == CombatScript.TEAM_PLAYER:
		for creature: CreatureData in combat.player_bench:
			creature.vida.current_value = mini(creature.vida.current_value, 1)


## Luta que não acaba em FIGHT_TURNS turnos: o lado que deve perder cai.
func _force_end(combat: Node) -> void:
	_counts["forced"] += 1
	var loser: int = CombatScript.TEAM_PLAYER if _combat_goal == "perde" else CombatScript.TEAM_ENEMY
	for unit: CombatUnit in combat.units:
		if unit.team == loser:
			unit.creature.vida.current_value = 0
	if loser == CombatScript.TEAM_PLAYER:
		for creature: CreatureData in combat.player_bench:
			creature.vida.current_value = 0
	combat._check_victory()


## Fechar o jogo no pior momento: o processo se mata sem se despedir.
func _kill_point(where: String) -> void:
	print("BOT KILL %s" % where)
	OS.kill(OS.get_process_id())


## Grava sem parar, com o número da volta nas moedas, até uma outra linha do
## processo matá-lo num instante sorteado: cai no meio de qualquer passo.
func _kill_saving() -> void:
	var data := GameState.player
	print("BOT KILL gravacao")
	var delay := 20 + (seed_value * 137) % 900
	var killer := Thread.new()
	killer.start(func() -> void:
		OS.delay_usec(delay * 1000 + (Time.get_ticks_usec() % 1000))
		OS.kill(OS.get_process_id()))
	var round := 0
	while true:
		round += 1
		data.economy.coins = 100000 + round
		SaveManager.save_game(SLOT, Vector2.ZERO)
		if round % 50 == 0:
			await get_tree().process_frame
