---
baseline_commit: 207b027
---

# Story 4.5: Aulas sorteadas e progressão do aluno

Status: done

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a jogador,
I want ter aulas que me ensinem e me façam subir de nível,
so that a escola faça o aluno.

## Acceptance Criteria

1. **Grade da semana (FR34).** Ao começar uma semana, o `ScheduleGenerator` sorteia 4 aulas em 4 dias diferentes: 1 luta de treino (tarde) e 3 quizzes (manhã). Nenhuma cai num (dia, período) de beat com `blocks_period` ainda não visto, nem no Dia 1, nem no passado. Com o mesmo RNG, a grade é a mesma. A semana 1 e um save antigo no meio da semana também ganham grade, com as aulas que couberem no que falta da semana.
2. **Disciplinas (FR35).** As 20 Áreas do Conhecimento são dados em `data/lessons/<id>.tres` (`LessonData`), carregadas e validadas pelo `ContentDB`. A disciplina de quiz não se repete até todas terem passado, fora a aula de skill.
3. **Comparecer.** Nas "Salas" do hub o jogador vê as aulas da semana (dia, período, disciplina, XP ou skill, situação). Havendo aula agora, pode assistir. A atividade segue o [lesson-activities-spec.md](../planning-artifacts/lesson-activities-spec.md). No fim, o resultado aparece, a aula fica "assistida" e 1 período passa.
4. **Aula de XP.** Quiz: 10 + 10 por acerto. Treino: 40 vencendo, 10 não vencendo.
5. **Aula de skill.** Enquanto o aluno não conhecer todas as skills, 1 das 4 aulas ensina uma que ele não tem, na disciplina dela. A skill só é aprendida com 3 de 3 (quiz) ou vitória (treino). Não dá XP.
6. **Nível do aluno (FR36).** O XP total leva do nível 1 ao 15 (`student_xp_curve_factor` × N × (N − 1)). Cada nível rola 1d4 pontos (`StudentProgression.level_up`) e soma Vida, Vigor e energia máximos. Com pontos pendentes, a tela de distribuição abre (com a sugestão da classe) e só fecha ao confirmar. No nível 15 o XP para.
7. **Luta de treino.** O combate abre por cima do hub. Time e aluno entram e saem curados, as criaturas não ganham XP e perder não manda o aluno ao dormitório.
8. **Aula perdida.** Quando o período de uma aula passa sem o aluno ir, ela fica "perdida" e `GameEvents.lesson_missed` é emitido. A advertência é da 4.6.
9. **Evento da semana.** 1 por semana. Quando chega o período dele e o aluno está no hub, um diálogo oferece participar. Se coincide com uma aula, o jogador escolhe entre o evento e a aula. Participar dá o item e gasta 1 período (e a aula é perdida).
10. **Passar o tempo.** No dormitório, "Descansar" cura tudo e avança 1 período (não aparece à noite), e "Dormir" cura tudo e vai para a manhã seguinte.
11. **Cura do aluno.** Descansar, dormir e desmaiar curam também Vida, Vigor e energia do aluno (hoje nada os recupera; GDD M1: recuperação completa só na escola).
12. **Dia de aula.** `TravelRules.has_class_today` passa a ler a grade: em dia de aula a volta da região gasta 1 período em vez de 2.
13. **Faixa.** As 4 bolinhas da cota mostram assistida (cheia), perdida (com X) e pendente (vazia).
14. **Save.** XP do aluno, grade, disciplinas já vistas e evento vão no save como chaves opcionais, sem subir o `save_version`. Save antigo: XP no piso do nível.
15. Testes gdUnit4 das regras, do save, do conteúdo e dos fluxos do hub. Suíte inteira verde e fumaças com o hash `6dbc93124bba5bb80fe9ffd2192308f3`.

## Tasks / Subtasks

Cada tarefa começa pelo teste vermelho, com a falha no Debug Log.

