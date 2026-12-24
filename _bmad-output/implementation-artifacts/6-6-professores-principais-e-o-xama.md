---
baseline_commit: 45a0eec
---

# Story 6.6: Professores principais e o xamã

Status: done

## Story

As a jogador,
I want me aproximar dos professores que marcam a história e do xamã,
so that a crítica e o cuidado da história ganhem rosto.

## Acceptance Criteria

1. **Profa. Shaula, Prof. Dabih, Prof. Sadal e o Xamã Tobias** têm `NpcData` com as atitudes da tabela da narrativa, retrato e diálogos dos níveis 1 a 3.
2. **Conteúdo por NPC:** 3 conversas por nível, papo, missões de grau 1→2 e 2→3 e recompensas dos níveis 2 e 3, com variantes por ambição e por raça em cada nível.
3. **Xamã Tobias** passa a ser um NPC de verdade na Vila Allegria, no lugar do morador provisório.
4. **Missão de lutar** com conteúdo real (Prof. Dabih).
5. Falas fiéis às vozes da narrativa, sem adiantar acontecimentos.
6. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. Profa. Shaula** (AC: 1, 2, 5)
- [x] **T2. Prof. Dabih** (AC: 1, 2, 4, 5)
- [x] **T3. Prof. Sadal** (AC: 1, 2, 5)
- [x] **T4. Xamã Tobias na região** (AC: 1, 2, 3, 5)
- [x] **T5. Fechamento** (AC: 6)

## Dev Notes

### Decisões e suposições

- [ASSUMPTION] As falas são uma primeira versão no tom do documento de narrativa, para o Nicolas revisar.
- [ASSUMPTION] Com a região fechada, o Xamã não pode mais ser visitado e a amizade com ele para onde estava.
- [ASSUMPTION] As missões e recompensas de grau foram propostas aqui.

### Teste manual (fim do Epic 6)

1. Conversar com os três professores e com o Xamã na Vila Allegria.
2. Fazer a missão de luta do Prof. Dabih, perdendo num dia e ganhando no outro.

### References

- [Source: epics.md#Story 6.6]; [Source: narrative-design.md] (Supporting Characters, Atitudes, Dialogue Framework)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte: 2135 casos, 0 falhas. Fumaças com o mesmo hash.
- Luta do Dabih (2 feras vermelhas nível 2): cerca de 80% de vitória numa simulação com uma inicial sozinha; a serpente vence metade e o lobo, sempre.
- Grade da escola de 23 para 25, para caber a lupa da Shaula.
- Com a região fechada, a aba Amizades avisa que o Xamã não pode mais ser visitado, e a amostra do Sadal é recolhida pela escola.
- Falas revisadas na sessão principal; são uma primeira versão para o Nicolas ajustar.
- Não testado: controle físico e jogo manual.

### File List

- _bmad-output/implementation-artifacts/6-6-professores-principais-e-o-xama.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml
- data/dialogue/npcs/dabih.dialogue
- data/dialogue/npcs/dabih.dialogue.import
- data/dialogue/npcs/sadal.dialogue
- data/dialogue/npcs/sadal.dialogue.import
- data/dialogue/npcs/shaula.dialogue
- data/dialogue/npcs/shaula.dialogue.import
- data/dialogue/npcs/tobias_brisamar.dialogue
- data/dialogue/npcs/tobias_brisamar.dialogue.import
- data/localization/dialogue.csv
- data/localization/dialogue.pt_BR.translation
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- data/npcs/dabih.tres
- data/npcs/sadal.tres
- data/npcs/shaula.tres
- data/npcs/tobias_brisamar.tres
- data/regions/region_1/litoral.tres
- project.godot
- resources/school/school_layout.gd
- scenes/common/npc_talk_flow.gd
- scenes/notebook/friends_page.gd
- scenes/region/region.gd
- scenes/region/region_npc.gd
- systems/social/friendship.gd
- tests/common/test_school_npcs.gd
- tests/scenes/test_main_teachers.gd
- tests/scenes/test_main_teachers.gd.uid
- tests/scenes/test_quest_flow.gd
- tests/scenes/test_region_encounters.gd
- tests/scenes/test_region_map.gd
- tests/scenes/test_region_shop.gd
- tests/scenes/test_school_hub_npcs.gd
- tests/systems/quests/test_quests.gd

### Change Log

- 2026-12-24: Story criada.
- 2026-12-24: Implementada, testada e concluída (code review dispensado a pedido).
