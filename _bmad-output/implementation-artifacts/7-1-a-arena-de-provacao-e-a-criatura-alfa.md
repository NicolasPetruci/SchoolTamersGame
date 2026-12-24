---
baseline_commit: 668a383
---

# Story 7.1: A arena de Provação e a criatura alfa

Status: done

## Story

As a jogador,
I want desafiar o xamã e o seu tubarão alfa,
so that eu tenha o pico de desafio do mês.

## Acceptance Criteria

1. **Oferta:** o Xamã Tobias, na Vila Allegria, oferece a Provação com uma confirmação que diz as regras (sem itens, skills do aluno valem). Recusar não custa nada.
2. **Entrada:** ao aceitar, o banner "PROVAÇÃO!" entra em corte diagonal (cerca de 1,2 s) e o combate começa contra as criaturas do xamã.
3. **Alfa:** o tubarão alfa é uma variante maior de uma espécie do litoral, com atributos reforçados e 2 ataques exclusivos, que nenhuma outra criatura tem. É visivelmente maior na grade e continua ocupando 1 célula.
4. **IA:** a alfa usa os ataques exclusivos com prioridade própria (D12: script de prioridades, sem behavior tree).
5. **Sem itens:** na bolsa, os itens aparecem riscados e não podem ser usados; o controlador também recusa. A troca de criatura e as skills de classe do aluno continuam valendo.
6. **Fim:** vitória e derrota voltam ao mapa da vila, com uma fala curta do Xamã em cada caso.
7. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. Dados** (AC: 3): `TrialData` em `data/trials/`, espécie alfa, ataques exclusivos e validação no `ContentDB`
- [x] **T2. `TrialService`** (AC: 1, 2, 6) em `systems/trials/`
- [x] **T3. Combate sem itens** (AC: 5): regra no controlador e bolsa riscada
- [x] **T4. IA da alfa** (AC: 4)
- [x] **T5. Oferta, banner, luta e volta** (AC: 1, 2, 6)
- [x] **T6. Fechamento** (AC: 7)

## Dev Notes

### Decisões e suposições

- [ASSUMPTION] O xamã luta com a alfa e mais uma criatura do litoral, para "derrotar todas" (maestria, 7.2) ser diferente de derrotar só a alfa (Pergaminho, 7.4).
- [ASSUMPTION] A Provação usa a regra das lutas combinadas: time e aluno curados antes e depois, e a derrota não manda ao dormitório. Diferente do treino, a vitória dá XP às criaturas.
- [ASSUMPTION] Nesta story a Provação pode ser repetida à vontade; a tentativa obrigatória e o limite semanal são da 7.3.
- Pontos, maestria e Pergaminho são das 7.2 e 7.4.

### Teste manual (fim do Epic 7)

1. Falar com o Xamã, aceitar a Provação e ver o banner.
2. Abrir a bolsa no combate e ver os itens riscados.
3. Ganhar e perder, e ver a volta à vila.

### References

- [Source: epics.md#Story 7.1]; [Source: gdd.md] (Provações, Criatura alfa, IA); [Source: game-architecture.md] (D12, systems/trials); [Source: EXPERIENCE.md] (banners); [Source: narrative-design.md] (beat 9, Xamã Tobias)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte: 2165 casos, 0 falhas. Fumaças com o mesmo hash.
- Tubarão Alfa nível 5 (Mandíbula Abissal e Maré Devoradora) e uma Fera Vermelha nível 3.
- Simulação com o aluno atacando toda rodada, time de 1 / de 2 criaturas: nível 3 = 13% / 59%; nível 4 = 21% / 65%; nível 5 = 34% / 71%; nível 6 = 41% / 74%.
- Fugir conta como derrota.
- Não testado: controle físico e jogo manual.

### File List

- _bmad-output/implementation-artifacts/7-1-a-arena-de-provacao-e-a-criatura-alfa.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml
- common/content_db.gd
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- data/species/alfa/tubarao_alfa.tres
- data/trials/vila_allegria.tres
- resources/creature/creature.gd
- resources/trial/trial_data.gd
- resources/trial/trial_data.gd.uid
- scenes/bag_ui/bag_ui.gd
- scenes/combat/combat.gd
- scenes/common/diagonal_banner.gd
- scenes/common/diagonal_banner.gd.uid
- scenes/common/npc_talk_flow.gd
- scenes/common/training_fight.gd
- scenes/common/trial_flow.gd
- scenes/common/trial_flow.gd.uid
- scenes/hud/week_banner.gd
- systems/combat/combat_ai.gd
- systems/combat/combat_controller.gd
- systems/combat/combat_state.gd
- systems/trials/trial_service.gd
- systems/trials/trial_service.gd.uid
- tests/scenes/test_bag_ui_school.gd
- tests/scenes/test_main_teachers.gd
- tests/scenes/test_trial_flow.gd
- tests/scenes/test_trial_flow.gd.uid
- tests/systems/combat/test_combat_actions.gd
- tests/systems/combat/test_combat_ai.gd
- tests/systems/trials/test_trial_service.gd
- tests/systems/trials/test_trial_service.gd.uid

### Change Log

- 2026-12-24: Story criada.
- 2026-12-24: Implementada, testada e concluída (code review dispensado a pedido).
