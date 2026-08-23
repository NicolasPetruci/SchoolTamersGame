@tool
class_name AbilityData
extends Resource

## A unica habilidade especial de efeito de cada criatura (nao dano direto).
##
## MECANICA (o que combat.gd de fato executa): effect/magnitude abaixo, no
## EffectData.EffectType compartilhado (7 tipos: cura, buff/debuff de
## ataque/defesa, atordoar, envenenar).
##
## REFERENCIA (opcional): has_catalog_reference + catalog_effect apontam pra
## um dos ~64 nomes do EffectCatalog ("Son of History" — Guardas/Controles
## de Grupo/Efeitos Especiais), so pra documentar a habilidade com o nome e
## as regras da fonte oficial. A maioria desses nomes AINDA NAO tem mecanica
## propria implementada em combat.gd alem dos 7 tipos acima — ver resumo.
@export var ability_name: String = ""
@export_multiline var description: String = ""
@export var effect: EffectData.EffectType = EffectData.EffectType.BUFF_ATAQUE

## Uso depende do efeito: cura = quantidade de vida; buff/debuff = pontos no
## atributo por N turnos; envenenar = dano por turno. Ignorado se
## use_level_scaling estiver marcado.
@export var magnitude: int = 1

## Sem custo de energia — livre pra usar, limitada apenas a 1 vez por turno como acao.
@export var range_squares: int = 1

## Se true, magnitude e duracao (em turnos) do efeito sao calculadas por
## EffectLevelScaling a partir do nivel de quem usa, em vez do "magnitude"
## fixo acima e da constante global EFFECT_DURATION_TURNS de combat.gd.
@export var use_level_scaling: bool = false

## --- Referencia Son of History (EffectCatalog) — opcional, so documentacao ---
@export var has_catalog_reference: bool = false
@export var catalog_effect: EffectCatalog.Kind = EffectCatalog.Kind.CURA:
	set(value):
		catalog_effect = value
		notify_property_list_changed()

## Definicao completa do catalog_effect selecionado (duracao, CD, teste de
## resistencia) — so leitura, texto de referencia. Ver EffectCatalog.describe().
@export_multiline var catalog_effect_description: String:
	get:
		if not has_catalog_reference:
			return ""
		return EffectCatalog.describe(catalog_effect)
	set(_value):
		pass
