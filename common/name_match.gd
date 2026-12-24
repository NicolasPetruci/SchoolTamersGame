extends RefCounted
## Compara nomes de conteúdo (espécie, habilidade de adorno) sem acento e sem
## caixa. O save antigo guarda o NOME, escrito sem acento no protótipo
## ("Regeneracao"): sem isto, corrigir o português do conteúdo faria o save
## perder a habilidade do adorno ou a espécie. Entra por preload.

const ACCENTED := "áàâãäéèêëíìîïóòôõöúùûüçñ"
const PLAIN := "aaaaaeeeeiiiiooooouuuucn"


static func fold(text: String) -> String:
	var folded := text.to_lower()
	for i in ACCENTED.length():
		folded = folded.replace(ACCENTED[i], PLAIN[i])
	return folded


static func same(a: String, b: String) -> bool:
	return fold(a) == fold(b)