- [x] **T1. Progressão do aluno** (AC: 6, 11)
  - [x] `StudentData`: `@export var current_xp: int = 0` (XP total acumulado).
  - [x] `BalanceConfig` (grupo Aluno): `student_xp_curve_factor = 30`, `student_vida_per_level = 2`, `student_vigor_per_level = 1`, `student_energy_per_level = 1`.
  - [x] `StudentProgression`: `xp_for_level(level, config)`; `add_xp(student, amount, rng, config) -> Dictionary` `{levels, points}`, que sobe quantos níveis o XP pagar; `restore(student)` enche os 3 recursos; `floor_xp(student)`. `level_up` soma os máximos dos recursos (e o valor atual junto). No nível máximo o XP fica no piso dele.
  - [x] `Exploration.faint` e o descanso do dormitório chamam `restore`. Nulo não quebra.
  - [x] Testes: 60 → Nv 2; 360 → Nv 4; um ganho que sobe 2 níveis rola 2 vezes; teto 15; recursos crescem; `restore`; XP ≤ 0 não faz nada.

- [x] **T2. Conteúdo das aulas e eventos** (AC: 2, 9)
  - [x] `resources/lesson/lesson_data.gd` (`LessonData`): `id`, `group` (enum das 5 áreas), `activity` (enum `QUIZ`, `TREINO`), `name_key`, `teacher_key`, `skill_id`. Chaves das perguntas pelo id: `LESSON.<ID>.Q1` e respostas `LESSON.<ID>.Q1_A` (certa), `_B`, `_C`, até `Q3`.
  - [x] `resources/lesson/school_event_data.gd` (`SchoolEventData`): `id`, `title_key`, `text_key`, `item_id`, `item_amount`.
  - [x] 20 arquivos em `data/lessons/` e 2 em `data/school_events/`. Textos no `ui.csv`, exatamente como no spec; reimportar.
  - [x] `ContentDB`: `lesson`, `has_lesson`, `lesson_ids`, `lessons` e o mesmo para `school_event`. Validador: id igual ao arquivo, enums válidos, chaves não vazias, `skill_id` existente e ensinada por uma disciplina só, item existente, quantidade ≥ 1.
  - [x] Testes: 20 disciplinas (4 por grupo, 2 de treino); as 4 skills têm disciplina; toda chave de pergunta e resposta tem tradução; fixtures inválidas são acusadas.

- [x] **T3. Grade e regras da aula** (AC: 1, 2, 4, 5, 8, 12)
  - [x] `resources/calendar/scheduled_lesson.gd` (`ScheduledLesson`): `day`, `period`, `lesson_id`, `skill_id` (vazio = XP), `status` (enum `PENDENTE`, `ASSISTIDA`, `PERDIDA`).
  - [x] `resources/calendar/scheduled_event.gd` (`ScheduledEvent`): `day`, `period`, `event_id`, `done`.
  - [x] `CalendarState`: `schedule_week` (0 = sem grade), `lessons: Array[ScheduledLesson]`, `seen_disciplines: Array[StringName]`, `week_event: ScheduledEvent` (pode ser nulo).
  - [x] `systems/calendar/schedule_generator.gd` (puro, RNG recebido): escolhe as disciplinas (skill, treino, quizzes) e encaixa nos dias com retrocesso (backtracking), para nunca falhar havendo encaixe. Se não couberem 4, gera as que couberem com `Log.warn`. Evento: `school_event_lesson_chance = 0.5` (BalanceConfig) de cair sobre uma aula; senão, em manhã ou tarde livre e não bloqueada.
  - [x] Períodos bloqueados: `StoryRules.blocked_slots(beats, calendar)`, com `day_of` (respeita o reagendamento) e sem os beats já vistos.
  - [x] `systems/lessons/lesson_service.gd` (static): `ensure_schedule(data, rng)` (só gera se `schedule_week` não é a semana atual), `current_lesson(calendar)`, `mark_missed(calendar)`, `complete(data, lesson, correct, won, rng) -> Dictionary` (`xp`, `levels`, `skill_id`, `learned`) e `quiz(lesson, rng)` (perguntas e respostas embaralhadas).
  - [x] `Calendar.advance_period`: antes de andar, marca como perdida a aula do período atual; ao virar a semana, gera a grade **antes** dos sinais. `GameEvents`: `lesson_missed(lesson_id)` e `lesson_attended(lesson_id)`. `lesson_missed` sai antes do `day_advanced`; a ordem dos sinais existentes não muda.
  - [x] `TravelRules.has_class_today`: há aula hoje na grade, em qualquer situação.
  - [x] Testes: 4 dias distintos, 1 treino à tarde e 3 quizzes de manhã em 200 seeds; beat bloqueando; semana quase toda bloqueada; Dia 1 livre; meio da semana; mesma seed, mesma grade; disciplinas sem repetição; sem skill a aprender, tudo é XP; skill já conhecida na hora vira aula de XP; aula perdida uma vez só; `return_steps` 1 e 2.

