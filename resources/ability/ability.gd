class_name AbilityData
extends Resource

## A unica habilidade especial de efeito de cada criatura (nao dano direto).
## Usa o mesmo EffectType da lista de efeitos compartilhada (ver EffectData).
@export var ability_name: String = ""
@export_multiline var description: String = ""
@export var effect: EffectData.EffectType = EffectData.EffectType.BUFF_ATAQUE

## Uso depende do efeito: cura = quantidade de vida; buff/debuff = pontos no atributo
## por 3 turnos; envenenar = dano por turno.
@export var magnitude: int = 1

## Sem custo de energia — livre pra usar, limitada apenas a 1 vez por turno como acao.
@export var range_squares: int = 1
