class_name EffectLevelScaling
extends RefCounted

## Escala de forca padrao pra Guardas/Efeitos aplicados por uma tecnica que
## NAO especifica manualmente magnitude/duracao — so referencia o efeito do
## EffectCatalog genericamente (ver AbilityData.use_level_scaling).
##
## DECISAO DE DESIGN (a fonte do Notion nao trazia valores numericos por
## faixa — isso e' uma proposta minha, sujeita a revisao): uso as MESMAS
## faixas de nivel que ja existem pro ganho de pontos de atributo
## (CreatureData.ATTRIBUTE_BONUS_LEVELS = [5,10,15,20,25,30]), crescendo a
## magnitude e a duracao em turnos de forma moderada a cada faixa. CD nao e'
## usado hoje em combat.gd (o sistema de acerto atual usa 1d20+atributo vs
## Classe de Esquiva, nao um CD fixo por efeito), entao guardo um valor de
## referencia so pra quando/se isso for implementado.
const BAND_THRESHOLDS := [5, 10, 15, 20, 25, 30]

## Um valor por faixa: [label, magnitude_multiplier, duration_turns, cd_reference]
const BANDS := [
	{"label": "Nivel 1-5 (fraca)", "magnitude_multiplier": 1.0, "duration_turns": 2, "cd_reference": 10},
	{"label": "Nivel 6-10", "magnitude_multiplier": 1.25, "duration_turns": 3, "cd_reference": 12},
	{"label": "Nivel 11-15", "magnitude_multiplier": 1.5, "duration_turns": 3, "cd_reference": 14},
	{"label": "Nivel 16-20", "magnitude_multiplier": 1.75, "duration_turns": 4, "cd_reference": 16},
	{"label": "Nivel 21-25", "magnitude_multiplier": 2.0, "duration_turns": 4, "cd_reference": 18},
	{"label": "Nivel 26-30 (forte)", "magnitude_multiplier": 2.25, "duration_turns": 5, "cd_reference": 20},
]

## Nivel 1-5 = faixa 0, 6-10 = faixa 1, ... 26-30 = faixa 5.
static func band_index_for_level(level: int) -> int:
	for i in BAND_THRESHOLDS.size():
		if level <= BAND_THRESHOLDS[i]:
			return i
	return BANDS.size() - 1

static func band_for_level(level: int) -> Dictionary:
	return BANDS[band_index_for_level(level)]

static func scale_magnitude(base_magnitude: int, level: int) -> int:
	var band := band_for_level(level)
	return maxi(1, int(round(base_magnitude * float(band["magnitude_multiplier"]))))

static func scale_duration_turns(level: int) -> int:
	return band_for_level(level)["duration_turns"]

static func label_for_level(level: int) -> String:
	return band_for_level(level)["label"]