- [x] **T4. Save** (AC: 14)
  - [x] `SaveSerializer`: `student.current_xp`; em `calendar`: `schedule_week`, `lessons`, `seen_disciplines`, `week_event`. Aula de disciplina, dia ou período inválido sai com aviso. Skill desconhecida vira aula de XP. Sem `current_xp` → piso do nível. Nível acima de 15 → 15.
  - [x] Testes de ida e volta, save antigo e lixo no JSON. Linha da 4.5 no `deferred-work.md`.

- [x] **T5. Telas do quiz e da subida de nível** (AC: 3, 6)
  - [x] `scenes/lessons/quiz_ui.gd` (CanvasLayer 12): disciplina e professor, "Pergunta 1 de 3", 3 respostas, certo/errado com a resposta certa (texto e símbolo, não só cor), "Continuar". Sinal `finished(correct: int)`. `ui_cancel` não sai da prova.
  - [x] `scenes/student/student_level_up_ui.gd` (CanvasLayer 12): nível novo, pontos, 8 atributos com − e +, "Sugestão da classe" e "Confirmar" (só com a distribuição válida). Usa `suggested_distribution`, `validate_distribution` e `spend_points`. `ui_cancel` não fecha.
  - [x] As duas cumprem o guia de foco e "tela por cima de outra" do `project-context.md` (grupo `blocks_player_movement`, fundo STOP, anel de foco, teclas no `_input`, devolver foco).
  - [x] Testes: foco inicial, anel, acerto e erro, resultado 0 a 3, confirmar travado até gastar os pontos, teclas por `push_input`.

- [x] **T6. Luta de treino no hub** (AC: 7)
  - [x] `combat.gd`: `var grants_creature_xp := true`; em `false`, `_apply_victory_xp` não dá XP. Nada mais muda no combate.
  - [x] Hub: montar como o `main.gd._on_wild_monster_bumped` (`student`, `finished`, `OverworldUi.enter_combat/exit_combat`, avatar parado, bolsa e diálogos fechados). Ao sair, reaplicar a luz do hub (como `_restore_overworld_ambient`). Inimigo: `CreatureFactory` com espécie de `wild_species_pool` e nível da 1ª criatura do time.
  - [x] Curar antes e depois. Aplicar o resultado só **depois** de o combate sair da árvore: até lá o repertório está travado e a skill nova não entraria nas ativas.
  - [x] Vitória = `combat.outcome == VITORIA`; fuga e derrota não chamam `faint`.
  - [x] Testes: XP das criaturas igual antes e depois; cura; derrota mantém o dia; repertório com a skill nova ativa.

