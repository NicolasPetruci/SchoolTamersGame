---
baseline_commit: 59d5dd2
---

# Story 7.3: Tentativa obrigatória e repetição semanal

Status: done

## Story

As a jogador,
I want poder tentar de novo,
so that eu não perca a maestria por um dado ruim.

## Acceptance Criteria

1. **Beat:** existe o `StoryBeatData` `provacao` (semana 3), que o Epic 10 reaproveita na história do mês. Não cai em cima de aula.
2. **Obrigatória:** ao ver o beat, o aluno vai à Vila Allegria e a primeira tentativa começa, sem opção de recusar. A história segue com vitória, derrota ou fuga.
3. **Sem condição de lutar** (nenhuma criatura no time, ou punição): a história segue, e a primeira tentativa fica esperando na vila.
4. **Repetição:** sem maestria, há 1 tentativa por semana do calendário enquanto a região estiver aberta. O Xamã diz quando voltar.
5. **Calendário** do Caderno anota "Nova tentativa: próxima semana", ou que já dá para tentar, ou que a região vai fechar antes.
6. Antes do beat, o Xamã ainda não oferece a Provação.
7. Save guarda a última tentativa; save antigo abre sem nenhuma.
8. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. Estado, save e regra semanal** (AC: 4, 6, 7)
- [x] **T2. Beat da semana 3 e ida obrigatória** (AC: 1, 2, 3)
- [x] **T3. Falas e Calendário** (AC: 4, 5)
- [x] **T4. Fechamento** (AC: 8)

## Dev Notes

### Decisões e suposições

- [ASSUMPTION] A Provação só existe a partir do beat: antes dele a "primeira tentativa" da semana 3 perderia o sentido.
- [ASSUMPTION] Semana é a do calendário (segunda a domingo). Quem perde na semana 3 tenta de novo a partir da segunda da semana 4.
- [ASSUMPTION] A tentativa conta quando a luta começa, então fechar o jogo no meio não devolve a tentativa.
- [ASSUMPTION] A ida obrigatória usa a viagem que já existe, com o custo de período dela.
- A cena completa do beat 9 é da Story 10.3; aqui o texto é curto.

### Teste manual (fim do Epic 7)

1. Chegar ao dia do beat e ver a ida obrigatória.
2. Perder, conferir a anotação no Calendário e voltar na semana seguinte.

### References

- [Source: epics.md#Story 7.3]; [Source: gdd.md] (Provações, Repetição); [Source: narrative-design.md] (beat 9); [Source: EXPERIENCE.md] (fluxo "A Provação")

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte: 2198 casos, 0 falhas. Fumaças com o mesmo hash.
- Beat no dia 17 (quarta da semana 3), de manhã, com o período bloqueado para aulas.
- Sem condição de viajar (noite, aula que se perderia, punição, sem time, já explorou), o Xamã espera na vila e a oferta abre na chegada.
- Save que já passou do dia 17 abre a Provação sem obrigar.
- A região só fecha no dia 112, então há várias semanas para tentar.
- Não testado: controle físico e jogo manual.

### File List

- _bmad-output/implementation-artifacts/7-3-tentativa-obrigatoria-e-repeticao-semanal.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml
- common/content_db.gd
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- data/story/beats/provacao.tres
- data/trials/vila_allegria.tres
- resources/trial/trial_data.gd
- resources/trial/trial_state.gd
- scenes/common/npc_talk_flow.gd
- scenes/common/trial_flow.gd
- scenes/notebook/calendar_page.gd
- scenes/region/region.gd
- scenes/school/school_hub.gd
- systems/save/save_serializer.gd
- systems/trials/trial_service.gd
- tests/scenes/test_calendar_page.gd
- tests/scenes/test_main_teachers.gd
- tests/scenes/test_trial_call.gd
- tests/scenes/test_trial_call.gd.uid
- tests/scenes/test_trial_flow.gd
- tests/systems/save/test_save_serializer.gd
- tests/systems/trials/test_trial_points.gd
- tests/systems/trials/test_trial_service.gd

### Change Log

- 2026-12-24: Story criada.
- 2026-12-24: Implementada, testada e concluída (code review dispensado a pedido).
