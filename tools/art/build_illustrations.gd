extends SceneTree
## As ilustrações de tela cheia das cenas (Story 10.1), em 320×180: o jogo as
## amplia 2× sem filtro. Rodar de novo sobrescreve os PNGs. Depois, reimportar:
##   godot --headless --path . -s tools/art/build_illustrations.gd
##   godot --headless --path . --import

const ArtCanvas := preload("res://tools/art/art_canvas.gd")

const DIR := "res://assets/art/illustrations/"
const W := 320
const H := 180


func _init() -> void:
	_embarque().save(DIR + "embarque.png")
	_nascimento().save(DIR + "nascimento.png")
	_confronto().save(DIR + "confronto.png")
	quit()


## Pontilhado entre duas faixas de cor, sem meio-tom.
func _bands(c: ArtCanvas, bands: Array) -> void:
	for y in H:
		for i in range(bands.size() - 1, -1, -1):
			var top: int = bands[i][0]
			if y >= top:
				c.rect(0, y, W, 1, bands[i][1])
				if i > 0 and y < top + 4:
					for x in range(y % 2, W, 2 if y < top + 2 else 4):
						c.px(x, y, bands[i - 1][1])
				break


func _cloud(c: ArtCanvas, x: int, y: int, size: int, light: String, shade: String) -> void:
	c.ellipse(x, y + size * 0.25, size * 2.2, size * 0.7, shade)
	c.ellipse(x - size, y, size, size * 0.7, light)
	c.ellipse(x + size * 0.2, y - size * 0.4, size * 1.3, size, light)
	c.ellipse(x + size * 1.3, y + size * 0.1, size * 0.9, size * 0.6, light)


