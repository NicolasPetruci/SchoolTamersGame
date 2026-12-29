extends SceneTree
## Grava o ícone do jogo (Story 10.10): o ovo rachado com alguém espiando.
## São dois desenhos à mão (16 e 32 pixels) e os outros tamanhos são ampliações
## inteiras deles, para nenhum pixel borrar na barra de tarefas.
## ATENÇÃO: rodar de novo SOBRESCREVE o PNG e o ICO. Depois:
##   godot --headless --path . -s tools/art/build_icon.gd
##   godot --headless --path . --import

const Canvas := preload("res://tools/art/art_canvas.gd")
const PNG_PATH := "res://assets/icon/icon.png"
const ICO_PATH := "res://assets/icon/icon.ico"

## Quadradinhos de 16: ovo, fresta escura com dois olhos e manchas roxas.
const SMALL := [
	"................",
	"......oooo......",
	".....ohhhho.....",
	"....ohhhUUho....",
	"...ohhhhUUhho...",
	"...ohhhhhhhhTo..",
	"..ohohhohhohhTo.",
	"..ooooooooooooo.",
	"..oppyyppyypppo.",
	"..oppyopppoyppo.",
	"..ooooooooooooo.",
	"..ohTohhohhohTo.",
	"..ohUUhhhhhhTTo.",
	"...ohUhhhhUTTo..",
	"....ooTTTTToo...",
	"......ooooo.....",
]
const SIZES: Array[int] = [16, 32, 48, 64, 128, 256]


func _init() -> void:
	var small := Canvas.new(16, 16)
	small.stamp(0, 0, SMALL)
	var big := _big()
	var blobs: Array[PackedByteArray] = []
	for size in SIZES:
		var source: Image = small.image if size == 16 or size == 48 else big.image
		var image := source.duplicate() as Image
		image.resize(size, size, Image.INTERPOLATE_NEAREST)
		blobs.append(image.save_png_to_buffer())
	DirAccess.make_dir_recursive_absolute(PNG_PATH.get_base_dir())
	var png := FileAccess.open(PNG_PATH, FileAccess.WRITE)
	png.store_buffer(blobs[-1])
	png.close()
	_write_ico(blobs)
	print("gravado ", PNG_PATH, " e ", ICO_PATH)
	quit()


func _big() -> RefCounted:
	var canvas := Canvas.new(32, 32)
	## Casca: sombra embaixo e à direita, luz em cima e à esquerda.
	canvas.ellipse(16.0, 17.0, 12.0, 14.0, "T")
	canvas.ellipse(15.2, 16.0, 11.0, 13.0, "h")
	for spot: Array in [[20.5, 8.5, 2.6, 2.4], [10.0, 25.0, 2.8, 2.2], [22.5, 25.5, 1.8, 1.8], [11.0, 9.0, 1.3, 1.3]]:
		canvas.ellipse(spot[0], spot[1], spot[2], spot[3], "U")
		canvas.ellipse(spot[0] + 0.6, spot[1] + 0.6, spot[2] - 1.2, spot[3] - 1.2, "P")
	## A fresta em zigue-zague, só onde há casca.
	for x in 32:
		var tooth := absi(x % 6 - 3)
		for y in range(12 + tooth, 23 - tooth):
			if canvas.filled(x, y):
				canvas.px(x, y, "p")
		for y: int in [11 + tooth, 23 - tooth]:
			if canvas.filled(x, y):
				canvas.px(x, y, "o")
	for eye_x: int in [10, 19]:
		canvas.rect(eye_x, 15, 4, 4, "y")
		canvas.rect(eye_x + 1, 15, 2, 4, "Y")
		canvas.rect(eye_x + 2, 16, 2, 3, "o")
		canvas.px(eye_x + 2, 16, "h")
	canvas.outline()
	return canvas


## ICO com um PNG por tamanho (aceito pelo Windows desde o Vista).
func _write_ico(blobs: Array[PackedByteArray]) -> void:
	var file := FileAccess.open(ICO_PATH, FileAccess.WRITE)
	file.store_16(0)
	file.store_16(1)
	file.store_16(blobs.size())
	var offset := 6 + 16 * blobs.size()
	for i in blobs.size():
		## 0 quer dizer 256.
		file.store_8(SIZES[i] % 256)
		file.store_8(SIZES[i] % 256)
		file.store_8(0)
		file.store_8(0)
		file.store_16(1)
		file.store_16(32)
		file.store_32(blobs[i].size())
		file.store_32(offset)
		offset += blobs[i].size()
	for blob in blobs:
		file.store_buffer(blob)
	file.close()