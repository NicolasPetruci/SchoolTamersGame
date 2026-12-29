extends RefCounted
## O componente único do ícone de objeto (Story 9.6). Bolsa, lojas, equipamento,
## recompensas, incubadora, ovos e combate pedem o desenho e o põem na tela por
## aqui, para o mesmo objeto ter sempre a mesma figura. O desenho vem de
## assets/art/items/<id>.png; sem ele, do campo `icon` do item; sem os dois, do
## desenho de reserva, sem erro (item novo aparece antes de ganhar arte).
## Entra por preload (sem class_name), como o ArtLibrary.

const ArtLibrary := preload("res://common/art_library.gd")

## Lado do desenho em pixels da interface (1x). Só se amplia por inteiro.
const SIZE := 24
const RESERVE := &"reserva"
const COINS := &"moedas"
const INCUBATOR := &"incubadora"


static func of(item: ItemData) -> Texture2D:
	if item == null:
		return ArtLibrary.item_art(RESERVE)
	var art := ArtLibrary.item_art(item.id) if item.id != &"" else null
	if art != null:
		return art
	return item.icon if item.icon != null else ArtLibrary.item_art(RESERVE)


## Pelo id (item ou adorno); id de outra versão do jogo mostra a reserva.
static func of_id(id: StringName) -> Texture2D:
	return of(ContentDB.item(id) if ContentDB.has_item(id) else null)


## O ovo da espécie; espécie sem casca própria usa o ovo liso.
static func egg(species_id: StringName) -> Texture2D:
	var art := ArtLibrary.item_art(StringName("ovo_" + String(species_id)))
	return art if art != null else ArtLibrary.item_art(&"ovo")


static func coins() -> Texture2D:
	return ArtLibrary.item_art(COINS)


static func incubator() -> Texture2D:
	return ArtLibrary.item_art(INCUBATOR)


## Os desenhos de vários ids (prêmios); o id pode vir como texto de um Dictionary.
static func of_ids(ids: Array) -> Array[Texture2D]:
	var result: Array[Texture2D] = []
	for id: Variant in ids:
		result.append(of_id(StringName(id)))
	return result


## Põe o desenho num botão de lista (à esquerda do texto, no tamanho real).
static func apply(button: Button, texture: Texture2D) -> void:
	button.icon = texture
	button.add_theme_constant_override("icon_max_width", SIZE)


## O desenho solto, ampliado por `scale` sem suavizar; não pega o mouse.
static func rect(texture: Texture2D, scale: int = 1) -> TextureRect:
	var result := TextureRect.new()
	result.texture = texture
	result.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	result.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	result.custom_minimum_size = Vector2(SIZE, SIZE) * scale
	result.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result