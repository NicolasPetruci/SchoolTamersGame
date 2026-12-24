---
baseline_commit: 462b6a4
---

# Story 6.1: Diálogos com escolhas e variantes

Status: done

## Story

As a jogador,
I want conversar com os NPCs e escolher respostas,
so that eu os conheça.

## Acceptance Criteria

1. **Addon.** Dialogue Manager 4.2.0 instalado e funcionando na 4.7.2 (spike passou em 2026-12-24).
2. **Caixa de papel** na parte de baixo, com retrato à esquerda, plaqueta com o nome e até 3 respostas, sem mostrar pontos (UX-DR12).
3. **Depois da escolha**, um ícone discreto sobe ou desce no rosto do NPC (nada na resposta neutra).
4. **Variantes** por ambição e raça mudam só a fala; a conversa converge e os acontecimentos são os mesmos (FR66).
5. **Tradução.** Toda fala e resposta tem id fixo e sai num CSV por um comando.
6. **Conteúdo conferido.** O validador acusa NPC sem nome ou diálogo, `.dialogue` com erro, fala sem id e conversa sem as 3 respostas (negativa, neutra, positiva).
7. **NPC piloto.** Teo Malaquias fica no hub, perto da loja, e conversa. As falas dos níveis 1 a 3 de cada NPC vêm nas 6.5 a 6.7.
8. Teclado, controle (A e B) e mouse, em 640×360 e 1152×648. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. NPC e conversas como dados, com validador** (AC: 1, 6)
- [x] **T2. Caixa de diálogo** (AC: 2, 3, 8)
- [x] **T3. Variantes e contexto** (AC: 4)
- [x] **T4. NPC no mapa e piloto** (AC: 7)
- [x] **T5. Exportação para tradução** (AC: 5)
- [x] **T6. Fechamento** (AC: 8)

## Dev Notes

### Decisões e suposições

- Versão 4.2.0 do addon, e não a 4.3.0: o projeto da 4.3.0 já mira a Godot 4.8. As duas passaram no spike.
- [ASSUMPTION] Uma conversa é um cue `n<nível>_<número>` no arquivo do NPC, com uma escolha de 3 respostas marcadas `#negativa`, `#neutra` e `#positiva`. A ordem delas varia, para a posição não entregar o tom.
- [ASSUMPTION] Retratos provisórios desenhados por código até a arte do Epic 9.
- A caixa só informa o tom escolhido. Pontos, limite por dia e níveis são da 6.2 e da 6.3.

### Teste manual (fim do Epic 6)

1. Conversar com o Teo com alunos de ambições e raças diferentes e ver as variantes.
2. Escolher cada tom e ver o ícone no retrato.

### References

- [Source: epics.md#Story 6.1]; FR66, UX-DR12; [Source: game-architecture.md] (D4); [Source: narrative-design.md] (Dialogue Framework)

## Dev Agent Record

### Agent Model Used

Planejamento, spike e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte: 1996 casos, 0 falhas. Fumaças com o mesmo hash.
- Grade do hub passou de 18 para 20 para caber o Teo.
- O validador proíbe que um diálogo mude o jogo (`do`, `set`, funções).
- Não testado: controle físico e jogo manual.

### File List

- _bmad-output/implementation-artifacts/6-1-dialogos-com-escolhas-e-variantes.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml
- common/content_db.gd
- data/dialogue/npcs/teo_malaquias.dialogue
- data/dialogue/npcs/teo_malaquias.dialogue.import
- data/localization/dialogue.csv
- data/localization/dialogue.csv.import
- data/localization/dialogue.pt_BR.translation
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- data/npcs/teo_malaquias.tres
- project.godot
- resources/npc/npc_data.gd
- resources/npc/npc_data.gd.uid
- resources/player/player.gd
- scenes/common/npc_actor.gd
- scenes/common/npc_actor.gd.uid
- scenes/common/npc_figure.gd
- scenes/common/npc_figure.gd.uid
- scenes/dialogue/dialogue_box.gd
- scenes/dialogue/dialogue_box.gd.uid
- scenes/dialogue/npc_portrait.gd
- scenes/dialogue/npc_portrait.gd.uid
- scenes/region/region_npc.gd
- scenes/school/school_hub.gd
- systems/social/dialogue_catalog.gd
- systems/social/dialogue_catalog.gd.uid
- systems/social/dialogue_context.gd
- systems/social/dialogue_context.gd.uid
- systems/social/dialogue_csv.gd
- systems/social/dialogue_csv.gd.uid
- tests/fixtures/content/npcs_dup/gemeo_a.tres
- tests/fixtures/content/npcs_dup/gemeo_b.tres
- tests/scenes/test_dialogue_box.gd
- tests/scenes/test_dialogue_box.gd.uid
- tests/scenes/test_school_hub_npcs.gd
- tests/scenes/test_school_hub_npcs.gd.uid
- tests/systems/social/test_dialogue_catalog.gd
- tests/systems/social/test_dialogue_catalog.gd.uid
- tests/systems/social/test_dialogue_csv.gd
- tests/systems/social/test_dialogue_csv.gd.uid
- tools/export_dialogue_csv.gd
- tools/export_dialogue_csv.gd.uid
- tools/validate_content.gd
- addons/dialogue_manager/ (4.2.0, terceiro)

### Change Log

- 2026-12-24: Story criada; spike do Dialogue Manager passou.
- 2026-12-24: Implementada, testada e concluída (code review dispensado a pedido).
