---
baseline_commit: 773559c
---

# Story 7.2: Maestria e pontos de Provação

Status: done

## Story

As a jogador,
I want ser recompensado por vencer com maestria,
so that eu possa desbloquear skills e resgatar criaturas.

## Acceptance Criteria

1. **Maestria:** derrotar todas as criaturas do xamã é maestria e rende 1d20 pontos de Provação, numa rolagem visível (FR58).
2. **Uma vez só:** a maestria fica registrada no save, e o Xamã não oferece mais a Provação (as conversas continuam).
3. **Resgate:** no estábulo, 10 pontos devolvem uma criatura confiscada à escolha, com confirmação. Ela volta curada, para o time se houver vaga, senão para o estábulo.
4. **Skill:** na sala de aula, 15 pontos ensinam uma skill da classe que o aluno ainda não sabe, à escolha, com confirmação, respeitando o limite do repertório.
5. **Saldo:** os pontos aparecem onde são gastos e no Caderno. Sem pontos, a opção explica quanto falta.
6. Save antigo abre com 0 pontos e nenhuma maestria.
7. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. Estado e save** (AC: 2, 6)
- [x] **T2. Maestria e rolagem** (AC: 1, 2)
- [x] **T3. Resgate no estábulo** (AC: 3, 5)
- [x] **T4. Skill na sala de aula** (AC: 4, 5)
- [x] **T5. Saldo no Caderno** (AC: 5)
- [x] **T6. Fechamento** (AC: 7)

## Dev Notes

### Decisões e suposições

- [ASSUMPTION] Depois da maestria a Provação não se repete: o GDD só dá nova tentativa a quem não a alcançou, e repetir renderia pontos sem fim.
- [ASSUMPTION] A rolagem usa o RNG do mundo (`Dice.world`), não o do combate, para não mexer nas seeds das lutas.
- [ASSUMPTION] A compra de skill não gasta período nem conta para a cota de aulas.
- [ASSUMPTION] Resgate e compra ficam fechados durante a punição das 10 advertências.
- Limite semanal: 7.3. Pergaminho: 7.4.

### Teste manual (fim do Epic 7)

1. Vencer a Provação e ver a rolagem dos pontos.
2. Resgatar uma criatura no estábulo e comprar uma skill na sala de aula.
3. Salvar, carregar e conferir o saldo.

### References

- [Source: epics.md#Story 7.2]; [Source: gdd.md] (Provações, Pontos de Provação, repertório de skills)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte: 2182 casos, 0 falhas. Fumaças com o mesmo hash.
- O conteúdo não separa skill por classe: a compra usa a regra das aulas (o que alguma disciplina ensina e o aluno não sabe).
- Nas Salas, a opção de gastar pontos só aparece depois da primeira maestria.
- Os pontos entram no estado antes da animação da rolagem.
- Não testado: controle físico e jogo manual.

### File List

- _bmad-output/implementation-artifacts/7-2-maestria-e-pontos-de-provacao.md
- _bmad-output/implementation-artifacts/sprint-status.yaml
- data/balance/balance.tres
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- resources/balance/balance_config.gd
- resources/player/player.gd
- resources/trial/trial_state.gd
- resources/trial/trial_state.gd.uid
- scenes/combat/dice_popup.gd
- scenes/combat/roll_text.gd
- scenes/common/trial_flow.gd
- scenes/notebook/calendar_page.gd
- scenes/school/lesson_flow.gd
- scenes/stable/stable_ui.gd
- scenes/trials/trial_shop_ui.gd
- scenes/trials/trial_shop_ui.gd.uid
- systems/lessons/lesson_service.gd
- systems/save/save_serializer.gd
- systems/trials/trial_points.gd
- systems/trials/trial_points.gd.uid
- systems/trials/trial_service.gd
- tests/scenes/test_calendar_page.gd
- tests/scenes/test_lesson_flow.gd
- tests/scenes/test_stable_ui.gd
- tests/scenes/test_trial_flow.gd
- tests/scenes/test_trial_shop_ui.gd
- tests/scenes/test_trial_shop_ui.gd.uid
- tests/systems/trials/test_trial_points.gd
- tests/systems/trials/test_trial_points.gd.uid

### Change Log

- 2026-12-24: Story criada.
- 2026-12-24: Implementada, testada e concluída (code review dispensado a pedido).
