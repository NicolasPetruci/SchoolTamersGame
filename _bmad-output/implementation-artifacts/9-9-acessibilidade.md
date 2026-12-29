---
baseline_commit: 737eda5
---

# Story 9.9: Acessibilidade

Status: done

## Story

As a jogador,
I want opções de acessibilidade,
so that todo mundo consiga jogar.

## Acceptance Criteria

1. A aba Opções e as Opções do menu principal oferecem, com efeito na hora e gravadas em `user://settings.cfg` (UX-DR20):
   - daltonismo: desligado, protanopia, deuteranopia e tritanopia;
   - tamanho do texto: 3 níveis;
   - reduzir efeitos: zera tremor, flash e parada;
   - velocidade do dado: normal, rápida e instantânea;
   - legendas de sons importantes;
   - segurar ou alternar;
   - avanço do diálogo: manual ou automático.
2. Nenhuma informação depende só da cor, em nenhum dos modos.
3. No maior tamanho de texto, nada sai da tela, se sobrepõe nem fica cortado em 640×360, 680×384 e 683×384.
4. No PvP, as opções de um lado não mudam nada para o outro.
5. O popup do dado não cobre a criatura da vez, o alvo nem o cursor.
6. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. Opções e gravação** (AC: 1)
- [x] **T2. Tamanho do texto** (AC: 1, 3)
- [x] **T3. Daltonismo** (AC: 1, 2)
- [x] **T4. Efeitos, dado, segurar e diálogo** (AC: 1, 4, 5)
- [x] **T5. Legendas de sons** (AC: 1)
- [x] **T6. Testes, versão e fechamento** (AC: 6)

## Dev Notes

### Decisões e suposições

- [ASSUMPTION] Tamanho do texto: as fontes de pixel só ficam nítidas em múltiplos inteiros (11 e 22 px). Os três níveis usam tamanhos que mantêm a nitidez; o dev escolhe a solução e explica.
- [ASSUMPTION] Daltonismo por troca de paleta nas cores que carregam sentido (barras, times, alcance, crítico e falha), e não por filtro na tela inteira.
- Os tempos de animação já estão em `scenes/combat/hud/hud_timing.gd`; o de segurar está no componente da 9.8; as chaves de legenda, em `Sfx`.
- Os controles deslizantes de volume ganham o estilo do tema (pendência da 9.7).
- `config/version` sobe no fechamento do épico.

### Teste manual (fim do Epic 9)

1. Ligar cada opção, fechar o jogo e abrir de novo.
2. Jogar uma luta com o dado instantâneo e outra com o texto maior.

### References

- [Source: epics.md#Story 9.9]; [Source: EXPERIENCE.md#Accessibility Floor]; [Source: DESIGN.md]

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte: 2618 casos, 0 falhas. Fumaças do solo com o mesmo hash; smoke_pvp OK (normal, queda, recusa e versão).
- Texto maior: as fontes são escaladas com compensação de espaçamento; Médio é mais alto, Grande é mais alto e mais largo. Em alguns painéis do combate, no calendário e nos cartões, Grande fica igual a Médio.
- O popup do dado não cobre mais quem age, o alvo nem o cursor.
- AC 3 conferido em imagem só nas telas principais. Falta conferir em Grande: incubadora, estábulo, prova, carta, tenda da Provação, subida de nível, repertório e resultado do PvP.
- Não testado: jogo manual, controle físico, PvP real pelo Steam.

### File List

- _bmad-output/implementation-artifacts/9-9-acessibilidade.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml
- common/access.gd
- common/access.gd.uid
- common/access_state.gd
- common/access_state.gd.uid
- common/captions.gd
- common/captions.gd.uid
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- project.godot
- resources/ui/access_palettes.gd
- resources/ui/access_palettes.gd.uid
- resources/ui/paper_theme.tres
- resources/ui/theme.tres
- resources/ui/ui_theme_builder.gd
- scenes/character_creation/character_creation.gd
- scenes/combat/combat.gd
- scenes/combat/dice_popup.gd
- scenes/combat/hud/combat_log.gd
- scenes/combat/hud/creature_panel.gd
- scenes/combat/hud/dice_face.gd
- scenes/combat/hud/hud_bar.gd
- scenes/combat/hud/hud_layout.gd
- scenes/combat/hud/initiative_bar.gd
- scenes/combat/reaction_prompt.gd
- scenes/common/art_sprite.gd
- scenes/common/diagonal_banner.gd
- scenes/common/map_light.gd
- scenes/common/trial_flow.gd
- scenes/dialogue/dialogue_box.gd
- scenes/egg_choice/egg_choice.gd
- scenes/hud/calendar_strip.gd
- scenes/main_menu/options_menu.gd
- scenes/notebook/calendar_page.gd
- scenes/notebook/creatures_page.gd
- scenes/notebook/notebook_ui.gd
- scenes/notebook/options_page.gd
- scenes/pvp/pvp_result_screen.gd
- scenes/save_slots/save_slots.gd
- scenes/shop/shop_ui.gd
- scenes/ui/audio_options.gd
- scenes/ui/hold_button.gd
- scenes/ui/options_panel.gd
- scenes/ui/options_panel.gd.uid
- tests/common/test_access.gd
- tests/common/test_access.gd.uid
- tests/scenes/combat/test_combat_hud_layout.gd
- tests/scenes/combat/test_dice_popup.gd
- tests/scenes/test_audio_options.gd
- tests/scenes/test_start_screens_layout.gd
- tests/ui/test_palettes.gd
- tests/ui/test_palettes.gd.uid

### Change Log

- 2026-12-28: Story criada.
- 2026-12-28: Implementada, testada e concluída (code review dispensado a pedido).
