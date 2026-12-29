extends Node
## As conversas de missão num mapa (Story 6.4): oferta, lembrete, entrega,
## questionário, a fala de quem é procurado e os avisos da fila. O mapa é o dono
## (os diálogos entram como filhos dele). A regra é do autoload Quests.

## A conversa de missão acabou.
signal finished

const Loc := preload("res://common/loc.gd")
const OverworldUiScript := preload("res://scenes/common/overworld_ui.gd")
const ItemIcon := preload("res://common/item_icon.gd")
const QuestText := preload("res://scenes/common/quest_text.gd")

var _host: Node
var _busy := false
## Os desenhos dos itens guardados que acabam de ser entregues.
var _pending_icons: Array[Texture2D] = []
## O botão a mais de quem também faz outra coisa (a barraca) e o que vem depois.
var _extra_label := ""
var _extra := Callable()
var _after := Callable()
## A tela do questionário aberta (para os testes).
var quiz_ui: QuizUi


func setup(host: Node) -> void:
	_host = host


func is_busy() -> bool:
	return _busy


## Fala de missão com `person_id`. false = não há nada de missão: o mapa segue com
## a conversa de sempre. `after` roda quando a fala acaba; `extra_label`/`extra`
## somam um botão (a barraca abre a loja), para a missão não esconder nada.
func talk(person_id: StringName, after: Callable = Callable(), extra_label: String = "", extra: Callable = Callable()) -> bool:
	if _busy:
		return true
	_after = after
	_extra_label = extra_label
	_extra = extra
	## Quem o aluno foi procurar responde primeiro, e a conta anda.
	var counted := Quests.report_talk(person_id)
	if not counted.is_empty():
		var lines: Array[String] = []
		for quest in counted:
			var line := tr(quest.talk_line_keys[quest.talk_targets.find(person_id)])
			var progress := QuestText.progress(quest)
			lines.append("%s\n\n%s" % [QuestText.person_name(person_id), line])
			if progress != "":
				lines.append("%s: %s" % [tr(quest.title_key), progress])
		_open("\n".join(lines), [tr("COMMON.OK")], _on_ok_chosen)
		return true
	var kept := _collect_pending(person_id)
	if kept != "":
		_open(kept, [tr("COMMON.OK")], _on_ok_chosen).show_icons(_pending_icons)
		return true
	var found := Quests.interaction(person_id)
	var quest: QuestData = found["quest"]
	match found["kind"]:
		Quests.Interaction.OFFER:
			_offer(quest)
		Quests.Interaction.REMIND:
			_remind(quest)
		Quests.Interaction.READY:
			_ready_to_end(quest)
		_:
			return false
	return true


## Mostra o próximo aviso da fila; false se não há.
func show_next_notice() -> bool:
	if _busy:
		return false
	var quest := Quests.next_notice()
	if quest == null:
		return false
	_after = Callable()
	_extra_label = ""
	_extra = Callable()
	_result(quest)
	return true


# --- Falas ---

func _offer(quest: QuestData) -> void:
	Quests.mark_heard(quest.id)
	var text := "%s\n\n%s\n\n%s" % [QuestText.person_name(quest.giver_id), tr(quest.offer_key), QuestText.terms(quest)]
	_open(text, [tr("QUEST.BUTTON.ACCEPT"), tr("QUEST.BUTTON.NOT_NOW")], _on_offer_chosen.bind(quest.id)) \
			.show_icons(_reward_icons(quest))


func _on_offer_chosen(index: int, id: StringName) -> void:
	if index == 0:
		Quests.accept(id)
	_close.call_deferred(index == 2)


func _remind(quest: QuestData) -> void:
	var text := "%s\n\n%s" % [QuestText.person_name(quest.giver_id), tr(quest.reminder_key)]
	var progress := QuestText.progress(quest)
	if progress != "":
		text += "\n\n" + progress
	_open(text, [tr("COMMON.OK")], _on_ok_chosen)


func _ready_to_end(quest: QuestData) -> void:
	var name := QuestText.person_name(quest.giver_id)
	match quest.kind:
		QuestData.Kind.DELIVER:
			var text := tr("QUEST.CONFIRM.DELIVER").format({"name": name, "amount": quest.needed(),
					"item": Loc.t(ContentDB.item(quest.item_id).item_name)})
			_open(text, [tr("QUEST.BUTTON.DELIVER"), tr("QUEST.BUTTON.NOT_NOW")], _on_deliver_chosen.bind(quest)) \
					.show_icons([ItemIcon.of_id(quest.item_id)])
		QuestData.Kind.QUIZ:
			var text := "%s\n\n%s\n\n%s" % [name, tr(quest.reminder_key),
					tr("QUEST.QUIZ_TERMS").format({"min": quest.min_correct, "total": quest.questions.size(), "n": quest.indemnity})]
			_open(text, [tr("QUEST.BUTTON.START"), tr("QUEST.BUTTON.NOT_NOW")], _on_quiz_chosen.bind(quest))
		_:
			Quests.complete(quest.id)
			_result(quest, "%s\n\n%s" % [name, tr(quest.done_key)])


