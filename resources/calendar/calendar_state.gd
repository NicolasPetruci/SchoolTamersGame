class_name CalendarState
extends Resource
## Estado salvo do calendário. Story 3.2: só o número do dia (o mínimo que a
## chocagem pede). A Story 4.2 estende este mesmo estado com períodos e
## semanas, sem migrar o save.

@export var day: int = 1
