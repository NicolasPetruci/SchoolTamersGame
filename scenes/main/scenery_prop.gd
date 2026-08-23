class_name SceneryProp
extends StaticBody2D

## Decoracao/obstaculo do overworld. Ocupa exatamente 1 celula do grid
## isometrico: a colisao e' um losango do mesmo tamanho de
## IsoGrid.TILE_WIDTH/TILE_HEIGHT (identico ao chao desenhado em main.gd),
## centrado na propria position (que ja vem de IsoGrid.to_world()/
## main.gd:_grid_to_iso) — nao um retangulo generico que podia vazar/
## invadir celulas vizinhas de forma inconsistente. So bloqueia o jogador
## via colisao fisica (StaticBody2D) — nao ha grade nem sistema de altura no
## mapa livre, isso e' exclusivo do grid tatico de combate (ver scenes/combat/combat.gd).
enum Kind { PEDRA, ARVORE }

@export var kind: Kind = Kind.PEDRA

func _ready() -> void:
	var hw := IsoGrid.TILE_WIDTH / 2.0
	var hh := IsoGrid.TILE_HEIGHT / 2.0
	var collision := CollisionPolygon2D.new()
	collision.polygon = PackedVector2Array([
		Vector2(0, -hh),
		Vector2(hw, 0),
		Vector2(0, hh),
		Vector2(-hw, 0),
	])
	add_child(collision)
	queue_redraw()

func _draw() -> void:
	match kind:
		Kind.PEDRA:
			_draw_rock()
		Kind.ARVORE:
			_draw_tree()

## A base (sombra) de cada prop fica dentro da largura de 1 celula
## (IsoGrid.TILE_WIDTH = 64) — so a parte de cima (altura do objeto) sobe
## alem do losango do chao, que e' o normal/esperado num visual isometrico
## (o proprio player/monstro tambem "sobe" acima da propria celula).
func _draw_rock() -> void:
	_draw_ellipse(Vector2(0, 4), Vector2(26, 11), Color(0, 0, 0, 0.3))
	_draw_ellipse(Vector2(0, -6), Vector2(20, 16), Color(0.5, 0.5, 0.53))
	_draw_ellipse(Vector2(-6, -12), Vector2(11, 10), Color(0.62, 0.62, 0.65))

func _draw_tree() -> void:
	_draw_ellipse(Vector2(0, 4), Vector2(22, 10), Color(0, 0, 0, 0.3))
	draw_rect(Rect2(-4, -18, 8, 24), Color(0.42, 0.28, 0.15))
	_draw_ellipse(Vector2(0, -30), Vector2(19, 19), Color(0.15, 0.45, 0.2))

func _draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	var segments := 24
	for i in range(segments):
		var angle := (TAU / segments) * i
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
