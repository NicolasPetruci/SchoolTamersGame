class_name WeekBanner
extends "res://scenes/common/diagonal_banner.gd"
## Banner "NOVA SEMANA" (Story 4.2): o banner diagonal com o número da semana.


## Exige estar na árvore.
func setup(week: int) -> void:
	show_text(tr("CALENDAR.NEW_WEEK"), tr("CALENDAR.WEEK_N").format({"week": week}))