## A ilha-escola nas costas do Zéfiro, vista do cais, ao lado do balão.
func _embarque() -> ArtCanvas:
	var c := ArtCanvas.new(W, H)
	_bands(c, [[0, "b"], [44, "B"], [92, "c"], [138, "C"]])
	for star in [Vector2i(24, 12), Vector2i(70, 26), Vector2i(132, 9), Vector2i(292, 18), Vector2i(250, 34)]:
		c.px(star.x, star.y, "h")
	_cloud(c, 40, 52, 9, "C", "K")
	_cloud(c, 286, 74, 11, "C", "K")
	_cloud(c, 112, 142, 14, "h", "C")

	## O dragão: corpo comprido sob a ilha, asas abertas atrás, cabeça à esquerda.
	var wing := ArtCanvas.new(W, H)
	wing.poly([Vector2(166, 104), Vector2(206, 66), Vector2(318, 40), Vector2(296, 66), Vector2(304, 84), Vector2(276, 82), Vector2(272, 104), Vector2(244, 98), Vector2(228, 122)], "x")
	wing.poly([Vector2(150, 108), Vector2(118, 72), Vector2(30, 66), Vector2(56, 82), Vector2(50, 98), Vector2(78, 96), Vector2(92, 114), Vector2(112, 108), Vector2(134, 128)], "x")
	for tip in [Vector2i(318, 40), Vector2i(304, 84), Vector2i(272, 104)]:
		wing.line(206, 68, tip.x, tip.y, "X")
	for tip in [Vector2i(30, 66), Vector2i(50, 98), Vector2i(92, 114)]:
		wing.line(118, 74, tip.x, tip.y, "X")
	wing.outline()
	c.paste(0, 0, wing)

	var body := ArtCanvas.new(W, H)
	## cauda
	body.poly([Vector2(214, 118), Vector2(262, 122), Vector2(296, 108), Vector2(314, 92), Vector2(306, 118), Vector2(270, 140), Vector2(216, 142)], "g")
	body.poly([Vector2(310, 98), Vector2(319, 80), Vector2(318, 102)], "X")
	## tronco e pescoço
	body.ellipse(168, 126, 66, 22, "g")
	body.poly([Vector2(120, 114), Vector2(86, 112), Vector2(62, 128), Vector2(66, 148), Vector2(94, 132), Vector2(130, 142)], "g")
	## cabeça
	body.ellipse(56, 140, 20, 13, "g")
	body.poly([Vector2(42, 134), Vector2(16, 144), Vector2(20, 152), Vector2(52, 152)], "g")
	body.poly([Vector2(60, 130), Vector2(82, 112), Vector2(70, 134)], "S")
	body.poly([Vector2(50, 130), Vector2(62, 108), Vector2(60, 130)], "S")
	body.rect(46, 136, 6, 4, "y")
	body.rect(49, 136, 2, 4, "o")
	body.line(18, 150, 46, 148, "o")
	body.rect(20, 143, 2, 2, "o")
	## barriga em placas e escamas
	for i in 10:
		body.ellipse(122 + i * 11, 140 - absi(i - 4), 6, 5, "l")
		body.line(118 + i * 11, 137 - absi(i - 4), 126 + i * 11, 137 - absi(i - 4), "G")
	for x in range(108, 226):
		for y in range(108, 134):
			if body.filled(x, y) and ArtCanvas.noise(x, y, 7) % 9 == 0:
				body.px(x, y, "G")
	## patas recolhidas
	for foot in [120, 196]:
		body.ellipse(foot, 148, 9, 6, "g")
		for claw in 3:
			body.rect(foot - 6 + claw * 5, 153, 2, 3, "S")
	body.outline()
	c.paste(0, 0, body)

	## A ilha: rocha em ponta apoiada no dorso, grama, torres e chaminés.
	var isle := ArtCanvas.new(W, H)
	isle.poly([Vector2(104, 84), Vector2(232, 84), Vector2(222, 96), Vector2(206, 100), Vector2(196, 112), Vector2(176, 108), Vector2(164, 118), Vector2(150, 106), Vector2(132, 110), Vector2(122, 96)], "1")
	for x in range(108, 228, 9):
		isle.line(x, 88, x + 4, 100 + ArtCanvas.noise(x, 3, 2) % 8, "2")
	isle.ellipse(168, 83, 66, 7, "G")
	isle.ellipse(168, 81, 62, 5, "l")
	## muralha e torres
	isle.rect(128, 64, 82, 18, "3")
	for x in range(128, 210, 6):
		isle.rect(x, 61, 3, 3, "3")
	for tower in [[122, 46, 14], [160, 26, 18], [200, 42, 14]]:
		var x: int = tower[0]
		var top: int = tower[1]
		var wide: int = tower[2]
		isle.rect(x, top, wide, 82 - top, "4")
		isle.rect(x + wide - 4, top, 4, 82 - top, "3")
		isle.poly([Vector2(x - 3, top), Vector2(x + wide / 2.0, top - 16), Vector2(x + wide + 3, top)], "R")
		isle.line(x + wide / 2, top - 15, x + wide, top - 2, "r")
		for y in range(top + 6, 74, 10):
			isle.rect(x + wide / 2 - 2, y, 3, 5, "y")
	isle.line(169, 10, 169, 2, "w")
	isle.rect(170, 2, 9, 5, "y")
	for x in range(136, 200, 12):
		isle.rect(x, 69, 4, 6, "Y")
	isle.rect(163, 70, 12, 12, "w")
	## engrenagem e chaminés a vapor
	isle.ellipse(143, 92, 6, 6, "O")
	isle.ellipse(143, 92, 2, 2, "w")
	for tooth in [Vector2i(142, 84), Vector2i(142, 98), Vector2i(135, 91), Vector2i(149, 91)]:
		isle.rect(tooth.x, tooth.y, 3, 3, "O")
	for x in [146, 186]:
		isle.rect(x, 50, 6, 14, "E")
		isle.rect(x - 1, 48, 8, 3, "w")
	## árvores
	for x in [112, 214, 224]:
		isle.rect(x, 74, 2, 7, "w")
		isle.ellipse(x + 1, 72, 5, 6, "G")
	## cristal de éter
	isle.poly([Vector2(184, 96), Vector2(189, 104), Vector2(184, 114), Vector2(179, 104)], "X")
	isle.line(184, 98, 182, 104, "C")
	isle.outline()
	c.paste(0, 0, isle)
	for puff in [[146, 40, 4], [152, 30, 5], [186, 40, 4], [194, 28, 6]]:
		_cloud(c, puff[0], puff[1], puff[2], "h", "4")

	## O balão, à direita, subindo na direção da ilha.
	var balloon := ArtCanvas.new(W, H)
	balloon.ellipse(280, 122, 20, 23, "R")
	balloon.ellipse(280, 122, 11, 23, "y")
	balloon.ellipse(280, 122, 4, 23, "R")
	for x in [268, 292]:
		balloon.line(x, 140, 280 + signi(x - 280) * 7, 156, "w")
	balloon.rect(272, 155, 17, 9, "E")
	balloon.rect(272, 157, 17, 2, "W")
	balloon.outline()
	c.paste(0, 0, balloon)

	## O cais de tábuas em primeiro plano, com o aluno e os pais de costas.
	var dock := ArtCanvas.new(W, H)
	dock.poly([Vector2(0, 160), Vector2(128, 160), Vector2(146, 180), Vector2(0, 180)], "W")
	for y in [164, 170, 176]:
		dock.line(0, y, 144, y, "w")
	dock.line(0, 160, 128, 160, "v")
	for post in [6, 60, 118]:
		dock.rect(post, 146, 5, 16, "w")
		dock.rect(post, 144, 5, 3, "v")
	dock.line(8, 150, 120, 150, "t")
	for person in [[38, 148, "r", "e"], [58, 152, "p", "w"], [76, 146, "x", "e"]]:
		var x: int = person[0]
		var y: int = person[1]
		dock.rect(x - 5, y + 7, 11, 170 - y - 7, person[2])
		dock.ellipse(x + 0.5, y + 2, 5, 5, person[3])
		dock.rect(x - 4, 170, 3, 5, "o")
		dock.rect(x + 2, 170, 3, 5, "o")
	dock.rect(54, 162, 10, 9, "t")
	dock.outline()
	c.paste(0, 0, dock)
	return c


