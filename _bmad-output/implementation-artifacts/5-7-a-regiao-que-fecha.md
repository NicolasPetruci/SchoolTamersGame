---
baseline_commit: 5324e8d
---

# Story 5.7: A região que fecha

Status: done

## Story

As a jogador,
I want saber que a região vai fechar,
so that eu aproveite o tempo.

## Acceptance Criteria

1. **Data.** Cada região tem o último dia aberto como dado. O litoral fica aberto até o dia 112 (fim do 1º quadrimestre) e fecha na virada para o 113.
2. **Avisos.** Faltando 7, 3 e 1 dias (dias 106, 110 e 112), a escola mostra um aviso, uma vez cada. Quem pula o dia exato vê só o aviso mais urgente.
3. **Calendário.** De 7 dias até o fechamento, a página do Calendário mostra quantos dias faltam; depois, que a região fechou. O dia do fechamento aparece na semana dele.
4. **Fechou.** `GameEvents.region_closed(region_id)` sai uma vez, na virada do dia, com o estado já pronto para quem ouve.
5. **Sem visita.** O cais não leva a uma região fechada e diz o motivo, sem gastar período. Mesmo que a cena seja aberta por outro caminho, não há encontro, ninho nem barraca.
6. **O que é do jogador fica:** criaturas, ovos, itens e equipamento da região continuam com ele.
7. **Save.** Avisos já vistos são salvos sem subir a versão. Save carregado depois da data já abre com a região fechada, sem repetir o sinal.
8. Teclado, controle e mouse, em 640×360 e 1152×648. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. Data e regra da região aberta** (AC: 1, 4, 7)
- [x] **T2. Avisos na escola e no Calendário** (AC: 2, 3, 8)
- [x] **T3. Cais e cena da região** (AC: 5, 6)
- [x] **T4. Fechamento** (AC: 8)

## Dev Notes

### Decisões e suposições

- [ASSUMPTION] Dia 112 = 4 meses de 28 dias (GDD: a ilha avança no fim de cada quadrimestre). A v1.0 termina no fim do 1º mês, então o jogador da v1.0 não chega aqui; a regra fica pronta para a versão completa.
- [ASSUMPTION] "Fechada" é calculada pelo dia, sem estado próprio: não há como o save discordar do calendário.
- [ASSUMPTION] Com o litoral fechado ainda não há outra região. O cais diz que a ilha está em viagem.
- As missões que vão expirar são marcadas no Epic 6, que é onde elas passam a existir. Esta story deixa o sinal e a consulta prontos.
- As provas e o avanço da ilha não são desta story.

### Teste manual (fim do Epic 5)

1. Com o atalho de debug de avançar o dia, chegar aos dias 106, 110, 112 e 113 e conferir avisos, Calendário e cais.

### References

- [Source: epics.md#Story 5.7]; FR45, UX-DR21; [Source: gdd.md] (Avanço da ilha, Ciclo de quadrimestre/região)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Code review pulado a pedido do Project Lead.
- Suíte: 1949 casos, 0 falhas, 0 órfãos (eram 1918). Fumaças OK com o mesmo hash. Nenhum teste antigo mudou.
- Fluxo menu, escola e região conferido por script: carrega no solo, com Caderno, faixa e névoa.
- No Calendário, a marca fica no último dia aberto (112), na semana dele.
- Com a região fechada, o cais diz o motivo direto, sem perguntar se quer sair.
- Conferido em captura a 640×360. O teste manual com os atalhos de debug não foi feito.

### File List

- common/content_db.gd
- common/game_events.gd
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- data/regions/region_1/litoral.tres
- resources/calendar/calendar_state.gd
- resources/region/region_map_data.gd
- scenes/notebook/calendar_page.gd
- scenes/region/region.gd
- scenes/school/school_hub.gd
- systems/calendar/calendar.gd
- systems/exploration/exploration.gd
- systems/exploration/region_schedule.gd
- systems/exploration/region_schedule.gd.uid
- systems/exploration/travel_rules.gd
- systems/save/save_serializer.gd
- tests/scenes/test_calendar_page.gd
- tests/scenes/test_region_closed.gd
- tests/scenes/test_region_closed.gd.uid
- tests/scenes/test_school_hub_region.gd
- tests/scenes/test_school_hub_region.gd.uid
- tests/systems/calendar/test_region_closing.gd
- tests/systems/calendar/test_region_closing.gd.uid
- tests/systems/exploration/test_region_schedule.gd
- tests/systems/exploration/test_region_schedule.gd.uid
- tests/systems/save/test_region_warning_save.gd
- tests/systems/save/test_region_warning_save.gd.uid

### Change Log

- 2026-12-24: Story criada.
- 2026-12-24: T1 a T4 concluídas. Status → done.
