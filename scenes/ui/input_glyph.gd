extends TextureRect
## O único componente que mostra glifos (Story 9.8): dado o nome da ação, a
## tecla ou o botão atual do dispositivo em uso. Acompanha o remapeamento e a
## troca de dispositivo no meio. Também põe o glifo num botão (`attach`) e monta
## linhas de texto com glifos (`row`). Entra por preload.

const GlyphArt := preload("res://common/glyph_art.gd")

var action: StringName
## Fixa o esquema (a tela de remapeamento); vazio = o dispositivo em uso.
var fixed_scheme: StringName
## Botão que recebe o glifo como ícone, no lugar deste nó.
var _button: Button


func _init(glyph_action: StringName = &"", scheme: StringName = &"") -> void:
	action = glyph_action
	fixed_scheme = scheme
	stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _enter_tree() -> void:
	if not Controls.glyphs_changed.is_connected(refresh):
		Controls.glyphs_changed.connect(refresh)
	refresh()


func _exit_tree() -> void:
	if Controls.glyphs_changed.is_connected(refresh):
		Controls.glyphs_changed.disconnect(refresh)


## O código desenhado agora ("" = a ação não tem botão neste esquema).
func code() -> String:
	return Controls.primary_code(action, fixed_scheme if fixed_scheme != &"" else Controls.scheme())


func refresh() -> void:
	var current := code()
	var art: Texture2D = null if current == "" else GlyphArt.texture(current, Controls.family())
	if _button != null:
		_button.icon = art
	else:
		texture = art


## O glifo vira o ícone de `button` e o acompanha.
static func attach(button: Button, glyph_action: StringName) -> void:
	var glyph: TextureRect = (load("res://scenes/ui/input_glyph.gd") as GDScript).new(glyph_action)
	glyph._button = button
	glyph.visible = false
	button.add_child(glyph, false, Node.INTERNAL_MODE_BACK)


## Uma linha com textos (String) e glifos (StringName), na ordem dada. `scheme`
## restringe a linha: com ele, ela só aparece nesse esquema.
static func row(parts: Array, variation: StringName = &"") -> HBoxContainer:
	var box := HBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 3)
	fill(box, parts, variation)
	return box


static func fill(box: HBoxContainer, parts: Array, variation: StringName = &"") -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
	var script := load("res://scenes/ui/input_glyph.gd") as GDScript
	for part: Variant in parts:
		if part is StringName:
			box.add_child(script.new(part))
		else:
			var label := Label.new()
			label.text = String(part)
			label.theme_type_variation = variation
			box.add_child(label)


## A linha em texto, com o código de cada glifo entre colchetes (para os testes).
static func row_text(box: Node) -> String:
	var out: PackedStringArray = []
	for child in box.get_children():
		if child is Label:
			out.append((child as Label).text)
		elif child.has_method("code"):
			out.append("[%s]" % child.code())
	return " ".join(out)
