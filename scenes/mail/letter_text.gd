extends RefCounted
## Os textos de uma carta dos pais (Story 4.10), montados num lugar só para a tela da
## carta e a Biblioteca do Caderno lerem igual. Só static; entra por preload.

const Loc := preload("res://common/loc.gd")
## Quantas cartas mensais diferentes se revezam (MAIL.MONTH_0..N-1).
const MONTHLY_VARIATIONS := 3


static func title(letter: LetterState) -> String:
	if letter.kind == LetterState.FAREWELL:
		return _t("MAIL.TITLE_FAREWELL")
	return _t("MAIL.TITLE_MONTH").format({"n": letter.month})


## A mensagem dos pais; a de mês par termina com a pergunta.
static func body(letter: LetterState) -> String:
	if letter.kind == LetterState.FAREWELL:
		return _t("MAIL.FAREWELL")
	var text := _t("MAIL.MONTH_%d" % (maxi(letter.month - 1, 0) % MONTHLY_VARIATIONS))
	if ParentsMail.asks_for_item(letter):
		text += "\n\n" + _t("MAIL.ASK")
	return text


## O que veio junto: moedas e item, uma linha cada; vazio se não veio nada.
static func received(letter: LetterState) -> String:
	var lines: Array[String] = []
	if letter.coins > 0:
		lines.append(_t("MAIL.COINS").format({"n": letter.coins}))
	if letter.gift_id != &"" and letter.gift_amount > 0:
		lines.append(_t("MAIL.GIFT").format({"amount": letter.gift_amount, "name": item_name(letter.gift_id)}))
	return "\n".join(lines)


## A resposta dada à pergunta; vazio se a carta não pergunta ou ainda espera.
static func requested(letter: LetterState) -> String:
	if not ParentsMail.asks_for_item(letter) or not letter.request_answered:
		return ""
	if letter.request_id == &"":
		return _t("MAIL.REQUESTED_NOTHING")
	return _t("MAIL.REQUESTED").format({"name": item_name(letter.request_id)})


## Tudo junto, para a página da Biblioteca.
static func full(letter: LetterState) -> String:
	var parts: Array[String] = [body(letter)]
	for part in [received(letter), requested(letter)]:
		if part != "":
			parts.append(part)
	return "\n\n".join(parts)


static func item_name(id: StringName) -> String:
	return Loc.t(ContentDB.item(id).item_name) if ContentDB.has_item(id) else String(id)


static func _t(key: String) -> String:
	return String(TranslationServer.translate(key))
