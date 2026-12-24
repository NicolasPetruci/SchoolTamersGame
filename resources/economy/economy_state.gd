class_name EconomyState
extends Resource
## Dinheiro do jogador (Story 4.9). Só o estado; a regra é do autoload `Economy`.

@export var coins: int = 0
## Moedas de mesada já creditadas e ainda não anunciadas pelo hub: salvo, para o
## aviso não se perder se o jogo fechar antes dele.
@export var allowance_notice: int = 0
