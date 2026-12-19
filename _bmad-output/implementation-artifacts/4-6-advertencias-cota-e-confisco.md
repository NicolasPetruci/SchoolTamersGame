---
baseline_commit: 5546f6b
---

# Story 4.6: Advertências, cota e confisco

Status: done

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a jogador,
I want consequências por faltar,
so that a rotina pese.

## Acceptance Criteria

1. **Falta (FR37).** Cada aula que vira "perdida" soma 1 advertência, seja qual for o motivo (descanso, sono, exploração, evento, desmaio).
2. **Cota de atividades não-aula (FR37).** `WarningService.add_quota_warning` soma 2 e tem teste. Nada no jogo a chama ainda: não existe atividade obrigatória que não seja aula.
3. **Ano letivo (FR37).** O contador zera quando começa outro ano letivo (12 meses de 28 dias).
4. **Aviso antes de faltar (UX-DR21).** Descansar, dormir e sair para a região perguntam antes, se o tempo que vai passar engolir uma aula pendente. O texto diz qual aula, quanto custa e o total. A opção com foco inicial é a de voltar. O evento da semana em cima de aula mostra o mesmo custo no texto.
5. **Contador (UX-DR21).** A faixa mostra "Advertências: N/10" quando N > 0, com uma cor até 4, outra de 5 a 7 e outra de 8 em diante. Ao chegar no hub com advertências novas, um diálogo diz quantas vieram e o total.
6. **Dez advertências (FR38).** Na décima, o time e o estábulo inteiros são recolhidos na hora, e os 10 dias seguintes viram aula obrigatória. O hub explica isso uma vez.
7. **Dias de punição (FR38).** O cais recusa a saída. Há 1 quiz obrigatório por dia, de manhã (à tarde, se um beat bloqueia a manhã), e nenhum evento da semana. O resto da escola funciona, e a história segue.
8. **Falta na punição.** Não soma advertência: estica a punição em 1 dia, com a aula desse dia.
9. **Fim da punição (FR38).** Na manhã seguinte ao último dia, o jogador escolhe 1 criatura, que volta curada para o time. As demais ficam confiscadas, e o contador volta a zero. A tela é obrigatória e pede confirmação.
10. **Confiscadas.** Ficam salvas em lista própria, fora do time e do estábulo. O estábulo mostra quantas são e o preço (10 pontos de Provação cada). O resgate é da Story 7.2.
11. **Ovos.** Continuam contando os dias. Chocar fica bloqueado, com aviso, da décima advertência até a escolha.
12. **Save.** Tudo vai no save como chaves opcionais, sem subir o `save_version`. Save antigo: 0 advertências, sem punição.
13. Testes gdUnit4 das regras, do save e dos fluxos do hub. Suíte inteira verde e fumaças com o hash `6dbc93124bba5bb80fe9ffd2192308f3`.

## Tasks / Subtasks

Cada tarefa começa pelo teste vermelho, com a falha no Debug Log.

- [x] **T1. Estado e regras das advertências** (AC: 1, 2, 3, 6, 8, 9)
  - [x] `CalendarState`: `warnings: int`, `warnings_seen: int` (quantas o hub já contou ao jogador), `detention_until: int` (último dia da punição; 0 = nenhuma), `detention_announced: bool`.
  - [x] `InventoryData`: `seized_creatures: Array[CreatureData]`.
  - [x] `BalanceConfig` (grupo novo "Advertências"): `warnings_per_absence = 1`, `warnings_per_quota = 2`, `warnings_limit = 10`, `warnings_notice_low = 5`, `warnings_notice_high = 8`, `detention_days = 10`, `seized_creature_trial_points = 10`.
  - [x] `CalendarRules`: `MONTHS_PER_SCHOOL_YEAR = 12` e `school_year_of(day)`.
  - [x] `systems/calendar/warning_service.gd` (`WarningService`, só static, sem nó e sem avançar o tempo):
    - `on_lesson_missed(data, lesson)`: aula obrigatória estica a punição; as outras somam `warnings_per_absence`.
    - `add_quota_warning(data)`.
    - `is_detained(calendar)`: `detention_until > 0` e `day <= detention_until`.
    - `must_choose_creature(calendar)`: `detention_until > 0` e `day > detention_until`.
    - `is_punished(calendar)`: um dos dois (`detention_until > 0`). É a guarda do cais e da chocadeira.
    - `choose_creature(data, creature) -> bool`: cura, põe no time, zera `warnings`, `warnings_seen`, `detention_until` e `detention_announced`.
    - `reset_school_year(calendar, old_day)`: zera `warnings` e `warnings_seen` se o ano mudou e não há punição em curso.
  - [x] Na décima: `detention_until = day + detention_days`; time e estábulo passam para `seized_creatures`, nesta ordem, junto das que já estavam lá; as aulas PENDENTES e o evento não respondido da semana saem da grade; entram as obrigatórias.
  - [x] Advertência durante a punição não soma nem começa outra.
  - [x] Testes: 1 por falta; 2 por cota; 9 + 2 começa uma punição só; recolhe time e estábulo; falta obrigatória estica; escolha; ano letivo; `data` nulo não quebra.

