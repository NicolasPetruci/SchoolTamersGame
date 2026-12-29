---
baseline_commit: 81c0221
---

# Story 9.5: HUD de combate final

Status: done

## Story

As a jogador,
I want uma HUD de combate clara e bonita,
so that eu leia a luta num relance.

## Acceptance Criteria

1. **Âncoras (UX-DR3):** iniciativa no alto ao centro; criatura do jogador embaixo à esquerda; inimigo no alto à direita; aluno embaixo à direita; d20 no centro; log recolhível à esquerda. Segue o mockup `key-combat-hud.html`.
2. **Painéis de criatura (UX-DR6):** nome, nível, sexo, e barras de Vida, Vigor e Energia com rótulo e número. Vida abaixo de 25% em `health-low`, piscando devagar. As barras animam em cerca de 0,3 s.
3. **Rolagem (UX-DR9):** o d20 gira cerca de 0,8 s, com a conta. 20 natural com flash, parada de cerca de 80 ms e tremor; 1 natural com o dado torto (o tom grave é da 9.7); teste oposto com dois dados lado a lado.
4. **Log e iniciativa (UX-DR10, UX-DR11)** como na especificação.
5. Nada da HUD cobre outra parte dela, nem a criatura da vez, em 640×360 e em 683×384.
6. Tudo vale para o solo, a Provação, o treino e os dois lados do PvP, por mouse, teclado e controle.
7. As regras e o ritmo do combate não mudam: animação nenhuma segura a resolução além do que já segura hoje.
8. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. Âncoras e painéis de criatura** (AC: 1, 2, 5)
- [x] **T2. Iniciativa e log** (AC: 4)
- [x] **T3. Popup do d20** (AC: 3)
- [x] **T4. Menus de ação, alvo e aluno** (AC: 5, 6)
- [x] **T5. PvP e leitura da arena** (AC: 5, 6)
- [x] **T6. Testes e fechamento** (AC: 7, 8)

## Dev Notes

### Decisões e suposições

- Desvios de tamanho de fonte da 9.1 valem aqui (rótulo 11, dado 22).
- [ASSUMPTION] Com vários inimigos, o painel do alto à direita mostra o alvo em foco ou o inimigo da vez; os demais ficam na iniciativa.
- Informação do adversário no PvP continua limitada ao que a rede já manda.
- "Reduzir efeitos" e "velocidade do dado" são da 9.9; aqui os tempos ficam num lugar só, prontos para isso.
- Criaturas longe continuam sob a névoa de visão (regra), mas a silhueta e o anel do time têm de aparecer.

### Teste manual (fim do Epic 9)

1. Lutar contra 2 ou mais inimigos e dizer de relance quem está mal.
2. Tirar 20 e 1 naturais.
3. Jogar uma luta inteira só no controle.

### References

- [Source: epics.md#Story 9.5]; [Source: DESIGN.md#Components]; [Source: EXPERIENCE.md]; [Source: mockups/key-combat-hud.html]

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte: 2490 casos, 0 falhas. Fumaças do solo com o mesmo hash; smoke_pvp OK.
- Teste de layout em 640×360 e 683×384 reprova sobreposição ou peça fora da tela.
- Log recolhido por padrão, com as 4 últimas linhas visíveis. Tecla L ou Select abre.
- Tempos de animação num script só (hud_timing.gd), prontos para a 9.9.
- Não testado: jogo manual, animações em movimento, controle físico e PvP pela Steam.

### File List

- _bmad-output/implementation-artifacts/9-5-hud-de-combate-final.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml
- assets/art/ui/dado_d20.png
- assets/art/ui/dado_d20.png.import
- common/art_library.gd
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- docs/guia-de-arte.md
- project.godot
- scenes/combat/combat.gd
- scenes/combat/dice_popup.gd
- scenes/combat/hud/action_menu.gd
- scenes/combat/hud/action_menu.gd.uid
- scenes/combat/hud/combat_log.gd
- scenes/combat/hud/combat_log.gd.uid
- scenes/combat/hud/creature_panel.gd
- scenes/combat/hud/creature_panel.gd.uid
- scenes/combat/hud/dice_face.gd
- scenes/combat/hud/dice_face.gd.uid
- scenes/combat/hud/hud_bar.gd
- scenes/combat/hud/hud_bar.gd.uid
- scenes/combat/hud/hud_layout.gd
- scenes/combat/hud/hud_layout.gd.uid
- scenes/combat/hud/hud_timing.gd
- scenes/combat/hud/hud_timing.gd.uid
- scenes/combat/hud/initiative_bar.gd
- scenes/combat/hud/initiative_bar.gd.uid
- scenes/combat/reaction_prompt.gd
- scenes/combat/student_action_menu.gd
- scenes/combat/student_panel.gd
- tests/common/test_art_library.gd
- tests/scenes/combat/test_combat_hud.gd
- tests/scenes/combat/test_combat_hud.gd.uid
- tests/scenes/combat/test_combat_hud_layout.gd
- tests/scenes/combat/test_combat_hud_layout.gd.uid
- tests/scenes/combat/test_combat_log.gd
- tests/scenes/combat/test_combat_log.gd.uid
- tests/scenes/combat/test_dice_popup.gd
- tests/scenes/pvp/test_pvp_bag_scene.gd
- tools/art/build_ui_art.gd
- tools/art/build_ui_art.gd.uid

### Change Log

- 2026-12-28: Story criada.
- 2026-12-28: Implementada, testada e concluída (code review dispensado a pedido).
