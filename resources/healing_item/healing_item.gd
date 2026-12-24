class_name HealingItemData
extends ItemData

## Recurso que o item recupera (Story 4.9). Novo valor sempre no fim.
enum Target { VIDA, VIGOR, ENERGIA }

## Efeito aplicado ao usar o item (tipicamente uma Guarda de Cura).
@export var effect: EffectData = EffectData.new()
## Só vale para o efeito CURA. VIDA é o padrão: os itens antigos não mudam.
@export var target := Target.VIDA
