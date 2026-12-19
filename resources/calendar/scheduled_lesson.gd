class_name ScheduledLesson
extends Resource
## Uma aula da grade da semana (Story 4.5): em que (dia, período) cai, qual
## disciplina e se o aluno já foi. `skill_id` vazio = aula de XP; senão, a skill
## que a aula ensina. Fica no CalendarState e vai no save.

enum Status { PENDENTE, ASSISTIDA, PERDIDA }

@export var day: int = 1
## CalendarState.Period.
@export var period: int = CalendarState.Period.MANHA
@export var lesson_id: StringName
@export var skill_id: StringName
@export var status: Status = Status.PENDENTE
## Aula da punição (Story 4.6): vale só o XP da presença, e faltar nela estica a punição.
@export var mandatory: bool = false
