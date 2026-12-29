---
baseline_commit: 2c798b8
---

# Story 10.3: Semana 3 — a Provação na história

Status: done

## Story

As a jogador,
I want que a Provação faça parte da história do mês,
so that o desafio tenha peso narrativo.

## Acceptance Criteria

1. Antes da Provação (beat `provacao`, Dia 17), uma cena com o Xamã Tobias na vila fala do tubarão alfa, do mar e do respeito, e leva ao combate (FR64).
2. Depois do combate, a conversa muda com o resultado: derrota, vitória ou maestria. O tom começa alegre e fica reflexivo: cuidado e ecossistema, vindos de alguém de fora da escola.
3. As cenas valem só na tentativa da história. As repetições semanais seguem como hoje.
4. A história segue mesmo com derrota (FR59), e nada muda nas regras, nos pontos ou no Pergaminho.
5. Cada cena toca uma vez, pode ser pulada ou acelerada, e resiste a salvar, carregar, fugir e perder.
6. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. Chamada e cena de antes** (AC: 1, 3, 5)
- [x] **T2. Cena de depois, por resultado** (AC: 2, 4, 5)
- [x] **T3. Testes e fechamento** (AC: 6)

## Dev Notes

- [ASSUMPTION] A chamada na escola vira uma cena curta com um recado do Tobias; a ida obrigatória da 7.3 continua igual.

### Teste manual

1. Chegar ao Dia 17, perder e ver a cena; em outro save, ganhar.

### References

- [Source: epics.md#Story 10.3]; [Source: narrative-design.md] ("O pós-Provação"); Stories 7.1 a 7.3

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte: 2709 casos, 0 falhas. Fumaças do solo com o mesmo hash.
- Falas para revisão de Nicolas em `10-3-falas.md`.
- A fuga usa a versão de derrota. "Vitória sem maestria" é rara: só quando uma criatura do xamã sai da luta sem cair.
- Não testado: jogo manual e controle físico.

### File List

- _bmad-output/implementation-artifacts/10-3-falas.md
- _bmad-output/implementation-artifacts/10-3-semana-3.md
- _bmad-output/implementation-artifacts/sprint-status.yaml
- common/content_db.gd
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- data/story/beats/provacao.tres
- data/story/cutscenes/provacao_antes.tres
- data/story/cutscenes/provacao_depois.tres
- data/story/cutscenes/recado_tobias.tres
- data/trials/vila_allegria.tres
- resources/story/cutscene_rules.gd
- resources/trial/trial_data.gd
- scenes/common/trial_flow.gd
- scenes/cutscene/cutscene_player.gd
- systems/story/story_rules.gd
- tests/scenes/test_story_trial.gd
- tests/scenes/test_story_trial.gd.uid
- tests/scenes/test_trial_call.gd

### Change Log

- 2026-12-29: Story criada.
- 2026-12-29: Implementada, testada e concluída (code review dispensado a pedido).
