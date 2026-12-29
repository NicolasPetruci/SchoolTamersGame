extends RefCounted
## Os textos de um documento (Story 10.6), para a tela de leitura e a Biblioteca
## dizerem o mesmo. Só static; entra por preload.

const T := preload("res://resources/ui/ui_tokens.gd")
const LetterText := preload("res://scenes/mail/letter_text.gd")
const PlaceScript := preload("res://scenes/school/school_place.gd")
const DocumentScript := preload("res://resources/document/lore_document_data.gd")

## Onde o nome foi raspado no texto.
const SCRAPED_MARK := "{raspado}"
## O que sobrou do nome raspado: só a marca da raspagem, clara, para o risco por cima
## aparecer inteiro.
const SCRAPED_LETTERS := "░░░░░░░░░░"


static func title(doc: DocumentScript) -> String:
	return _t(doc.title_key)


## O texto em BBCode, com o nome raspado riscado de verdade.
static func body(doc: DocumentScript) -> String:
	return _t(doc.text_key).replace(SCRAPED_MARK, "[s]%s[/s]" % SCRAPED_LETTERS)


static func kind_name(style: int) -> String:
	return _t("DOCS.KIND_%d" % style)


## "Livro · Onde: Biblioteca"; sem lugar (história), só o tipo.
static func about(doc: DocumentScript) -> String:
	if doc.place == &"":
		return kind_name(doc.style)
	return _t("DOCS.ABOUT").format({"kind": kind_name(doc.style), "place": _t(PlaceScript.name_key(doc.place))})


## A carta dos pais como documento: a do embarque é um bilhete.
static func letter_style(letter: LetterState) -> DocumentScript.Style:
	return DocumentScript.Style.BILHETE if letter.kind == LetterState.FAREWELL else DocumentScript.Style.CARTA


## O texto da carta, sem deixar um "[" virar marcação.
static func letter_body(letter: LetterState) -> String:
	return LetterText.full(letter).replace("[", "[lb]")


static func _t(key: String) -> String:
	return String(TranslationServer.translate(key))
