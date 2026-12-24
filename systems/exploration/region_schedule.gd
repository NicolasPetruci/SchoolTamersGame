class_name RegionSchedule
extends RefCounted
## Regras puras do fechamento de região (Story 5.7): só static, sem sinal. "Fechada"
## é calculada pelo dia do calendário e nunca guardada, para o save não ter como
## discordar dele. O único estado é o aviso já visto (CalendarState).

## Quantos dias antes do fechamento a escola avisa, do mais folgado ao mais urgente.
const WARNING_DAYS: Array[int] = [7, 3, 1]


static func is_open(region: RegionMapData, day: int) -> bool:
	return region != null and day <= region.last_open_day


## Dias de visita que restam contando hoje: 1 no último dia, 0 com a região fechada.
static func days_left(region: RegionMapData, day: int) -> int:
	if region == null:
		return 0
	return maxi(0, region.last_open_day - day + 1)


## O aviso que vale hoje: o mais urgente já alcançado (7, 3 ou 1), ou 0 antes da
## janela e depois do fechamento. Quem pulou o dia exato recebe só este.
static func warning_due(region: RegionMapData, day: int) -> int:
	var left := days_left(region, day)
	var due := 0
	if left > 0:
		for limit in WARNING_DAYS:
			if left <= limit:
				due = limit
	return due


## Há aviso de hoje que o jogador ainda não fechou: o salvo é o menor já visto.
static func is_warning_pending(region: RegionMapData, calendar: CalendarState) -> bool:
	if region == null or calendar == null:
		return false
	var due := warning_due(region, calendar.day)
	return due > 0 and (not calendar.region_warnings_seen.has(region.id) or due < int(calendar.region_warnings_seen[region.id]))


## A região com aviso pendente que fecha primeiro; null se nenhuma.
static func pending_warning(regions: Array[RegionMapData], calendar: CalendarState) -> RegionMapData:
	var found: RegionMapData = null
	for region in regions:
		if is_warning_pending(region, calendar) and (found == null or region.last_open_day < found.last_open_day):
			found = region
	return found


## Guarda o aviso visto; só baixa, então os anteriores contam como vistos.
static func mark_warned(calendar: CalendarState, region_id: StringName, level: int) -> void:
	if calendar == null or level <= 0:
		return
	calendar.region_warnings_seen[region_id] = mini(level, int(calendar.region_warnings_seen.get(region_id, level)))


## As regiões abertas em `from_day` e já fechadas em `to_day`.
static func closing_between(regions: Array[RegionMapData], from_day: int, to_day: int) -> Array[RegionMapData]:
	var closing: Array[RegionMapData] = []
	for region in regions:
		if is_open(region, from_day) and not is_open(region, to_day):
			closing.append(region)
	return closing
