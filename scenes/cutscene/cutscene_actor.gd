extends Node2D
## O boneco de uma cena (Story 10.1): criado e removido pela própria cena, sem
## tocar nos NPCs nem no aluno do mapa. A posição dele é a do palco.

const ArtLibrary := preload("res://common/art_library.gd")
const PersonSprite := preload("res://scenes/common/person_sprite.gd")
const T := preload("res://resources/ui/ui_tokens.gd")

var id: StringName
var idle: Texture2D
## Sem folha de andar, o parado serve, com um passinho.
var walk: Texture2D
var face := "right"
var moving := false
## Marca quem está falando: a forma (seta) aponta, sem depender de cor.
var speaking := false:
	set(value):
		speaking = value
		queue_redraw()

var _time := 0.0


func advance(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var texture := walk if moving and walk != null else idle
	if texture == null:
		return
	var state := ArtLibrary.WALK if moving and walk != null else ArtLibrary.IDLE
	var row := ArtLibrary.ROW_BACK if face == "back" and texture.get_height() > ArtLibrary.FRAME else ArtLibrary.ROW_FRONT
	var bob := Vector2(0, -2) if moving and walk == null and int(_time * 8.0) % 2 == 0 else Vector2.ZERO
	PersonSprite.draw(self, texture, ArtLibrary.frame_at(texture, _time, state), row, face == "left", bob)
	if speaking:
		var tip := Vector2(0, -30 - (2 if int(_time * 2.0) % 2 == 0 else 0))
		var arrow := PackedVector2Array([tip, tip + Vector2(-5, -7), tip + Vector2(5, -7)])
		draw_colored_polygon(arrow, T.STAR_GOLD)
		arrow.append(tip)
		draw_polyline(arrow, T.INK, 1.0)
