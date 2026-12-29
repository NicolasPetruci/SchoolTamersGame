extends SceneTree
## Grava o brilho de documento de lore (Story 10.6): uma folha com o canto dobrado
## e uma faísca de 4 pontas, para se reconhecer pela forma e não só pela cor.
## ATENÇÃO: rodar de novo SOBRESCREVE o PNG. Depois:
##   godot --headless --path . -s tools/art/build_document_glint.gd
##   godot --headless --path . --import

const Canvas := preload("res://tools/art/art_canvas.gd")
const PATH := "res://assets/art/props/comum_documento.png"

const PAPER := [
	"SSSSSS..",
	"SSSSSSz.",
	"SooooSzz",
	"SSSSSSSS",
	"SooooooS",
	"SSSSSSSS",
	"SooooooS",
	"SSSSSSSS",
	"SooooSSS",
	"SSSSSSSS",
]
const STAR := [
	"..y..",
	"..Y..",
	"yYhYy",
	"..Y..",
	"..y..",
]


func _init() -> void:
	var canvas := Canvas.new(16, 16)
	canvas.stamp(2, 4, PAPER)
	canvas.stamp(10, 1, STAR)
	canvas.outline()
	canvas.save(PATH)
	quit()
