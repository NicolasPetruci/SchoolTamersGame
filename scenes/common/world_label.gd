extends RefCounted
## A placa com o nome em cima de quem está no mapa (Story 9.3): a fonte pixel do
## tema, no tamanho dela e em pixel inteiro (no zoom do mapa, 1 px de mundo = 1
## px da base 640x360). Só static, desenhado no `_draw` de quem chama.

const T := preload("res://resources/ui/ui_tokens.gd")
const FONT := preload("res://resources/ui/fonts/label.tres")


static func rect_for(text: String, top: float) -> Rect2:
	var size := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, T.FONT_LABEL).ceil()
	var width := size.x + 2.0 * T.SPACE_2
	return Rect2(-floorf(width / 2.0), roundf(top), width, size.y + T.SPACE_1)


## Com o meio em x = 0 e o topo em `top`.
static func draw(canvas: CanvasItem, text: String, top: float) -> void:
	var plaque := rect_for(text, top)
	canvas.draw_rect(plaque, T.TEXT_LIGHT)
	canvas.draw_rect(plaque.grow(-0.5), T.NIGHT_900, false, 1.0)
	var baseline := plaque.position.y + 1.0 + roundf(FONT.get_ascent(T.FONT_LABEL))
	canvas.draw_string(FONT, Vector2(plaque.position.x + T.SPACE_2, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, T.FONT_LABEL, T.NIGHT_900)