func _on_deliver_chosen(index: int, quest: QuestData) -> void:
	if index == 0:
		_deliver.call_deferred(quest)
	else:
		_close.call_deferred(index == 2)


func _deliver(quest: QuestData) -> void:
	if Quests.complete(quest.id):
		_result(quest, "%s\n\n%s" % [QuestText.person_name(quest.giver_id), tr(quest.done_key)])
	else:
		_close(false)


# --- Questionário ---

func _on_quiz_chosen(index: int, quest: QuestData) -> void:
	if index == 0:
		_start_quiz.call_deferred(quest)
	else:
		_close.call_deferred(index == 2)


## As respostas são embaralhadas; a primeira do .tres é a certa.
func _start_quiz(quest: QuestData) -> void:
	var questions: Array[Dictionary] = []
	for source: Dictionary in quest.questions:
		var answers: Array = (source["answers"] as Array).duplicate()
		var right: String = answers[0]
		ScheduleGenerator.shuffle_in_place(answers, Dice.world)
		questions.append({"question": source["question"], "answers": answers, "right": answers.find(right)})
	quiz_ui = QuizUi.new()
	_host.add_child(quiz_ui)
	quiz_ui.finished.connect(_on_quiz_finished.bind(quest))
	quiz_ui.open_questions("%s · %s" % [QuestText.person_name(quest.giver_id), tr(quest.title_key)], questions)


func _on_quiz_finished(correct: int, quest: QuestData) -> void:
	quiz_ui = null
	_after_quiz.call_deferred(correct, quest)


func _after_quiz(correct: int, quest: QuestData) -> void:
	var passed := Quests.answer_quiz(quest.id, correct)
	_result(quest, "%s\n\n%s" % [QuestText.person_name(quest.giver_id), tr(quest.done_key)] if passed else "")


# --- Interno ---

## O aviso de concluída, falhada ou expirada. Só sai da fila quando o jogador o
## fecha: se uma luta o derrubar, ele volta.
func _result(quest: QuestData, prefix: String = "") -> void:
	var text := QuestText.notice(quest)
	if prefix != "":
		text = "%s\n\n%s" % [prefix, text]
	var dialog := _open(text, [tr("COMMON.OK")], _on_result_chosen.bind(quest.id))
	if Quests.state_of(quest.id) == QuestState.State.COMPLETED:
		dialog.show_icons(_reward_icons(quest))


## Moedas, itens e ovo da recompensa, com o desenho de cada um.
func _reward_icons(quest: QuestData) -> Array[Texture2D]:
	var result: Array[Texture2D] = []
	if quest.reward_coins > 0:
		result.append(ItemIcon.coins())
	result.append_array(ItemIcon.of_ids(quest.reward_items.keys()))
	if quest.reward_egg != &"":
		result.append(ItemIcon.egg(quest.reward_egg))
	return result


func _on_result_chosen(index: int, id: StringName) -> void:
	if _host.get("in_combat") != true:
		Quests.clear_notice(id)
	_close.call_deferred(index == 1)


## Os itens que não couberam na conclusão e que quem deu ainda guarda.
func _collect_pending(person_id: StringName) -> String:
	var got := {}
	_pending_icons = []
	for quest in ContentDB.quests():
		if quest.giver_id == person_id:
			got.merge(Quests.deliver_pending(quest.id))
	if got.is_empty():
		return ""
	_pending_icons = ItemIcon.of_ids(got.keys())
	return tr("FRIEND.DELIVERED").format({"name": QuestText.person_name(person_id), "list": QuestText.item_list(got)})


## Abre um diálogo desta conversa; o botão a mais (se houver) vai por último.
func _open(text: String, options: Array[String], on_chosen: Callable) -> ChoiceDialog:
	_busy = true
	if _extra_label != "":
		options.append(_extra_label)
	return OverworldUiScript.open_choice(_host, text, options, on_chosen)


func _on_ok_chosen(index: int) -> void:
	_close.call_deferred(index == 1)


## Acabou: o botão a mais, se escolhido, ou o que o mapa pediu para vir depois.
func _close(extra_chosen: bool) -> void:
	_busy = false
	finished.emit()
	var next := _extra if extra_chosen and _extra_label != "" else _after
	_after = Callable()
	_extra = Callable()
	_extra_label = ""
	if next.is_valid():
		next.call()
