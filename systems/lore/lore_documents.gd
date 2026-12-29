extends RefCounted
## Regra dos documentos de lore (Story 10.6). Só static, sem estado próprio: o que foi
## achado fica em `PlayerData.documents` (id -> dia em que achou). O bilhete e a carta
## dos pais não entram ali: valem pelo que já está na caixa de cartas, sem mexer no
## save delas. Documento é só leitura: não dá bônus nem trava nada. Entra por preload.
##
## Regra de achar: cada lugar entrega no máximo um documento por dia, na ordem da
## tabela. Assim os três da Biblioteca pedem três dias de visita, e nenhum some: o
## que não foi pego continua lá.

const DocumentScript := preload("res://resources/document/lore_document_data.gd")
## O documento 10, que a história entrega (Story 10.4).
const CRUMPLED_NOTE := &"bilhete_amassado"


static func is_found(data: PlayerData, id: StringName) -> bool:
	if data == null or not ContentDB.has_lore_document(id):
		return false
	var doc: DocumentScript = ContentDB.lore_document(id)
	match doc.source:
		DocumentScript.Source.MAIL_FAREWELL:
			return _has_letter(data, LetterState.FAREWELL)
		DocumentScript.Source.MAIL_MONTHLY:
			return _has_letter(data, LetterState.MONTHLY)
	return data.documents.has(id)


## Os achados, na ordem da tabela.
static func found(data: PlayerData) -> Array[DocumentScript]:
	var result: Array[DocumentScript] = []
	for doc: DocumentScript in ContentDB.lore_documents():
		if is_found(data, doc.id):
			result.append(doc)
	return result


static func total() -> int:
	return ContentDB.lore_documents().size()


## O que o lugar `place` tem para entregar hoje; null se nada.
static func pending_at(data: PlayerData, place: StringName) -> DocumentScript:
	if data == null or data.calendar == null or place == &"":
		return null
	var next: DocumentScript = null
	for doc: DocumentScript in ContentDB.lore_documents():
		if doc.source != DocumentScript.Source.PLACE or doc.place != place:
			continue
		if not data.documents.has(doc.id):
			if next == null:
				next = doc
		elif int(data.documents[doc.id]) == data.calendar.day:
			return null
	return next


## Pega no lugar o documento `id`. false, sem mudar nada, se não é o da vez.
static func collect(data: PlayerData, id: StringName) -> bool:
	if data == null or not ContentDB.has_lore_document(id):
		return false
	var doc: DocumentScript = ContentDB.lore_document(id)
	var due := pending_at(data, doc.place)
	if due == null or due.id != id:
		return false
	data.documents[id] = data.calendar.day
	return true


## O bilhete amassado (documento 10), para o beat 10 da Story 10.4 chamar com
## `GameState.player`. false se já tinha sido entregue.
static func deliver_crumpled_note(data: PlayerData) -> bool:
	if data == null or data.calendar == null or not ContentDB.has_lore_document(CRUMPLED_NOTE) \
			or data.documents.has(CRUMPLED_NOTE):
		return false
	data.documents[CRUMPLED_NOTE] = data.calendar.day
	return true


static func _has_letter(data: PlayerData, kind: StringName) -> bool:
	if data.mail == null:
		return false
	return data.mail.letters.any(func(letter: LetterState) -> bool: return letter.kind == kind)
