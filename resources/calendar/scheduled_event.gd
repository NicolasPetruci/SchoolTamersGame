class_name ScheduledEvent
extends Resource
## O evento da semana na escola (Story 4.5): em que (dia, período) cai e se o
## jogador já respondeu (participou ou deixou passar). Fica no CalendarState.

@export var day: int = 1
## CalendarState.Period.
@export var period: int = CalendarState.Period.MANHA
@export var event_id: StringName
@export var done: bool = false
