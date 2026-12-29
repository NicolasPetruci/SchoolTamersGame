extends RefCounted
## Texto fixo de tela que acompanha a troca de idioma (Story 10.7). Telas que o
## jogo monta uma vez e guarda (estações, Caderno, faixa do calendário) não se
## refazem sozinhas: o `bind` anota a chave no próprio nó, e o Settings reescreve
## todos os anotados na hora em que o idioma muda. Texto com `{variáveis}` não
## passa por aqui, porque o `refresh` de cada tela já o refaz.
##
## `t` traduz o texto que mora em português no código ou nos `.tres` (nomes de
## ataque, item e espécie, linhas do log de luta). O dado continua em português,
## porque o save e as regras comparam por ele; só a exibição muda, pela chave
## que sai do próprio texto. Só estático, por preload.

const META := &"loc"
const NameMatch := preload("res://common/name_match.gd")
const SLUG_LENGTH := 40


## A tradução do texto em português; sem linha no CSV (nome que a pessoa deu à
## criatura, por exemplo) volta o próprio texto.
static func t(text: String) -> String:
	if text.is_empty():
		return text
	var key := key_of(text)
	var out := String(TranslationServer.translate(key))
	return text if out == key else out


## "Bola de Lodo" vira "TXT.BOLA_DE_LODO.<hash>": legível, e o hash separa os
## textos que o resumo juntaria.
static func key_of(text: String) -> String:
	var slug := ""
	for c in NameMatch.fold(text):
		if (c >= "a" and c <= "z") or (c >= "0" and c <= "9"):
			slug += c
		elif not slug.ends_with("_"):
			slug += "_"
		if slug.length() >= SLUG_LENGTH:
			break
	return "TXT.%s.%08X" % [slug.lstrip("_").rstrip("_").to_upper(), text.hash()]


## Escreve `node.property = tr(key)` e lembra a chave. `upper` é para títulos em
## caixa alta.
static func bind(node: Object, key: String, upper := false, property := &"text") -> void:
	var bound: Dictionary = node.get_meta(META, {})
	bound[property] = [key, upper]
	node.set_meta(META, bound)
	_write(node, property, key, upper)


## Reescreve os textos anotados de `root` e dos descendentes.
static func retranslate(root: Node) -> void:
	var pending: Array[Node] = [root]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		if node.has_meta(META):
			var bound: Dictionary = node.get_meta(META)
			for property: StringName in bound:
				_write(node, property, bound[property][0], bound[property][1])
		pending.append_array(node.get_children(true))


static func _write(node: Object, property: StringName, key: String, upper: bool) -> void:
	var text := String(TranslationServer.translate(key))
	node.set(property, text.to_upper() if upper else text)
