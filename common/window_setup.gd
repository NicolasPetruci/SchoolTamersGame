extends Node
## Tamanho mínimo da janela (Story 9.1): abaixo da resolução base a escala inteira
## não tem para onde encolher e a UI seria cortada. Não há opção de projeto para
## isso, só o Window em execução.

const T := preload("res://resources/ui/ui_tokens.gd")


func _ready() -> void:
	get_window().min_size = T.BASE_SIZE