- [x] **T7. Hub, dormitório, eventos e faixa** (AC: 3, 8, 9, 10, 11, 13)
  - [x] `_ready` do hub chama `LessonService.ensure_schedule` antes da faixa.
  - [x] "Salas" (`&"classrooms"`): lista da semana num `ChoiceDialog`, com "Assistir" quando há aula agora. Fluxo num nó próprio, `scenes/school/lesson_flow.gd`, para o `school_hub.gd` não inchar: atividade → resultado → subida de nível → `Calendar.advance_period`.
  - [x] Ao chegar no hub com pontos pendentes, abre a tela de distribuição.
  - [x] Evento: aparece depois dos beats, uma vez. Com aula: "Ir ao evento", "Ir à aula", "Nenhum dos dois". Sem aula: "Participar", "Deixar passar". Qualquer resposta marca `done`; cancelar equivale à última opção. Recusar não gasta período e a aula continua nas Salas.
  - [x] Dormitório: Descansar (cura e avança 1 período), Dormir, Salvar, Cancelar, despachados por id de opção, não por índice (o "Descansar" some à noite, quando seria igual a Dormir). Atualizar o texto `DORM.RESTED` e os testes da 4.3 que esperam o relógio parado.
  - [x] Faixa: bolinhas pela grade, atualizadas por `lesson_attended`, `lesson_missed`, `week_started` e `period_changed`. O `_on_game_events_period_changed` monta um `CalendarState` vazio: não pode apagar as bolinhas.
  - [x] Testes com o hub na árvore: assistir ponta a ponta; escolha entre evento e aula; beat antes do evento; dormitório de dia e à noite; nada abre durante viagem, diálogo ou luta.

- [x] **T8. Fechamento** (AC: 15)
  - [x] Suíte inteira verde, 0 órfãos; fumaças com o mesmo hash; `school_hub.tscn` e `main.tscn` com `--quit-after 300` sem `SCRIPT ERROR`.
  - [x] LF, `.uid` versionados, nenhum Tab no meio de linha. File List, Completion Notes e `deferred-work.md` (minigame; esquecer skill no limite de 10).

### Review Findings

Revisão de 2026-12-09 (Blind Hunter, Edge Case Hunter, Acceptance Auditor). 9 achados descartados.

- [x] [Review][Decision] Nível do inimigo no treino — **Decidido e corrigido: segue a criatura mais forte do time.** Segue só a 1ª criatura, mas o time inteiro luta: uma Nv 1 na frente e duas fortes atrás garantem 40 de XP ou a skill. E, com a 1ª no Nv 1, o inimigo sai no Nv 2, porque o pool não tem modelo menor. [scenes/school/lesson_flow.gd:173]
- [x] [Review][Patch] Evento e beat abrem por baixo do banner de semana nova, já aceitando Enter e Esc; o aviso de "Dormi bem" some em vez de esperar o banner [scenes/school/school_hub.gd:426]
- [x] [Review][Patch] Save com a grade da semana vazia ou toda descartada não gera outra: semana sem aula [systems/save/save_serializer.gd:72]
- [x] [Review][Patch] Aula de período passado que carrega como pendente nunca vira perdida [systems/save/save_serializer.gd:426]
- [x] [Review][Patch] No nível 15 (ou sem aluno) a tela diz "Ganhei 40 de XP" sem ganhar [systems/lessons/lesson_service.gd:131]
- [x] [Review][Patch] Evento com item inexistente gasta o período sem entregar nada nem avisar [scenes/school/lesson_flow.gd:312]
- [x] [Review][Patch] Load que refaz os recursos do aluno esquece o crescimento por nível [systems/progression/student_progression.gd:166]
- [x] [Review][Patch] O ciclo de disciplinas recomeça antes de as últimas inéditas caberem na semana (AC 2) [systems/calendar/schedule_generator.gd:136]
- [x] [Review][Patch] Faixa desenha bolinhas pendentes de aulas que não existem em semana com menos de 4 [scenes/hud/calendar_strip.gd:73]
- [x] [Review][Patch] A recompensa do evento abre dentro do `chosen`, sem `call_deferred` [scenes/school/lesson_flow.gd:319]
- [x] [Review][Patch] Testes que faltam ou não provam o que dizem: nível do inimigo; hub gerando a grade; beat bloqueando a grade pelo `ensure_schedule`; fuga do treino; nada abre durante a luta e bolsa fechada; fixtures de enum e de chaves do evento; números do quiz contra os dados reais; textos com `tr()` no lugar de literais [tests/scenes/test_lesson_flow.gd:398]
- [x] [Review][Patch] Registro: `.uid` fora da File List e execução das duas cenas não anotada [Dev Agent Record]
- [x] [Review][Defer] Beat com `blocks_period` reagendado no meio da semana cai em cima de aula ou evento já sorteado [systems/story/story_director.gd:87] — adiado: `resolve_beat` ainda não tem chamador no jogo

