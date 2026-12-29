extends RefCounted
## Uma pessoa em pixel art no mapa (Story 9.4): a sombra e o quadro, com os pés
## onde os do aluno ficam. NPCs, moradores e acompanhante desenham por aqui. Só
## static.

const ArtLibrary := preload("res://common/art_library.gd")
const NpcFigure := preload("res://scenes/common/npc_figure.gd")

const FEET := Vector2(0, 6)
## Topo da placa com o nome: o sprite é mais baixo que o boneco por código.
const PLAQUE_TOP := -46.0


static func draw(canvas: CanvasItem, texture: Texture2D, frame: int, row: int = 0, flip: bool = false, offset: Vector2 = Vector2.ZERO) -> void:
	NpcFigure.draw_ellipse(canvas, offset + Vector2(0, 4), Vector2(14, 6), Color(0, 0, 0, 0.35))
	ArtLibrary.draw(canvas, texture, frame, row, flip, offset + FEET)
