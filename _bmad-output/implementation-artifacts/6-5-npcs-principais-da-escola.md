---
baseline_commit: a68fc7f
---

# Story 6.5: NPCs principais da escola

Status: done

## Story

As a jogador,
I want conhecer o diretor, a incubadora, a loja e a monitora,
so that a escola seja um lugar social.

## Acceptance Criteria

1. **Diretor Montclair, Madre Tessália, Teo Malaquias e Irmã Marina** têm `NpcData` com as atitudes de raça e ambição da tabela da narrativa, retrato e diálogos dos níveis 1 a 3.
2. **Conteúdo por NPC:** 3 conversas por nível, papo, missões de grau 1→2 e 2→3 e recompensas dos níveis 2 e 3. Cada nível tem variantes por ambição e por raça.
3. **Madre Tessália** libera as incubadoras (`incubator_loan`) no nível 2.
4. **Mapa da escola** com lugar para os 11 NPCs principais que ficam nela, respeitando a distância entre pontos de interação.
5. **Retratos** provisórios distinguíveis entre si pela forma, e não só pela cor.
6. Falas fiéis às vozes da narrativa, sem adiantar acontecimentos.
7. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. Mapa da escola e traços dos retratos** (AC: 4, 5)
- [x] **T2. Diretor Montclair** (AC: 1, 2, 6)
- [x] **T3. Madre Tessália** (AC: 1, 2, 3, 6)
- [x] **T4. Irmã Marina** (AC: 1, 2, 6)
- [x] **T5. Teo Malaquias, níveis 2 e 3** (AC: 1, 2, 6)
- [x] **T6. Fechamento** (AC: 7)

## Dev Notes

### Decisões e suposições

- [ASSUMPTION] As falas são uma primeira versão no tom do documento de narrativa, para o Nicolas revisar.
- [ASSUMPTION] Os NPCs ficam sempre no lugar, em todos os períodos.
- [ASSUMPTION] As missões e recompensas de grau foram propostas aqui; o GDD só cita as incubadoras da Madre Tessália.

### Teste manual (fim do Epic 6)

1. Achar os quatro na escola e conversar com cada um.
2. Chegar ao nível 2 com a Madre Tessália e alugar uma incubadora de graça.

### References

- [Source: epics.md#Story 6.5]; [Source: narrative-design.md] (Supporting Characters, Atitudes, Dialogue Framework)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte: 2130 casos, 0 falhas. Fumaças com o mesmo hash.
- 9 conversas por NPC (3 por nível), com variantes por ambição e raça.
- Falas revisadas na sessão principal; são uma primeira versão para o Nicolas ajustar.
- Corrigido um teste intermitente de drop de ovo (a rivalidade da 5.4 tirava um inimigo da conta).
- Não testado: controle físico e jogo manual.

### File List

- _bmad-output/implementation-artifacts/6-5-npcs-principais-da-escola.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml
- common/content_db.gd
- data/dialogue/npcs/aurelio_montclair.dialogue
- data/dialogue/npcs/aurelio_montclair.dialogue.import
- data/dialogue/npcs/marina_lume.dialogue
- data/dialogue/npcs/marina_lume.dialogue.import
- data/dialogue/npcs/teo_malaquias.dialogue
- data/dialogue/npcs/tessalia_ceres.dialogue
- data/dialogue/npcs/tessalia_ceres.dialogue.import
- data/localization/dialogue.csv
- data/localization/dialogue.pt_BR.translation
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- data/npcs/aurelio_montclair.tres
- data/npcs/marina_lume.tres
- data/npcs/teo_malaquias.tres
- data/npcs/tessalia_ceres.tres
- project.godot
- resources/npc/npc_data.gd
- resources/school/school_layout.gd
- scenes/common/npc_actor.gd
- scenes/common/npc_figure.gd
- scenes/dialogue/npc_portrait.gd
- tests/common/test_content_grade.gd
- tests/common/test_school_npcs.gd
- tests/common/test_school_npcs.gd.uid
- tests/scenes/test_npc_talk_flow.gd
- tests/scenes/test_region_eggs.gd
- tests/scenes/test_school_hub_npcs.gd
- tests/systems/social/test_dialogue_catalog.gd
- tests/systems/social/test_dialogue_csv.gd
- tests/systems/social/test_friendship_grade.gd

### Change Log

- 2026-12-24: Story criada.
- 2026-12-24: Implementada, testada e concluída (code review dispensado a pedido).
