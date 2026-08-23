class_name IsoCellButton
extends Button

## Botao usado pras celulas da grade isometrica de combate (ver combat.gd).
## Por padrao, o Button de Godot testa clique/hover contra o RETANGULO
## inteiro que envolve o losango (custom_minimum_size). Numa grade iso 2:1
## esses retangulos vizinhos se sobrepoem bastante — so' os proprios losangos
## e' que tileiam sem sobreposicao. Sem esse ajuste, um clique perto da borda
## de uma celula podia cair na area "morta" do retangulo e acabar selecionando
## a celula vizinha por engano (o Button cujo retangulo cobre aquele ponto
## por cima, na ordem dos nos, "ganhava" o evento em vez do losango certo).
##
## half_width/half_height DEVEM ser setados por quem cria o botao (ver
## combat.gd:_build_ui) — sem eles, cai no comportamento padrao (retangulo).
var half_width: float = 0.0
var half_height: float = 0.0

## Callable(event: InputEvent) -> void, setado por quem cria o botao (ver
## combat.gd:_build_ui). Clique/arrasto (mover a unidade OU a camera, zoom)
## passam tudo por aqui em vez do sinal nativo "pressed": uma vez que um
## clique COMECA neste Control, o Godot continua entregando _gui_input pra
## ele mesmo com o mouse fora do proprio losango — exatamente o que um
## arrasto precisa (ver combat.gd:_on_cell_raw_input). Sem chamar super(), o
## processamento nativo de clique do Button fica desligado de proposito (nao
## sobra visual nenhum: todos os estados ja usam StyleBoxEmpty), mas o hover/
## tooltip nativo continua funcionando (nao depende de _gui_input).
var on_raw_input: Callable

func _gui_input(event: InputEvent) -> void:
	if on_raw_input.is_valid():
		on_raw_input.call(event)

func _has_point(point: Vector2) -> bool:
	if half_width <= 0.0 or half_height <= 0.0:
		## Sem half_width/half_height setados: cai no mesmo teste retangular
		## que o Button usaria por padrao (nao da' pra chamar a implementacao
		## nativa via super() — virtual de engine, GDScript nao expõe isso).
		return Rect2(Vector2.ZERO, size).has_point(point)
	var center := Vector2(half_width, half_height)
	var d := point - center
	return absf(d.x) / half_width + absf(d.y) / half_height <= 1.0