## Dev Notes

### Decisões do Project Lead (2026-12-09)

- Quiz e luta de treino agora; minigame adiado.
- Dormitório: "Descansar" gasta 1 período. Pedido depois do teste manual no jogo (2026-12-09); substitui a opção "Esperar" e a decisão da 4.3 de descansar sem gastar tempo.
- Cerca de 3 níveis no 1º mês.
- Aulas de skill ensinam as skills das outras classes.

### Suposições a confirmar

- Curva 30 × N × (N − 1), XP das aulas e +2/+1/+1 de recursos por nível.
- 1 evento por semana, metade em cima de aula, com item como recompensa (amizade e moedas ainda não existem).
- 1 treino por semana; Dia 1 sem aula; criaturas sem XP no treino.
- Textos das 54 perguntas.

### Estado atual do código

- `systems/progression/student_progression.gd`: `level_up` e `spend_points` existem e ninguém chama no jogo. `apply_class_resources` repõe os recursos **base**: não usar para curar, porque apagaria o crescimento por nível. `ensure_resources` só age com recurso zerado.
- `systems/calendar/calendar.gd`: `day_advanced` → `week_started` → `period_changed`. `week_started` não sai na semana 1; por isso o hub também chama `ensure_schedule`.
- `systems/exploration/exploration.gd`: `come_back` calcula `return_steps` uma vez, antes de andar. Manter: o dia que vale é o da saída.
- `scenes/school/school_hub.gd`: `_open_dorm` e `_on_dorm_dialog_chosen` usam índice; `_show_next_beat` mostra as guardas que o evento deve repetir; `_finish_arrival` é o fim da chegada. O diálogo que fecha ainda está na árvore no `chosen`: abrir o próximo com `call_deferred`.
- `StudentData.learn_skill`: com o repertório travado, entra só nas conhecidas. Recusa a 11ª; com 4 skills no jogo isso não acontece.
- `Dice.shuffle` usa o RNG do **combate**. Para a grade e o quiz, embaralhar com o RNG recebido (no jogo, `Dice.world`).
- Multiplayer vai direto para a região, sem hub: nada desta story aparece lá.

### Arquitetura e padrões

