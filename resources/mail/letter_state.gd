class_name LetterState
extends Resource
## Uma carta dos pais (Story 4.10, FR53): só dados e ids. O texto não é guardado:
## sai do ui.csv pelo tipo e pelo mês, e assim acompanha o idioma do jogo.

## O bilhete do embarque.
const FAREWELL := &"farewell"
## A carta de fim de mês.
const MONTHLY := &"monthly"

@export var kind: StringName = MONTHLY
## O mês que acabou quando a carta chegou; 0 no bilhete.
@export var month: int = 0
## Moedas que vieram (já creditadas na chegada).
@export var coins: int = 0
## Item que veio junto (já na bolsa) e quantos.
@export var gift_id: StringName = &""
@export var gift_amount: int = 0
@export var read: bool = false
## O que o jogador pediu nesta carta (&"" = nada, ou ainda não respondeu).
@export var request_id: StringName = &""
@export var request_answered: bool = false
