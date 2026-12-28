extends RefCounted
## Peças comuns do chão (Story 9.3): o losango 32x16, os salpicos e as folhas de
## transição. O losango é o mesmo do build_art.gd (encaixa sem fresta).

const Canvas := preload("res://tools/art/art_canvas.gd")
const BuildArt := preload("res://tools/art/build_art.gd")

const W := 32
const H := 16
const VARIANTS := 3

## Bits da transição: o lado da célula em que está o vizinho "de cima".
const NE := 1
const SE := 2
const SW := 4
const NW := 8


static func inside(x: int, y: int) -> bool:
	return x >= 0 and x < W and y >= 0 and y < H and BuildArt.in_diamond(x, y)


## Só dentro do losango (as marcas nunca vazam).
static func dot(canvas: Canvas, ox: int, oy: int, x: int, y: int, key: String) -> void:
	if inside(x, y):
		canvas.px(ox + x, oy + y, key)


## Losango liso.
static func fill(canvas: Canvas, ox: int, oy: int, key: String) -> void:
	for y in H:
		for x in W:
			dot(canvas, ox, oy, x, y, key)


## `count` matrizes `rows` espalhadas pela posição, longe da borda.
static func scatter(canvas: Canvas, ox: int, oy: int, rows: Array, count: int, seed_value: int) -> void:
	var w: int = (rows[0] as String).length()
	var h := rows.size()
	var placed := 0
	var attempt := 0
	while placed < count and attempt < 80:
		var x := 2 + Canvas.noise(attempt, 1, seed_value) % (W - w - 3)
		var y := 1 + Canvas.noise(attempt, 2, seed_value) % (H - h - 1)
		attempt += 1
		if not (inside(x, y) and inside(x + w - 1, y) and inside(x, y + h - 1) and inside(x + w - 1, y + h - 1)):
			continue
		for j in h:
			for i in w:
				if rows[j][i] != ".":
					dot(canvas, ox, oy, x + i, y + j, rows[j][i])
		placed += 1


## Quão perto da aresta `bit` o pixel está: 0 na borda, 1 no meio do losango.
static func edge_distance(x: int, y: int, bit: int) -> float:
	var dx := (x + 0.5 - W / 2.0) / (W / 2.0)
	var dy := (y + 0.5 - H / 2.0) / (H / 2.0)
	match bit:
		NE:
			return 1.0 - (dx - dy)
		SE:
			return 1.0 - (dx + dy)
		SW:
			return 1.0 - (-dx + dy)
	return 1.0 - (-dx - dy)


## Folha de transição: 16 colunas (uma por combinação de lados), cada uma com a
## franja do vizinho avançando sobre a célula. `bands` é [[largura, cor], ...]
## da borda para dentro; `jitter` deixa a beirada irregular.
static func fringe(bands: Array, jitter: float, seed_value: int) -> Canvas:
	var canvas := Canvas.new(W * 16, H)
	for mask in range(1, 16):
		for y in H:
			for x in W:
				if not inside(x, y):
					continue
				var best := 10.0
				for bit: int in [NE, SE, SW, NW]:
					if mask & bit:
						best = minf(best, edge_distance(x, y, bit))
				## Ruído em blocos de 2x1, para a beirada não virar serrilha.
				var wobble := (float(Canvas.noise(x / 2, y, seed_value) % 100) / 100.0 - 0.5) * jitter
				var limit := 0.0
				for band: Array in bands:
					limit += float(band[0])
					if best + wobble < limit:
						canvas.px(mask * W + x, y, band[1])
						break
	return canvas
