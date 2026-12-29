extends RefCounted
## Corpo padrão e o que muda por raça (Story 9.4). `colors`: S pele, s sombra,
## H cabelo, i sombra do cabelo. A silhueta diz a raça: orelhas, altura, asas,
## chifres, rabo.

const BODY_FRONT := {
	2: "......HHHH......", 3: ".....HHHHHH.....", 4: ".....HSSSSH.....",
	5: ".....HSoSoS.....", 6: ".....iSSSSS.....", 7: "......sSSs......",
	8: ".....eeeeee.....", 9: "....SeeeeeeS....", 10: "....SeeeeeeS....",
	11: ".....eeeeee.....", 12: "......ee.ee.....", 13: "......ee.ee.....",
	14: ".....eee.eee....",
}
const BODY_BACK := {
	2: "......HHHH......", 3: ".....HHHHHH.....", 4: ".....HHHHHH.....",
	5: ".....HHHHHH.....", 6: ".....iHHHHi.....", 7: "......iSSi......",
	8: ".....eeeeee.....", 9: "....SeeeeeeS....", 10: "....SeeeeeeS....",
	11: ".....eeeeee.....", 12: "......ee.ee.....", 13: "......ee.ee.....",
	14: ".....eee.eee....",
}

static var ART := {
	&"humano": {"colors": _colors("f0c096", "c88a68", "8a5430", "5e3720")},
	## Orelhas compridas apontando para os lados e cabelo longo.
	&"elfo": {"colors": _colors("f4d9bc", "d3a888", "f2dc8a", "c2a451"),
		"front": {3: "..S..........S..", 4: "..SS........SS..", 5: "...SS......SS...",
			7: ".....H....H.....", 8: ".....i....i....."},
		"back": {3: "..S..........S..", 4: "..SS........SS..", 5: "...SS......SS...",
			7: ".....HHHHHH.....", 8: ".....iHHHHi.....", 9: "......iHHi......"}},
	## Baixo e largo, com barba.
	&"anao": {"colors": _colors("e0a878", "b57a52", "c4632a", "8c3f1a"),
		"front": {6: ".....H....H.....", 7: ".....HHHHHH.....", 8: "....iHHHHHHi....",
			9: "...S.iHHHHi.S...", 10: "...S..iHHi..S...", 11: "......iHHi......"},
		"back": {5: "....H......H....", 6: "....HH....HH....", 9: "...S........S...",
			10: "...S........S...", 11: "...S........S..."}},
	## Pequena, com quatro asas.
	&"fada": {"colors": _colors("f2cdb0", "cc9a80", "5c8fd0", "3a5f9a"),
		"behind": {5: ".CC..........CC.", 6: "CCKC........CKCC", 7: "CKKKC......CKKKC",
			8: ".CKKKC....CKKKC.", 9: "..CKKK....KKKC..", 10: "...CKK....KKC...",
			11: "..CKK......KKC..", 12: "..CC........CC.."},
		"front": {1: ".....c....c.....", 2: "......c..c......"},
		"back": {5: ".CC..........CC.", 6: "CCKC........CKCC", 7: "CKKKC......CKKKC",
			8: ".CKKKC....CKKKC.", 9: "..CKKKC..CKKKC..", 10: "...CKK....KKC...",
			11: "..CKK......KKC..", 12: "..CC........CC.."}},
	## Alto e forte: presas, moicano e braços grossos.
	&"orc": {"colors": _colors("8db25a", "5f7f3a", "3a2a1a", "241a10"),
		"front": {0: ".......HH.......", 1: "......HHHH......", 6: "......h..h......",
			7: "......h..h......", 8: "...SS......SS...", 9: "..SSS......SSS..",
			10: "..SS........SS..", 11: "..ss........ss.."},
		"back": {0: ".......HH.......", 1: "......HHHH......", 2: ".......HH.......",
			8: "...SS......SS...", 9: "..SSS......SSS..", 10: "..SS........SS..",
			11: "..ss........ss.."}},
	## Baixo, com orelhas enormes e nariz comprido.
	&"goblinoide": {"colors": _colors("b8c24a", "848c2e", "4a3326", "33231a"),
		"front": {3: ".S............S.", 4: ".SSS........SSS.", 5: "..SSSs....sSSS..",
			6: "....s.....SSS..."},
		"back": {3: ".S............S.", 4: ".SSS........SSS.", 5: "..SSSs....sSSS..",
			6: "....s......s...."}},
	## Chifres curvos, pele pálida e olhos vermelhos.
	&"amaldicoado": {"colors": _colors("c3b2ce", "8f7c9e", "2f2038", "1d1424"),
		"front": {0: "...h........h...", 1: "...hh......hh...", 2: "....hh....hh....",
			3: ".....T....T.....", 5: ".......R.R......"},
		"back": {0: "...h........h...", 1: "...hh......hh...", 2: "....hh....hh....",
			3: ".....T....T....."}},
	## Crista de penas e rabo.
	&"semi_criatura": {"colors": _colors("d8a070", "a86e48", "2e8d84", "1c5c58"),
		"behind": {8: ".HH.............", 9: ".HHH............", 10: "..HHH...........",
			11: "...HHH..........", 12: "....HH.........."},
		"front": {0: ".......H.H......", 1: "....H.HHHH......", 2: "....HHHH........",
			3: "...HHH..........", 4: "...H............"},
		"back": {0: ".......HH.......", 1: ".......HH.......", 9: ".......HH.......",
			10: ".......HHH......", 11: "........HHH.....", 12: ".........HHH....",
			13: "..........HH...."}},
}


static func _colors(skin: String, shade: String, hair: String, hair_shade: String) -> Dictionary:
	return {"S": Color(skin), "s": Color(shade), "H": Color(hair), "i": Color(hair_shade)}
