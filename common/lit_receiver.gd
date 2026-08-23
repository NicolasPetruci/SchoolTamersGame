extends RefCounted

## Sem class_name de proposito: os cinco lugares que usam isso (main.gd,
## player.gd, wild_monster.gd, scenery_prop.gd, combat.gd) fazem
## "const LitReceiver := preload(...)" em vez de depender do identificador
## global — o cache global de class_name do Godot pode demorar a pegar um
## script novo mesmo depois de reabrir o editor, e preload() nao depende dele.

## Material do addon Lit (res://addons/lit) pra fazer um CanvasItem de cor
## solida (Polygon2D, draw_colored_polygon) responder a luz/ambiente sem
## precisar de textura — o shader "fast" le a cor ja desenhada em COLOR.rgb
## (ver addons/lit/shaders/receiver/include/lit_fragment.gdshaderinc).
## Uma unica instancia compartilhada basta: nenhum dos nossos receptores usa
## occluders/self-shadow, entao nao ha estado por-no pra divergir.
static var _shared: ShaderMaterial = null

static func shared_material() -> ShaderMaterial:
	if _shared == null:
		_shared = ShaderMaterial.new()
		_shared.shader = load("res://addons/lit/shaders/receiver/lit_receiver_fast.gdshader")
	return _shared