- [x] **T2. Grade da punição e ligação com o tempo** (AC: 1, 6, 7, 8)
  - [x] `ScheduledLesson.mandatory: bool = false`.
  - [x] `ScheduleGenerator.generate_mandatory(calendar, disciplines, first_day, last_day, blocked, rng)`: 1 quiz de XP por dia, manhã ou (manhã bloqueada) tarde; sem vaga, o dia fica sem aula. Usa o ciclo de disciplinas da 4.5 (`seen_disciplines`) e não repete na semana.
  - [x] `LessonService.ensure_schedule`: semana que começa com punição em curso recebe só as obrigatórias, até `detention_until`, e nenhum evento. A semana em que a punição acaba não ganha outras aulas.
  - [x] `LessonService.complete`: aula obrigatória dá só `lesson_xp_attend`, sem bônus por acerto. Sem isso a punição renderia mais XP que a rotina.
  - [x] `Calendar.advance_period`: depois do `mark_missed`, chama `WarningService.on_lesson_missed` e só então emite `lesson_missed`; depois de andar, `reset_school_year`. A ordem dos sinais existentes não muda.
  - [x] `GameEvents`: `warnings_changed(count: int)`, `detention_started(until_day: int)`, `detention_ended()`. Saem com o estado já pronto: os dois primeiros logo depois de `lesson_missed`.
  - [x] `LessonService.lessons_at_risk(calendar, steps) -> Array[ScheduledLesson]`: as pendentes do período atual e dos `steps - 1` seguintes.
  - [x] Testes: 10 dias com 1 quiz cada em 100 seeds, atravessando 2 viradas de semana; beat bloqueando a manhã; falta no domingo estica para a segunda; dormir várias noites seguidas; `advance_to_next_day` que engole 2 aulas; ordem dos sinais; XP fixo.

- [x] **T3. Save** (AC: 12)
  - [x] `SaveSerializer`: `calendar.warnings`, `warnings_seen`, `detention_until`, `detention_announced`; `mandatory` na aula; `inventory.seized_creatures`.
  - [x] Sanear: `warnings` de 0 a 9 sem punição e até 10 com ela; `warnings_seen` ≤ `warnings`; `detention_until` de 0 a `day + detention_days`.
  - [x] Punição vencida e nenhuma criatura recolhida: limpa a punição em vez de abrir uma escolha sem opções.
  - [x] `SaveService._import_legacy_if_needed` não muda (o `.tres` antigo não tem confiscadas).
  - [x] Testes de ida e volta no meio da punição, save antigo e lixo. Linha da 4.6 no `deferred-work.md`.

- [x] **T4. Viagem, estábulo e chocadeira** (AC: 7, 10, 11)
  - [x] `TravelRules.ERR_DETAINED` e `Exploration.leave`: recusa com `is_punished`, antes das outras checagens. Texto no hub com os dias que faltam.
  - [x] `incubator_ui.gd`: com `is_punished`, o passo de chocar mostra "Os ovos ficam quietos até a punição acabar." e não abre o nome. Alugar, colocar e usar adorno continuam.
  - [x] `stable_ui.gd`: linha "Confiscadas: N (10 pontos de Provação cada)" quando houver e, com o time vazio, "As criaturas estão com a escola.". Time e estábulo vazios não podem quebrar foco nem botões.
  - [x] Testes dos três, com o foco da tela vazia.

