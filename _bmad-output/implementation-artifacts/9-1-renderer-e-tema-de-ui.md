---
baseline_commit: 1c495c7
---

# Story 9.1: Renderer e tema de UI

Status: done

## Story

As a jogador,
I want uma interface com a cara do School Tamers,
so that o jogo tenha identidade.

## Acceptance Criteria

1. **Renderer:** o addon Lit é medido no Compatibility e no Forward+, e a escolha fica registrada com os números.
2. **Tema único:** as cores, os 5 papéis de texto, a grade de 4 px e a margem segura de 16 px do DESIGN.md vêm de um tema só (UX-DR1, UX-DR2).
3. **Resolução:** a base é 640×360 e a janela escala por inteiros, com filtro *nearest*.
4. **Telas:** todas as telas existentes usam o tema, cabem em 640×360 e seguem jogáveis com mouse, teclado e controle.
5. **Fonte pixel** com acentos de PT e IT e licença comercial, num arquivo trocável.
6. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. Medir o Lit nos dois renderers e escolher** (AC: 1)
- [x] **T2. Tokens e tema** (AC: 2)
- [x] **T3. Resolução base e escala inteira** (AC: 3)
- [x] **T4. Passar as telas para o tema** (AC: 4)
- [x] **T5. Fonte pixel** (AC: 5) (download autorizado em 2026-12-28)
- [x] **T6. Testes e fechamento** (AC: 6)

## Dev Notes

### Decisões e suposições

- Sem GTX 660 para medir: a medida é na RTX 2060 desta máquina, em comparação entre os dois renderers. O número da GTX 660 fica pendente.
- Até a fonte chegar, os 5 papéis usam a fonte padrão do Godot, cada um num arquivo próprio, para a troca não mexer em telas.
- O mundo (escola, litoral, arena) mantém a área visível de hoje até os tiles 32×16 (9.3); aqui muda só a UI.
- A HUD final do combate é da 9.5; aqui ela só passa para os tokens e cabe na tela.
- `serpent-red` é só do vilão: erro e aviso usam outros tokens.

### Teste manual (fim do Epic 9)

1. Abrir o jogo em janela e em tela cheia e conferir se nada fica borrado ou cortado.
2. Passar por todas as telas com o controle.

### References

- [Source: epics.md#Story 9.1]; [Source: DESIGN.md]; [Source: game-architecture.md] (UI Layer Map, renderer)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte: 2441 casos, 0 falhas. Fumaças do solo com o mesmo hash.
- Renderer: Forward+. Medição em `9-1-medicao-renderer.md`.
- Fontes: Departure Mono 1.500 (textos e números) e Pixelify Sans (títulos), licença SIL OFL.
- Desvios do DESIGN.md, para cada fonte cair no tamanho nativo: rótulo 11 (era 9), título 22 (era 16), dado 22 (era 24).
- Não testado: jogo manual, tela cheia, GTX 660, build exportada.

### File List

- _bmad-output/implementation-artifacts/9-1-medicao-renderer.md
- _bmad-output/implementation-artifacts/9-1-renderer-e-tema-de-ui.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml
- common/controller_pause.gd
- common/window_setup.gd
- common/window_setup.gd.uid
- project.godot
- resources/ui/fonts/body.tres
- resources/ui/fonts/dice.tres
- resources/ui/fonts/files/DepartureMono-OFL.txt
- resources/ui/fonts/files/DepartureMono-Regular.otf
- resources/ui/fonts/files/DepartureMono-Regular.otf.import
- resources/ui/fonts/files/PixelifySans-OFL.txt
- resources/ui/fonts/files/PixelifySans.ttf
- resources/ui/fonts/files/PixelifySans.ttf.import
- resources/ui/fonts/label.tres
- resources/ui/fonts/numeric.tres
- resources/ui/fonts/pixel_symbols.gd
- resources/ui/fonts/pixel_symbols.gd.uid
- resources/ui/fonts/pixel_symbols.tres
- resources/ui/fonts/stars.tres
- resources/ui/fonts/title.tres
- resources/ui/paper_theme.tres
- resources/ui/theme.tres
- resources/ui/ui_theme_builder.gd
- resources/ui/ui_theme_builder.gd.uid
- resources/ui/ui_tokens.gd
- resources/ui/ui_tokens.gd.uid
- scenes/bag_ui/bag_ui.gd
- scenes/bag_ui/creature_sheet.gd
- scenes/character_creation/character_creation.gd
- scenes/combat/combat.gd
- scenes/combat/dice_popup.gd
- scenes/combat/level_up_banner.gd
- scenes/combat/reaction_prompt.gd
- scenes/combat/student_action_menu.gd
- scenes/combat/student_panel.gd
- scenes/common/choice_dialog.gd
- scenes/common/diagonal_banner.gd
- scenes/common/modal_screen.gd
- scenes/common/npc_actor.gd
- scenes/common/travel_transition.gd
- scenes/dialogue/dialogue_box.gd
- scenes/dialogue/npc_portrait.gd
- scenes/egg_choice/egg_choice.gd
- scenes/hud/calendar_strip.gd
- scenes/incubator/incubator_ui.gd
- scenes/lessons/quiz_ui.gd
- scenes/mail/letter_ui.gd
- scenes/main_menu/main_menu.gd
- scenes/main_menu/options_menu.gd
- scenes/multiplayer_menu/multiplayer_menu.gd
- scenes/notebook/bag_page.gd
- scenes/notebook/calendar_page.gd
- scenes/notebook/creatures_page.gd
- scenes/notebook/friends_page.gd
- scenes/notebook/library_page.gd
- scenes/notebook/notebook_ui.gd
- scenes/notebook/page_style.gd
- scenes/notebook/quests_page.gd
- scenes/notebook/scroll_teach_ui.gd
- scenes/player/player.gd
- scenes/player/player.tscn
- scenes/pvp/pvp_match.gd
- scenes/pvp/pvp_result_screen.gd
- scenes/repertoire/repertoire_ui.gd
- scenes/save_slots/save_slots.gd
- scenes/school/creature_choice_ui.gd
- scenes/shop/shop_ui.gd
- scenes/stable/stable_ui.gd
- scenes/student/student_level_up_ui.gd
- scenes/trials/trial_shop_ui.gd
- tests/scenes/test_calendar_page.gd
- tests/scenes/test_calendar_strip.gd
- tests/scenes/test_notebook_pages.gd
- tests/scenes/test_notebook_ui.gd
- tests/ui/test_ui_theme.gd
- tests/ui/test_ui_theme.gd.uid
- tools/build_theme.gd
- tools/build_theme.gd.uid

### Change Log

- 2026-12-24: Story criada.
- 2026-12-28: Implementada, testada e concluída (code review dispensado a pedido).
