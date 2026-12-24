extends Node
## Autoload GameEvents: sinais entre sistemas (game-architecture.md, Event
## System). Nomes no passado, parâmetros tipados, processamento síncrono.
## Story 3.2: o dia e a chocagem. Story 4.2: o autoload Calendar emite o
## day_advanced, o week_started e o period_changed (nessa ordem).

## Um dia passou; `day` é o dia novo (CalendarState.day).
signal day_advanced(day: int)
## Uma semana nova começou (dias 8, 15, 22…; o Dia 1 não conta); `week` é a nova.
signal week_started(week: int)
## O período avançou; `day` e `period` (CalendarState.Period) são os novos.
signal period_changed(day: int, period: int)
## Uma região fechou (Story 5.7): sai uma vez, na virada do dia, logo depois do
## day_advanced, já sem os ninhos colhidos dela.
signal region_closed(region_id: StringName)
## Um ovo chocou e a criatura entrou no time.
signal egg_hatched(egg: EggState, creature: CreatureData)
## O jogador viu o beat da história (Story 4.4) e fechou o diálogo: o id está em
## fired_beats.
signal beat_triggered(beat_id: StringName)
## Um beat entrou na fila de beats a ver (pending_beats), na escola ou fora dela;
## o hub o apresenta e, vendo, ele vira beat_triggered.
signal beat_pending(beat_id: StringName)
## O aluno terminou a aula (Story 4.5); `lesson_id` é a disciplina.
signal lesson_attended(lesson_id: StringName)
## O período da aula passou sem o aluno ir (Story 4.5). Sai antes de qualquer
## outro sinal do tempo daquele passo.
signal lesson_missed(lesson_id: StringName)
## O contador de advertências mudou (Story 4.6); `count` é o total novo. Sai logo
## depois do lesson_missed que o causou, e com 0 quando o ano letivo vira.
signal warnings_changed(count: int)
## A punição começou (a décima advertência); `until_day` é o último dia dela.
signal detention_started(until_day: int)
## A punição acabou e o jogador escolheu a criatura que volta.
signal detention_ended()
## A bolsa mudou (item usado ou gasto fora do combate, Story 4.8); o Caderno aberto
## refaz a página.
signal inventory_changed()
## O saldo de moedas mudou (Story 4.9); `total` é o saldo novo.
signal coins_changed(total: int)
## Uma carta dos pais chegou (Story 4.10): o bilhete ou a do mês.
signal letter_received()
## Um mapa revelou a área (Story 5.1); a região tira a névoa na hora.
signal area_revealed(area_id: StringName)
## Um ovo novo entrou na incubadora vindo de fora da escola (Story 5.3); `source`
## é &"nest" (ninho), &"drop" (fêmea derrotada), &"shop" (barraca, Story 5.5) ou
## &"quest" (recompensa de missão, Story 6.4).
signal egg_found(egg: EggState, source: StringName)
## Uma conversa valeu pontos (Story 6.2); `points` é o saldo novo (pode ser o
## mesmo de antes).
signal friendship_points_changed(npc_id: StringName, points: int)
## A missão de grau foi cumprida (Story 6.3).
signal friendship_level_changed(npc_id: StringName, new_level: int)
## Uma missão mudou de estado (Story 6.4); `state` é QuestState.State.
signal quest_state_changed(quest_id: StringName, state: int)
## O objetivo de uma missão ativa avançou (Story 6.4).
signal quest_progressed(quest_id: StringName)