- `LessonData` em `resources/lesson/`, `ScheduleGenerator` em `systems/calendar/`, telas em `scenes/lessons/`. [Source: game-architecture.md#Project Structure]
- O gerador exclui períodos com `blocks_period`. [Source: game-architecture.md#P2]
- Serviços sem estado próprio (D3); `systems/` não importa `scenes/`.
- Números no `BalanceConfig`. Só dados reais.

### Desvios previstos

- Minigame: adiado por decisão.
- Esquecer skill no limite de 10: só faz sentido quando houver mais de 10 skills.
- Skill por 15 pontos de Provação: Epic 7.
- Advertência, cota e aviso antes de faltar: 4.6. Grade no Caderno: 4.8.

### Teste manual (lista do fim do Epic 4)

1. Jogo novo: ver a grade nas Salas; Dia 1 sem aula.
2. Dormir até uma aula de manhã e fazer o quiz errando uma pergunta: XP parcial, bolinha cheia, vira tarde.
3. Aula de skill com tudo certo: a skill aparece no repertório.
4. Luta de treino: vencer, perder e fugir. Conferir luz e faixa ao voltar ao hub.
5. Subir de nível e distribuir os pontos só com o controle.
6. Evento em cima de aula: testar as duas escolhas.
7. Explorar num dia de aula e num dia sem aula: a volta gasta 1 e 2 períodos.
8. Gastar Mana ou Vigor numa luta e descansar: volta cheio e passa 1 período.
9. Salvar e carregar no meio da semana: mesma grade e mesmo XP.

### Project Context Rules

- GDScript tipado, Tab, UTF-8, LF; `##` em pt-BR com o porquê; handlers `_on_<emissor>_<evento>`.
- UI em código, textos por `tr()`, testes com literais pt-BR e locale fixado e restaurado.
- Classes usadas por cena entram por `preload`.
- Implementação por `dev-simples`, depois `dev-medio`; o Opus planeja e revisa.
- Branch `feat/4-5-aulas-progressao` (do `main`, com a 4.4). Commit e PR só a pedido.
- Comandos: os mesmos da [4.4](4-4-agendador-de-beats-da-historia.md).

### Previous Story Intelligence (4.4)

- Diálogo aberto dentro da emissão de `period_changed` roda antes dos outros ouvintes: abrir no fim do quadro.
- Conectar sinal com guarda `is_connected`; testes sem espera em tempo real.
- Serviço que escuta sinal precisa conferir se o calendário é o do jogador.
- Os agentes deixaram Tab no meio de linha e quebra de linha dentro de string: conferir a cada entrega.
- Testes restauram `GameState.player`, `at_school`, `travel_arrival`, `pending_week_banner` e `StoryDirector.beats_override = null`.

### References

- [Source: epics.md#Story 4.5]; FR34, FR35, FR36
- [Source: lesson-activities-spec.md] (atividades, perguntas, valores)
- [Source: gdd.md#M4], #Calendário, #M1 (recuperação só na escola)
- [Source: narrative-design.md#Os 20 professores]
- [Source: EXPERIENCE.md] tela "Aula"

## Dev Agent Record

### Agent Model Used

Opus 5.5 (plano e revisão); `dev-simples` (T1, T2, T4 e o conserto do painel do quiz); `dev-medio` (T3, T5, T6, T7).

### Debug Log References

Falhas vermelhas antes do código:

- T1: `Static function "xp_for_level()" not found` (e `add_xp`, `floor_xp`, `restore`).
- T2: `LessonData` e `ContentDB.lessons` inexistentes (erro de parse).
- T3: `Could not find type "ScheduledLesson"`; `LessonService` e `ScheduleGenerator` não declarados.
- T4: 12 falhas e 8 erros em `tests/systems/save`.
- T5: `Could not find type "QuizUi"`. A tela de nível não teve falha vermelha registrada à parte.
- T6/T7: `Invalid access to property or key 'grants_creature_xp'` e `'_lesson_flow'`; `Static function "quota_marks()" not found`; 2 falhas no dormitório.
- Conserto do quiz: `Expecting 220.0 in range between 192.0 <> 196.0` (altura que não encolhia na pergunta seguinte). O esticão até a janela não se reproduz em headless; foi conferido na janela, antes e depois.

Suíte: 1060 → 1074 (T1) → 1086 (T2) → 1152 (T3) → 1169 (T4) → 1217 (T5) → 1258 (T6/T7) → 1260 → 1290 (revisão), 0 falhas e 0 órfãos. `school_hub.tscn` e `main.tscn` com `--quit-after 300`: 0 `SCRIPT ERROR`. `run_smokes.ps1` OK, com o hash `6dbc93124bba5bb80fe9ffd2192308f3`.

### Completion Notes List

- AC 1 a 15 atendidos. Fora de escopo: ver "Desvios previstos".
- O inimigo do treino tem o nível da criatura mais forte do time (decisão da revisão; substitui "nível da 1ª criatura" do AC 7, da T6 e do spec). Ele não desce abaixo do menor modelo do pool: um time todo Nv 1 enfrenta um Nv 2.
- A faixa mostra uma bolinha por aula da grade: menos de 4 em semana incompleta.
- O `Log.warn` de grade incompleta só sai na segunda de manhã; no meio da semana faltar vaga é normal.
- Nada recuperava Vigor e energia do aluno no jogo: `StudentProgression.restore` passou a fazer isso no descanso, no sono e no desmaio.
- "Descansar" gasta 1 período (pedido do usuário depois de testar no jogo); não existe "Esperar".
- Numa janela de verdade, uma cena temporária percorreu Salas → quiz → nível → treino → evento → dormitório. Ela mostrou que o painel do quiz esticava até a altura da janela depois da resposta (o texto novo era medido antes de ter largura); corrigido. O teste só pega a parte que se reproduz em headless.
- O fim da luta de treino foi forçado na cena e nos testes. Falta jogar uma luta inteira à mão, e testar mouse e controle: fica na lista do teste manual do fim do Epic 4.
- Skill não aprendida por repertório cheio mostraria "Ainda não foi dessa vez". Não acontece com as 4 skills atuais; está no `deferred-work.md`.

### File List

Novos:

- `_bmad-output/planning-artifacts/lesson-activities-spec.md`
- `data/lessons/*.tres` (20 disciplinas)
- `data/school_events/feira_da_cantina.tres`
- `data/school_events/ronda_do_observatorio.tres`
- `resources/calendar/scheduled_event.gd`
- `resources/calendar/scheduled_lesson.gd`
- `resources/lesson/lesson_data.gd`
- `resources/lesson/school_event_data.gd`
- `scenes/lessons/quiz_ui.gd`
- `scenes/school/lesson_flow.gd`
- `scenes/student/student_level_up_ui.gd`
- `systems/calendar/schedule_generator.gd`
- `systems/lessons/lesson_service.gd`
- `tests/common/test_content_lessons.gd`
- `tests/fixtures/content/lessons_bad/chaves_vazias.tres`
- `tests/fixtures/content/lessons_bad/id_trocado.tres`
- `tests/fixtures/content/lessons_bad/skill_inexistente.tres`
- `tests/fixtures/content/lessons_bad/skill_repetida_a.tres`
- `tests/fixtures/content/lessons_bad/skill_repetida_b.tres`
- `tests/fixtures/content/school_events_bad/id_trocado.tres`
- `tests/fixtures/content/school_events_bad/item_inexistente.tres`
- `tests/fixtures/content/school_events_bad/quantidade_zero.tres`
- `tests/scenes/test_lesson_flow.gd`
- `tests/scenes/test_quiz_ui.gd`
- `tests/scenes/test_student_level_up_ui.gd`
- `tests/systems/calendar/test_calendar_lessons.gd`
- `tests/systems/calendar/test_schedule_generator.gd`
- `tests/systems/lessons/test_lesson_service.gd`
- `tests/fixtures/content/lessons_bad/atividade_invalida.tres`
- `tests/fixtures/content/lessons_bad/grupo_invalido.tres`
- `tests/fixtures/content/school_events_bad/texto_vazio.tres`
- `tests/fixtures/content/school_events_bad/titulo_vazio.tres`
- Os 16 `.gd.uid` dos scripts novos

Modificados:

- `_bmad-output/implementation-artifacts/deferred-work.md`
- `_bmad-output/implementation-artifacts/sprint-status.yaml`
- `common/content_db.gd`
- `common/game_events.gd`
- `data/localization/ui.csv`
- `data/localization/ui.pt_BR.translation`
- `resources/balance/balance_config.gd`
- `resources/calendar/calendar_state.gd`
- `resources/student/student_data.gd`
- `scenes/combat/combat.gd`
- `scenes/hud/calendar_strip.gd`
- `scenes/school/school_hub.gd`
- `systems/calendar/calendar.gd`
- `systems/exploration/exploration.gd`
- `systems/exploration/travel_rules.gd`
- `systems/progression/student_progression.gd`
- `systems/save/save_serializer.gd`
- `systems/story/story_director.gd`
- `systems/story/story_rules.gd`
- `tests/scenes/combat/test_combat_victory_xp.gd`
- `tests/scenes/test_calendar_strip.gd`
- `tests/scenes/test_school_hub.gd`
- `tests/scenes/test_school_hub_flow.gd`
- `tests/systems/exploration/test_exploration.gd`
- `tests/systems/exploration/test_travel_rules.gd`
- `tests/systems/progression/test_student_progression.gd`
- `tests/systems/save/test_save_serializer.gd`
- `tests/systems/story/test_story_director.gd`
- `tests/systems/story/test_story_rules.gd`

### Change Log

- 2026-12-09: Story criada. Status → ready-for-dev.
- 2026-12-09: Implementada (T1 a T8). Status → review.
- 2026-12-09: Revisão de código: 1 decisão e 11 correções aplicadas, 1 item adiado. Corrigido também o ciclo de disciplinas parado pela aula de skill repetida. Status → done.
