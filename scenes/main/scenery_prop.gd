class_name SceneryProp
extends StaticBody2D

const LitReceiver := preload("res://common/lit_receiver.gd")
const ArtLibrary := preload("res://common/art_library.gd")

## Decoracao/obstaculo do overworld. Fica centrado em exatamente 1 celula do
## grid isometrico (position ja vem de IsoGrid.to_world()/main.gd:_grid_to_iso),
## com a colisao sendo um losango BEM menor que a celula inteira — nao um
## retangulo generico, e nao mais o losango do tamanho exato da celula (ver
## COLLISION_SHRINK abaixo pro motivo). So bloqueia o jogador via colisao
## fisica (StaticBody2D) — nao ha grade nem sistema de altura no mapa livre,
## isso e' exclusivo do grid tatico de combate (ver scenes/combat/combat.gd).
enum Kind { PEDRA, ARVORE }

@export var kind: Kind = Kind.PEDRA

## Losangos de celula vizinha colam borda com borda (sem gap nenhum, e' a
## propria matematica da grade iso). Se a colisao do obstaculo ocupasse o
## losango INTEIRO da celula, a capsula de colisao do player (raio ~10, ver
## player.tscn) somada a esse losango sem folga vazava pra celula vizinha —
## bem mais perto das pontas do losango, onde ele fica fino — travando
## passagens que deveriam estar livres do lado do obstaculo. Encolhido a 55%
## do meio-eixo deixa folga real pro player passar colado num obstaculo sem
## prender, mantendo a propria celula do obstaculo bloqueada.
const COLLISION_SHRINK := 0.55
## Onde fica a base do desenho em relação ao meio da célula.
const FOOT := Vector2(0, 8)

func _ready() -> void:
	material = LitReceiver.shared_material()
	var hw := (IsoGrid.TILE_WIDTH / 2.0) * COLLISION_SHRINK
	var hh := (IsoGrid.TILE_HEIGHT / 2.0) * COLLISION_SHRINK
	var collision := CollisionPolygon2D.new()
	collision.polygon = PackedVector2Array([
		Vector2(0, -hh),
		Vector2(hw, 0),
		Vector2(0, hh),
		Vector2(-hw, 0),
	])
	add_child(collision)
	_add_light_occluder()
	queue_redraw()

## Sem isso a luz do addon Lit (ver addons/lit) atravessa pedra/arvore como
## se fossem transparentes — so' o brilho da propria superficie mudava, nada
## ficava de verdade "atras" dela na sombra. LightOccluder2D e' nativo do
## Godot (nao especifico do Lit); o shader de sombra do Lit ja le qualquer
## occluder presente na cena sozinho, so' precisa existir um aqui.
func _add_light_occluder() -> void:
	var occluder := LightOccluder2D.new()
	var polygon := OccluderPolygon2D.new()
	match kind:
		Kind.PEDRA:
			polygon.polygon = _octagon_points(Vector2(0, -6), Vector2(18, 14))
		Kind.ARVORE:
			polygon.polygon = _octagon_points(Vector2(0, -28), Vector2(17, 17))
	occluder.occluder = polygon
	add_child(occluder)

func _octagon_points(center: Vector2, radii: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	var segments := 8
	for i in range(segments):
		var angle := (TAU / segments) * i
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	return points

func art_name() -> StringName:
	return &"litoral_pedra" if kind == Kind.PEDRA else &"litoral_arvore"


## A base do desenho fica dentro da própria célula; só a altura sobe além dela.
func _draw() -> void:
	ArtLibrary.draw_prop(self, ArtLibrary.prop(art_name()), FOOT)