## O ovo rachando no ninho. A casca usa as cores-chave (magenta): o jogo pinta
## com a cor da espécie que está nascendo.
func _nascimento() -> ArtCanvas:
	var c := ArtCanvas.new(W, H)
	c.rect(0, 0, W, H, "n")
	## clarão que sai do ovo, em anéis pontilhados
	for y in H:
		for x in W:
			var d := Vector2(x - 160, (y - 82) * 1.25).length()
			var dither := (x + y) % 2 == 0
			if d < 66 or (d < 72 and dither):
				c.px(x, y, "p")
			elif d < 96 or (d < 104 and dither):
				c.px(x, y, "N")
	for i in 16:
		var angle := TAU * i / 16.0 + 0.1
		var from := Vector2(160, 82) + Vector2(cos(angle), sin(angle) * 0.85) * 66
		var to := Vector2(160, 82) + Vector2(cos(angle), sin(angle) * 0.85) * (84 + i % 3 * 10)
		c.line(int(from.x), int(from.y), int(to.x), int(to.y), "Y" if i % 2 == 0 else "y")
	## chão e a parte de trás do ninho
	c.ellipse(160, 170, 190, 30, "e")
	c.ellipse(160, 142, 72, 20, "w")
	c.ellipse(160, 141, 62, 14, "e")

	var egg := ArtCanvas.new(W, H)
	for y in range(30, 146):
		var t := (y - 90) / 56.0
		if absf(t) > 1.0:
			continue
		## Mais fino em cima que embaixo.
		var half := int(46.0 * sqrt(1.0 - t * t) * (1.0 + 0.14 * t))
		egg.rect(160 - half, y, half * 2, 1, "o")
	var image := egg.image
	var light := Color("#ff00ff")
	var dark := Color("#aa00aa")
	for y in H:
		for x in W:
			if image.get_pixel(x, y).a == 0.0:
				continue
			var d := Vector2(x - 142, (y - 72) * 0.8).length()
			image.set_pixel(x, y, light if d < 44 or (d < 50 and (x + y) % 2 == 0) else dark)
	## brilho e pintas da casca
	egg.ellipse(140, 62, 7, 12, "h")
	egg.ellipse(146, 46, 3, 3, "h")
	for spot in [[176, 68, 6], [138, 108, 5], [182, 112, 8], [156, 126, 4], [172, 46, 4]]:
		egg.ellipse(spot[0], spot[1], spot[2], spot[2] * 0.8, "a")
	## a rachadura com a luz de dentro, e o buraco com dois olhos
	var crack := [Vector2i(114, 92), Vector2i(126, 82), Vector2i(136, 94), Vector2i(148, 80), Vector2i(160, 92), Vector2i(172, 78), Vector2i(184, 90), Vector2i(196, 80), Vector2i(208, 88)]
	for i in crack.size() - 1:
		for offset in [-1, 0, 1, 2]:
			var a: Vector2i = crack[i]
			var b: Vector2i = crack[i + 1]
			if egg.filled(a.x, a.y) or egg.filled(b.x, b.y):
				egg.line(a.x, a.y + offset, b.x, b.y + offset, "o" if offset == -1 or offset == 2 else "Y")
	egg.poly([Vector2(146, 82), Vector2(160, 92), Vector2(172, 79), Vector2(167, 66), Vector2(152, 68)], "o")
	for eye in [152, 162]:
		egg.rect(eye, 75, 5, 6, "y")
		egg.rect(eye + 2, 75, 2, 6, "o")
		egg.px(eye + 1, 76, "h")
	for line in [[160, 92, 154, 108], [154, 108, 162, 118], [126, 82, 130, 68]]:
		egg.line(line[0], line[1], line[2], line[3], "o")
	egg.outline()
	c.paste(0, 0, egg)
	## pedaços de casca soltos
	for piece in [[98, 58], [222, 50], [232, 104], [86, 110]]:
		var p := Vector2(piece[0], piece[1])
		var shard := ArtCanvas.new(W, H)
		shard.poly([p, p + Vector2(12, 3), p + Vector2(5, 12)], "h")
		shard.outline()
		c.paste(0, 0, shard)

	## a frente do ninho, em gravetos
	var nest := ArtCanvas.new(W, H)
	nest.poly([Vector2(88, 142), Vector2(106, 136), Vector2(130, 146), Vector2(160, 150), Vector2(192, 146), Vector2(214, 136), Vector2(232, 142), Vector2(218, 164), Vector2(184, 172), Vector2(136, 172), Vector2(102, 164)], "E")
	for i in 70:
		var x := 92 + ArtCanvas.noise(i, 1, 5) % 130
		var y := 142 + ArtCanvas.noise(i, 2, 5) % 26
		var to := Vector2i(x + 12 + i % 9, y + (i % 7) - 3)
		if nest.filled(x, y) and nest.filled(to.x, to.y):
			nest.line(x, y, to.x, to.y, ["W", "v", "w", "t"][i % 4])
	nest.outline()
	c.paste(0, 0, nest)
	return c


