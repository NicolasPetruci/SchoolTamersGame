extends Node2D
## O que fica por cima de quem está no mapa e não pode escurecer (Story 9.10):
## placas com nome, balões e marcas de missão. É um filho sem o material do Lit,
## que se redesenha junto com o dono.

var painter: Callable


## `paint` é `func(canvas: CanvasItem)`.
static func attach(owner_item: CanvasItem, paint: Callable) -> Node2D:
	var overlay := new()
	overlay.painter = paint
	owner_item.draw.connect(overlay.queue_redraw)
	owner_item.add_child(overlay)
	return overlay


func _draw() -> void:
	if painter.is_valid():
		painter.call(self)