- [x] **T5. Escolha da criatura** (AC: 9)
  - [x] `scenes/school/creature_choice_ui.gd` (`CreatureChoiceUi`, CanvasLayer 12): lista rolável com nome, espécie e nível; escolher pede confirmação ("Fico com {name}. As outras {n} ficam confiscadas."), com "Voltar". Sinal `chosen(creature)`. `ui_cancel` volta da confirmação, mas não fecha a tela.
  - [x] Seguir `quiz_ui.gd`: foco, anel, STOP, grupo `blocks_player_movement`, teclas no `_input`, altura remedida quando o layout muda.
  - [x] Testes: 1 e 12 criaturas, voltar, confirmar uma vez só, teclado por `push_input`.

- [x] **T6. Hub e faixa** (AC: 4, 5, 6, 7, 9)
  - [x] Aviso antes de faltar, com `lessons_at_risk`: descansar = 1 passo; dormir = até a manhã; cais = `TravelRules.return_steps`. Só pergunta se houver aula em risco. "Voltar" vem primeiro e tem o foco; a outra é "Faltar mesmo assim". Na punição o custo é "mais 1 dia de punição".
  - [x] `LessonFlow.start_event`: com aula no mesmo período, acrescentar "Se eu for, falto à aula: 1 advertência ({n} de 10).".
  - [x] Avisos ao chegar ou quando o tempo passa, na ordem: punição começou (se não anunciada) → advertências novas (`warnings > warnings_seen`) → escolha da criatura → o que já existe (pontos, beats, evento). Um por vez, com a guarda `_overlay_blocked`, e marcando como visto só ao fechar.
  - [x] Com a escolha pendente, nenhum lugar abre antes dela.
  - [x] `calendar_strip.gd`: etiqueta própria abaixo das moedas, com o mesmo fundo. Cores da DESIGN.md: `text-light` até 4, `vigor` (#e8a33d) de 5 a 7, `health-low` (#e0574f) de 8 em diante, com "!" no texto a partir de 8 (nunca só cor). Nada de `serpent-red`: é do vilão. Atualiza em `warnings_changed`, `detention_ended` e no refresh.
  - [x] Bolinhas: até 7 na semana de punição (`QUOTA_DOTS` passa a ser o limite dos dias da semana). Conferir que cabem no painel.
  - [x] "Salas": aula obrigatória aparece como "obrigatória" no lugar de "XP".
  - [x] Testes com o hub na árvore: aviso em cada um dos 3 caminhos e sem aula em risco; voltar não gasta tempo; décima por sono e por volta da região; um aviso só por punição; escolha antes do beat e do evento; cais fechado; faixa em 4, 5, 8.

- [x] **T7. Fechamento** (AC: 13)
  - [x] Suíte inteira verde, 0 órfãos; fumaças com o mesmo hash; `school_hub.tscn` e `main.tscn` com `--quit-after 300` sem `SCRIPT ERROR`.
  - [x] Percorrer punição → fim → escolha numa janela de verdade e olhar as telas.
  - [x] LF, `.uid` versionados, nenhum Tab no meio de linha. File List, Completion Notes e `deferred-work.md` (resgate na 7.2; primeira atividade obrigatória que não é aula).

### Review Findings

- [x] [Review][Patch] Aviso "voltou comigo" e aviso antes de faltar abrem adiados sem `_overlay_blocked`: podem empilhar sobre beat/evento ou abrir sob o banner. Passar os dois pela fila do hub [scenes/school/school_hub.gd:_open_detention_ended_notice, _open_skip_warning]
- [x] [Review][Patch] Resultado de `WarningService.choose_creature` ignorado: com false, o hub ainda diz "voltou comigo" [scenes/school/school_hub.gd:_on_creature_choice_chosen]
- [x] [Review][Patch] Custo no aviso exagera quando a décima chega no meio do tempo pulado (9 + 2 aulas diz "Custa 2"); limitar a `limit - warnings` [scenes/school/lesson_flow.gd:absence_cost]
- [x] [Review][Patch] Aviso antes de faltar pode abrir com texto vazio (custo 0 em aula comum): seguir sem diálogo [scenes/school/lesson_flow.gd:skip_warning_text, school_hub.gd:_request_skip_warning]
- [x] [Review][Patch] Evento em cima de aula não avisa o confisco quando a falta seria a décima (desvio declarado, agora corrigido) [scenes/school/lesson_flow.gd:start_event]
- [x] [Review][Patch] "Dormi bem. Todos estão recuperados." aparece logo antes do confisco quando a décima vem do sono/descanso: omitir o aviso do dormitório quando a punição acabou de começar [scenes/school/school_hub.gd:_do_dorm_rest, _do_dorm_sleep]
- [x] [Review][Patch] Desmaio que leva à décima confisca as criaturas caídas: curar antes de o tempo passar [systems/exploration/exploration.gd:faint]
- [x] [Review][Patch] Aula obrigatória some quando as disciplinas de quiz da semana se esgotam: repetir uma em vez de deixar o dia sem aula [systems/calendar/schedule_generator.gd:generate_mandatory]
- [x] [Review][Patch] Cais e anúncio dizem "até o dia {day}" (dia do mês, ambíguo na virada do mês; T4 pedia os dias que faltam): usar os dias restantes [school_hub.gd:_open_detained_notice, _show_detention_started; ui.csv]
- [x] [Review][Patch] Cenas usam `WarningService`/`CreatureChoiceUi` pelo class_name global; a regra do projeto pede preload nas cenas [incubator_ui.gd, lesson_flow.gd, school_hub.gd, stable_ui.gd]
- [x] [Review][Patch] Falta teste do `player.gd`: load/viagem com time vazio não dá criatura inicial [tests/scenes]
- [x] [Review][Patch] Teste das 7 bolinhas só confere o retângulo do Control, não onde as bolinhas são desenhadas [tests/scenes/test_calendar_strip.gd]
- [x] [Review][Defer] Viagem noturna no último dia da semana, sem aula no dia, volta na tarde de segunda e perde a aula da manhã sem aviso: a grade da semana nova ainda não existe na saída [systems/lessons/lesson_service.gd:lessons_at_risk] — deferred, a volta em 2 passos é da 4.3 e a grade só é gerada na virada
- [x] [Review][Defer] Load limita `detention_until` pelo `detention_days` atual: um patch de balanço que diminua os dias encurta punição em curso [systems/save/save_serializer.gd] — deferred, só importa se o número mudar

## Dev Notes

### Decisões do Project Lead (2026-12-09)

- Cota não-aula: regra pronta e testada, sem uso por enquanto.
- Os 10 dias são jogados, um a um, com o cais fechado.
- Falta na punição soma 1 dia, sem advertência nova.
- Cumprida a punição, o contador volta a zero.

### Suposições a confirmar

- A punição começa no dia seguinte ao da décima advertência; o recolhimento e o cais fechado valem na hora.
- Aula obrigatória dá só os 10 de XP da presença.
- Sem aula de skill, treino ou evento durante a punição. O treino não funcionaria: não há time.
- Desmaiar na região e perder uma aula da tarde conta como falta. Não há como avisar antes.
- Numa segunda punição, a escolha inclui as confiscadas antigas: continua sendo 1 criatura só.
- Ovos não são recolhidos. Só não chocam até a punição acabar.
- Ano letivo de 12 meses: 3 quadrimestres de 4 meses.

### Estado atual do código

- `systems/calendar/calendar.gd`: `advance_period` marca a perdida, emite `lesson_missed`, anda, gera a grade na virada e emite `day_advanced` → `week_started` → `period_changed`. `advance_to_next_day` repete isso em laço: a punição pode começar no meio dele.
- `systems/lessons/lesson_service.gd`: `ensure_schedule` só gera se `schedule_week` não é a semana atual. Por isso a décima advertência precisa trocar as aulas da semana corrente na hora.
- `systems/calendar/schedule_generator.gd`: o ciclo de disciplinas (`new_cycle`, `_cycle_complete` e a exceção da aula de skill) foi corrigido duas vezes na 4.5. Reusar, não reescrever.
- `systems/exploration/travel_rules.gd`: `has_class_today` conta qualquer aula do dia, então a volta gasta 1 passo. O aviso do cais usa o mesmo `return_steps`.
- `scenes/school/school_hub.gd`: `_dorm_options` por id; `_pending_notice_key` guarda **um** aviso do dormitório e o `_process` tenta de novo. Os avisos novos vêm antes dele. `_finish_arrival` abre pontos, beats e evento.
- `scenes/school/lesson_flow.gd`: `open_classrooms` e `start_event` montam os textos.
- `systems/eggs/hatchery.gd`: `hatch` chama `Stable.receive`, que poria a criatura no time vazio. Daí o bloqueio na tela.
- `systems/eggs/stable.gd`: `heal_all` não alcança as recolhidas; `choose_creature` cura a escolhida.
- `scenes/player/player.gd`: time vazio só ganha a criatura inicial no jogo novo, não no load nem na viagem. Manter assim, com teste: senão carregar o save furaria o confisco.
- `SaveService.slot_info` já aceita time vazio.
- Multiplayer vai direto para a região, sem hub: nada desta story aparece lá. O coop usa criaturas fixas e não depende do time.

### Arquitetura e padrões

- Serviço em `systems/calendar/`, sem estado próprio (D3). `systems/` não importa `scenes/`. [Source: game-architecture.md#Project Structure, linha "Calendário e aulas"]
- Advertências no `BalanceConfig`. [Source: game-architecture.md, linha 381]
- Não usar "disciplina" para advertência: no código já é a matéria da aula.

### Desvios previstos

- Resgate por pontos de Provação: 7.2. Aqui só a lista, o preço e o texto.
- Contador na aba Calendário do Caderno: 4.8. Por enquanto fica na faixa.

### Teste manual (lista do fim do Epic 4)

1. Dormir com aula no dia seguinte e com aula hoje: o aviso só aparece no segundo caso.
2. Faltar até 5 e até 8 advertências: cor do contador.
3. Chegar a 10 dormindo e, em outro save, voltando da região.
4. Punição: cais fechado, aula toda manhã, ovo pronto que não choca, faltar uma vez e ver o dia a mais.
5. Salvar e carregar no meio da punição.
6. Escolher a criatura só com o controle e só com o mouse, com a lista cheia.

### Project Context Rules

- GDScript tipado, Tab, UTF-8, LF; `##` em pt-BR com o porquê; handlers `_on_<emissor>_<evento>`.
- UI em código, textos por `tr()` e `ui.csv` na voz do caderno (1ª pessoa, curta). Testes com literais pt-BR, locale fixado e restaurado.
- Classes usadas por cena entram por `preload`. RNG recebido ou `Dice.world`; só dados reais.
- Implementação por `dev-simples`, depois `dev-medio`; o Opus planeja e revisa.
- Branch `feat/4-6-advertencias-cota`, criada da `feat/4-5-aulas-progressao` (PR 12 ainda aberto). O PR desta story só abre depois do merge dele, contra o `main`. Commit e PR só a pedido.
- Comandos: os mesmos da [4.4](4-4-agendador-de-beats-da-historia.md).

### Previous Story Intelligence (4.5)

- Teste verde não viu o painel do quiz esticado até a altura da tela: texto com quebra medido antes de ter largura. Olhar toda tela nova numa janela de verdade.
- Diálogo novo com banner de semana na tela abre por baixo dele. Usar `_overlay_blocked`.
- O diálogo que fecha ainda está na árvore dentro do `chosen`: abrir o próximo com `call_deferred`.
- Testes do hub neutralizam a grade no `before_test`, senão aula ou evento sorteado aparece no meio.
- Em `test_lesson_flow.gd` o hub nasce com a chegada `SCHOOL_DOCK`: com `NONE` o `player.gd` troca o `GameState.player`.
- Teste que só confere a existência não prova o valor: o nível do inimigo passou assim.

### References

- [Source: epics.md#Story 4.6]; FR37, FR38; #Story 7.2 (resgate)
- [Source: gdd.md#Advertências], #Calendário, suposição A8
- [Source: EXPERIENCE.md#State Patterns] aviso e cores; DESIGN.md (paleta)

## Dev Agent Record

### Agent Model Used

Claude Opus 5.5 (planejamento e revisão); dev-medio (sonnet) em T1/T2 e T5/T6; dev-simples (haiku) em T3/T4.

### Debug Log References

- T1/T2: vermelho por classe ausente (`Identifier "WarningService" not declared`), em scratchpad/red.txt. Os testes vieram antes, mas o código foi escrito antes de rodar o vermelho.
- T3/T4: save 66 casos com 2 erros e 13 falhas; exploração com `Cannot find member "ERR_DETAINED"`; cenas com 2 erros e 7 falhas (scratchpad/red_t3.txt, red_t4_*.txt).
- T5/T6: sem registro do vermelho. O agente parou no limite de uso e, ao voltar, encontrou testes e código já escritos e verdes.
- Suíte final: 1413 casos, 0 falhas, 0 órfãos (eram 1290). Fumaças OK com o hash `6dbc93124bba5bb80fe9ffd2192308f3`. `school_hub.tscn` e `main.tscn` com `--quit-after 300` sem erro.
- Janela de verdade: lista com 12 criaturas cabe na tela, confirmação, aviso de fim e faixa em 5 (laranja) e 8/10 (vermelho-claro com "!"). Capturas em scratchpad/v_*.png.

### Completion Notes List

- `WarningService` (static, sem nó) soma advertências, começa, estica e encerra a punição. As regras devolvem o que mudou, e o `announce` emite os sinais. `detention_ended` sai de `choose_creature` e de `finish_without_choice`.
- Na décima, o time e o estábulo vão para `seized_creatures`, as pendentes e o evento saem da grade e entram as obrigatórias (1 quiz por dia, manhã ou tarde). A aula obrigatória paga só a presença.
- Hub: fila única `_advance_queue` (dormitório → punição → advertências novas → escolha → pontos → beat → evento). Aviso antes de faltar em descansar, dormir e cais, com "Voltar" primeiro e revalidação ao confirmar. Lugares, bolsa e debug bloqueados com a escolha pendente.
- Desvio: "Dormi bem" vem antes do aviso da punição, porque responde à ação do jogador.
- Desvio: o texto do evento com aula não avisa o confisco quando seria a décima.
- Faixa: "Advertências: N/10" abaixo das moedas, cor muda em 5 e em 8, "!" a partir de 8, nunca `serpent-red`. Até 7 bolinhas na semana.
- `Exploration.leave_error` (pura) serve ao cais antes do aviso de falta.
- `Stable.heal(creature)` público para curar a escolhida.
- Clique de mouse real na lista não é testado: o headless não faz picking. Testado só o STOP e o `pressed`.

- Revisão (2026-12-18): 12 correções aplicadas. Avisos de falta e de fim da punição passam pela fila do hub. O custo do aviso é limitado ao que falta para 10, e o evento avisa o confisco. O aviso do dormitório some quando a punição acaba de começar. O desmaio cura antes de o tempo passar. A aula obrigatória repete disciplina em vez de sumir. Os textos mostram os dias que faltam (`detention_days_left`). As cenas usam preload. Novos testes do `player.gd` e das bolinhas. Suíte: 1434 casos, 0 falhas; fumaças OK.

### File List

- common/game_events.gd
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- resources/balance/balance_config.gd
- resources/calendar/calendar_state.gd
- resources/calendar/scheduled_lesson.gd
- resources/inventory/inventory.gd
- scenes/hud/calendar_strip.gd
- scenes/incubator/incubator_ui.gd
- scenes/school/creature_choice_ui.gd (novo, com .uid)
- scenes/school/lesson_flow.gd
- scenes/school/school_hub.gd
- scenes/stable/stable_ui.gd
- systems/calendar/calendar.gd
- systems/calendar/calendar_rules.gd
- systems/calendar/schedule_generator.gd
- systems/calendar/warning_service.gd (novo, com .uid)
- systems/eggs/stable.gd
- systems/exploration/exploration.gd
- systems/exploration/travel_rules.gd
- systems/lessons/lesson_service.gd
- systems/save/save_serializer.gd
- tests/scenes/test_calendar_strip.gd
- tests/scenes/test_creature_choice_ui.gd (novo, com .uid)
- tests/scenes/test_incubator_ui.gd
- tests/scenes/test_lesson_flow.gd
- tests/scenes/test_school_hub_flow.gd
- tests/scenes/test_school_hub_warnings.gd (novo, com .uid)
- tests/scenes/test_player_seized_team.gd (novo, com .uid; revisão)
- tests/scenes/test_stable_ui.gd
- tests/systems/calendar/test_calendar_rules.gd
- tests/systems/calendar/test_schedule_mandatory.gd (novo, com .uid)
- tests/systems/calendar/test_warning_service.gd (novo, com .uid)
- tests/systems/exploration/test_exploration.gd
- tests/systems/exploration/test_travel_rules.gd
- tests/systems/save/test_save_serializer.gd
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml

### Change Log

- 2026-12-09: Story criada. Status → ready-for-dev.
- 2026-12-09: T1–T4 implementadas e revisadas. Status → in-progress.
- 2026-12-10: T5–T7 concluídas, revisadas e validadas (1413 testes verdes, fumaças OK, conferência visual em janela real). Status → review.
- 2026-12-18: Code review: 12 correções aplicadas, 2 adiadas. Status → done.