## O fim do confronto, sob o céu vermelho: no cais, o ovo de volta nos braços
## (a casca em magenta, pintada pelo jogo), três vultos indo embora e, no alto
## da rocha, uma silhueta de centaura, sem nome.
func _confronto() -> ArtCanvas:
	var c := ArtCanvas.new(W, H)
	_bands(c, [[0, "o"], [30, "p"], [66, "r"], [106, "R"], [136, "O"]])
	for star in [Vector2i(30, 10), Vector2i(98, 22), Vector2i(150, 8), Vector2i(196, 30)]:
		c.px(star.x, star.y, "Y")
	## A lua baixa, grande, atrás da rocha.
	c.ellipse(262, 56, 30, 30, "y")
	c.ellipse(256, 50, 20, 20, "Y")
	_cloud(c, 60, 62, 9, "R", "r")
	_cloud(c, 170, 96, 11, "O", "R")

	## A rocha e, no alto dela, a centaura de arco na mão, toda em sombra.
	var cliff := ArtCanvas.new(W, H)
	cliff.poly([Vector2(212, 180), Vector2(226, 124), Vector2(240, 108), Vector2(238, 92), Vector2(254, 82), Vector2(292, 84), Vector2(302, 98), Vector2(320, 100), Vector2(320, 180)], "o")
	## corpo de cavalo, de perfil para a esquerda
	cliff.ellipse(271, 66, 15, 8, "o")
	for leg in [[260, 68, 258, 83], [265, 70, 266, 83], [278, 70, 276, 83], [283, 68, 286, 83]]:
		cliff.line(leg[0], leg[1], leg[2], leg[3], "o")
		cliff.line(leg[0] + 1, leg[1], leg[2] + 1, leg[3], "o")
	cliff.poly([Vector2(284, 62), Vector2(297, 68), Vector2(294, 78), Vector2(288, 68)], "o")
	## tronco, cabeça, cabelo ao vento e o arco
	cliff.poly([Vector2(255, 66), Vector2(256, 46), Vector2(266, 46), Vector2(266, 64)], "o")
	cliff.ellipse(260, 40, 5, 6, "o")
	cliff.poly([Vector2(262, 36), Vector2(280, 40), Vector2(272, 44), Vector2(276, 52), Vector2(263, 44)], "o")
	cliff.line(257, 50, 246, 54, "o")
	cliff.line(257, 51, 246, 55, "o")
	for bow in [[249, 36, 242, 46], [242, 46, 242, 62], [242, 62, 249, 72]]:
		cliff.line(bow[0], bow[1], bow[2], bow[3], "o")
	cliff.line(249, 36, 249, 72, "p")
	c.paste(0, 0, cliff)

	## O cais de tábuas.
	var dock := ArtCanvas.new(W, H)
	dock.poly([Vector2(0, 144), Vector2(238, 144), Vector2(262, 180), Vector2(0, 180)], "w")
	for y in [150, 158, 168, 178]:
		dock.line(0, y, 262, y, "e")
	dock.line(0, 144, 238, 144, "W")
	for post in [8, 96, 226]:
		dock.rect(post, 128, 5, 18, "e")
		dock.rect(post, 126, 5, 3, "W")
	dock.outline()
	c.paste(0, 0, dock)

	## Os três herdeiros, pequenos, indo para a beira: o louro, a alta e o vulto.
	var heirs := ArtCanvas.new(W, H)
	for person in [[178, 118, "y", "R"], [196, 116, "K", "N"], [213, 122, "o", "p"]]:
		var x: int = person[0]
		var y: int = person[1]
		heirs.poly([Vector2(x - 4, y + 6), Vector2(x + 4, y + 6), Vector2(x + 7, y + 26), Vector2(x - 7, y + 26)], person[3])
		heirs.ellipse(x + 0.5, y + 2, 4, 5, person[2])
		heirs.rect(x - 4, y + 26, 2, 4, "o")
		heirs.rect(x + 2, y + 26, 2, 4, "o")
	heirs.outline()
	c.paste(0, 0, heirs)

	## De costas, em primeiro plano: quem segura o ovo, com um amigo de cada lado.
	var friends := ArtCanvas.new(W, H)
	friends.poly([Vector2(34, 180), Vector2(40, 134), Vector2(56, 126), Vector2(72, 134), Vector2(78, 180)], "g")
	friends.ellipse(56, 116, 13, 14, "e")
	friends.poly([Vector2(84, 180), Vector2(90, 128), Vector2(112, 116), Vector2(134, 128), Vector2(140, 180)], "N")
	friends.ellipse(112, 104, 14, 15, "o")
	friends.poly([Vector2(146, 180), Vector2(150, 140), Vector2(164, 132), Vector2(178, 140), Vector2(182, 180)], "p")
	friends.ellipse(164, 123, 11, 12, "W")
	friends.outline()
	c.paste(0, 0, friends)

	## O ovo, erguido junto ao ombro de quem está no meio, com o calor em volta.
	for y in range(92, 150):
		for x in range(110, 170):
			var d := Vector2(x - 139, (y - 122) * 0.85).length()
			if d < 24 and d > 15 and (x + y) % 2 == 0:
				c.px(x, y, "Y" if d < 19 else "y")
	var egg := ArtCanvas.new(W, H)
	for y in range(106, 140):
		var t := (y - 123) / 17.0
		var half := int(13.0 * sqrt(maxf(1.0 - t * t, 0.0)) * (1.0 + 0.14 * t))
		egg.rect(139 - half, y, half * 2, 1, "o")
	for y in H:
		for x in W:
			if egg.image.get_pixel(x, y).a == 0.0:
				continue
			egg.image.set_pixel(x, y, Color("#ff00ff") if Vector2(x - 134, y - 117).length() < 13 else Color("#aa00aa"))
	egg.ellipse(134, 115, 2, 4, "h")
	egg.outline()
	c.paste(0, 0, egg)
	var arm := ArtCanvas.new(W, H)
	arm.poly([Vector2(118, 130), Vector2(128, 142), Vector2(152, 136), Vector2(152, 142), Vector2(126, 152), Vector2(108, 138)], "N")
	arm.ellipse(151, 138, 4, 3, "a")
	arm.outline()
	c.paste(0, 0, arm)
	return c
