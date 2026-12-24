---
baseline_commit: a4be447
---

# Story 7.4: O Pergaminho de Conhecimento

Status: done

## Story

As a jogador,
I want ensinar à minha criatura um ataque da alfa,
so that a vitória deixe marca.

## Acceptance Criteria

1. **Drop:** derrotada a alfa, mesmo que a Provação seja perdida depois, ela pode soltar um Pergaminho de Conhecimento, numa rolagem visível (FR60).
2. **Item:** o Pergaminho fica na bolsa, com nome e descrição que dizem de qual alfa ele veio. Não se vende nem se compra.
3. **Uso:** fora do combate, o jogador escolhe uma criatura compatível do time e um dos ataques exclusivos da alfa. O item é gasto só quando o ataque é aprendido.
4. **Limite de 6:** com 6 ataques, o jogador escolhe qual esquecer, com confirmação, ou desiste sem gastar.
5. **Incompatível:** aparece desabilitada, com o motivo.
6. O ataque aprendido continua com a criatura depois de salvar, carregar, evoluir, ir ao estábulo ou ser confiscada.
7. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. Item e save do ataque aprendido** (AC: 2, 6)
- [x] **T2. Drop** (AC: 1)
- [x] **T3. Tela de ensinar** (AC: 3, 4, 5)
- [x] **T4. Fechamento** (AC: 7)

## Dev Notes

### Decisões e suposições

- [ASSUMPTION] Chance de 50% por alfa derrotada, no `BalanceConfig`.
- [ASSUMPTION] Compatível = tem o recurso máximo para pagar o ataque e ainda não o conhece. Exigir o mesmo tipo da alfa deixaria iniciais de fora.
- [ASSUMPTION] O jogador escolhe o ataque na hora de usar, e não o dado.
- [ASSUMPTION] A alfa continua a única que nasce com esses ataques; a criatura do jogador os recebe pelo Pergaminho.

### Teste manual (fim do Epic 7)

1. Derrotar a alfa e ver a rolagem do drop.
2. Usar o Pergaminho numa criatura e usar o ataque numa luta.
3. Salvar, carregar e conferir o ataque.

### References

- [Source: epics.md#Story 7.4]; [Source: gdd.md] (Provações, Pergaminho de Conhecimento)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte: 2224 casos, 0 falhas. Fumaças com o mesmo hash.
- O save guarda o ataque aprendido pelo nome e pela espécie alfa, em chaves opcionais por criatura.
- O submenu de ataques do combate mostra mais de 4 opções quando preciso.
- Não testado: controle físico, jogo manual e uso do ataque aprendido na tela de combate.

### File List

- _bmad-output/implementation-artifacts/7-4-o-pergaminho-de-conhecimento.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml
- common/content_db.gd
- data/balance/balance.tres
- data/items/pergaminho_tubarao_alfa.tres
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- resources/balance/balance_config.gd
- resources/creature/creature.gd
- resources/knowledge_scroll/knowledge_scroll_data.gd
- resources/knowledge_scroll/knowledge_scroll_data.gd.uid
- scenes/bag_ui/creature_sheet.gd
- scenes/combat/combat.gd
- scenes/combat/dice_popup.gd
- scenes/combat/roll_text.gd
- scenes/common/trial_flow.gd
- scenes/notebook/bag_page.gd
- scenes/notebook/scroll_teach_ui.gd
- scenes/notebook/scroll_teach_ui.gd.uid
- systems/items/scroll_learning.gd
- systems/items/scroll_learning.gd.uid
- systems/save/save_serializer.gd
- systems/trials/trial_service.gd
- tests/common/test_content_db.gd
- tests/fixtures/content/scrolls_bad/especie_comum.tres
- tests/fixtures/content/scrolls_bad/sem_especie.tres
- tests/scenes/test_bag_page.gd
- tests/scenes/test_trial_flow.gd
- tests/systems/combat/test_combat_actions.gd
- tests/systems/items/test_scroll_learning.gd
- tests/systems/items/test_scroll_learning.gd.uid
- tests/systems/save/test_scroll_save.gd
- tests/systems/save/test_scroll_save.gd.uid
- tests/systems/trials/test_trial_service.gd

### Change Log

- 2026-12-24: Story criada.
- 2026-12-24: Implementada, testada e concluída (code review dispensado a pedido).
