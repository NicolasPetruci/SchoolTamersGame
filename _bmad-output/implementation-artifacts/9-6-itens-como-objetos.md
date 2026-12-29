---
baseline_commit: 1407c58
---

# Story 9.6: Itens como objetos

Status: done

## Story

As a jogador,
I want ver os itens como coisas reais,
so that a mochila pareça minha.

## Acceptance Criteria

1. Todo item de `data/items/` tem ícone próprio de objeto (poção, comida, pergaminho, chave, mapa, arma, armadura, acessório); nenhum fica com ícone de outro item nem sem ícone.
2. Também têm ícone os objetos fora de `data/items/` que aparecem em lista com o jogador: ovos, incubadora, adornos e moedas, onde a tela já os mostra.
3. A bolsa é uma mochila de couro com 4 bolsos (Criaturas, Cura, Gerais, Chave), com os itens dentro como objetos, quantidade e descrição do item em foco (UX-DR13).
4. Bolsa, lojas, venda, equipamento, recompensas e o uso de item no combate mostram o mesmo ícone.
5. Mouse, teclado e controle funcionam em toda tela alterada; nada sai da tela em 640×360 e 683×384.
6. Preços, efeitos, limites e saves não mudam.
7. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. Ícones: convenção, conjunto e varredura** (AC: 1, 2)
- [x] **T2. Mochila de couro com 4 bolsos** (AC: 3, 5)
- [x] **T3. Lojas, equipamento, recompensas e combate** (AC: 4, 5)
- [x] **T4. Testes, guia e fechamento** (AC: 6, 7)

## Dev Notes

### Decisões e suposições

- [ASSUMPTION] Ícones finais em `assets/art/items/<item_id>.png`, carregados pelo nome como as outras artes; o campo de ícone do `.tres`, se preenchido, continua valendo como reserva.
- [ASSUMPTION] Os ícones de `tiles/` (licença MIT, 64×64) podem ser usados onde combinam. A escala tem de ser inteira e o traço combinar com o resto; onde não combinar, desenho próprio. A licença e o crédito ficam junto dos arquivos.
- Arte provisória, trocável arquivo por arquivo.
- As telas da mochila usam o tema de papel e couro do DESIGN.md.

### Teste manual (fim do Epic 9)

1. Abrir a bolsa, passar pelos 4 bolsos e usar uma poção.
2. Comprar e vender na loja do Teo e na Barraca.
3. Equipar uma arma e ver o mesmo ícone na bolsa e na ficha.

### References

- [Source: epics.md#Story 9.6]; [Source: DESIGN.md]; [Source: EXPERIENCE.md]; [Source: docs/guia-de-arte.md]

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte: 2501 casos, 0 falhas. Fumaças do solo com o mesmo hash.
- 55 ícones originais 24×24; os de tiles/ (64×64) não reduzem em escala inteira e ficaram fora.
- A smoke_pvp falhou 2 vezes, por dois erros do roteiro sob carga: pedido "fora da vez" enviado na própria vez do cliente, e troca obrigatória respondida antes de o outro lado mostrar o aviso. Roteiro corrigido; depois, 8 execuções seguidas OK com a suíte rodando junto.
- Corrigido: o nome sugerido das espécies do litoral passava de 16 letras e travava o Confirmar.
- Não existe venda de itens no jogo; só a compra ganhou ícones.
- Não testado: jogo manual, controle físico, ícones nos diálogos reais de missão, amizade, Provação e aula.

### File List

- _bmad-output/implementation-artifacts/9-6-itens-como-objetos.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml
- assets/art/items/adorno_entalhado_bestas.png
- assets/art/items/adorno_entalhado_bestas.png.import
- assets/art/items/adorno_entalhado_celestiais.png
- assets/art/items/adorno_entalhado_celestiais.png.import
- assets/art/items/adorno_entalhado_draconicos.png
- assets/art/items/adorno_entalhado_draconicos.png.import
- assets/art/items/adorno_entalhado_elementais.png
- assets/art/items/adorno_entalhado_elementais.png.import
- assets/art/items/adorno_entalhado_espirituais.png
- assets/art/items/adorno_entalhado_espirituais.png.import
- assets/art/items/adorno_entalhado_golens.png
- assets/art/items/adorno_entalhado_golens.png.import
- assets/art/items/adorno_entalhado_mortos_vivos.png
- assets/art/items/adorno_entalhado_mortos_vivos.png.import
- assets/art/items/agua_de_coco.png
- assets/art/items/agua_de_coco.png.import
- assets/art/items/amuleto_draconico.png
- assets/art/items/amuleto_draconico.png.import
- assets/art/items/anel_da_mare.png
- assets/art/items/anel_da_mare.png.import
- assets/art/items/arpao_de_pesca.png
- assets/art/items/arpao_de_pesca.png.import
- assets/art/items/broquel_de_concha.png
- assets/art/items/broquel_de_concha.png.import
- assets/art/items/cajado_de_coral.png
- assets/art/items/cajado_de_coral.png.import
- assets/art/items/cha_de_ervas.png
- assets/art/items/cha_de_ervas.png.import
- assets/art/items/cha_gelado.png
- assets/art/items/cha_gelado.png.import
- assets/art/items/chave_antiga.png
- assets/art/items/chave_antiga.png.import
- assets/art/items/colar_de_buzios.png
- assets/art/items/colar_de_buzios.png.import
- assets/art/items/colete_de_couro_de_arraia.png
- assets/art/items/colete_de_couro_de_arraia.png.import
- assets/art/items/entalhe_de_bestas.png
- assets/art/items/entalhe_de_bestas.png.import
- assets/art/items/garras_de_coral.png
- assets/art/items/garras_de_coral.png.import
- assets/art/items/guizo_de_concha.png
- assets/art/items/guizo_de_concha.png.import
- assets/art/items/incubadora.png
- assets/art/items/incubadora.png.import
- assets/art/items/item_generico.png
- assets/art/items/item_generico.png.import
- assets/art/items/mapa_vila_allegria.png
- assets/art/items/mapa_vila_allegria.png.import
- assets/art/items/moedas.png
- assets/art/items/moedas.png.import
- assets/art/items/ninho_de_palha_de_golens.png
- assets/art/items/ninho_de_palha_de_golens.png.import
- assets/art/items/ninho_trancado_bestas.png
- assets/art/items/ninho_trancado_bestas.png.import
- assets/art/items/ninho_trancado_celestiais.png
- assets/art/items/ninho_trancado_celestiais.png.import
- assets/art/items/ninho_trancado_draconicos.png
- assets/art/items/ninho_trancado_draconicos.png.import
- assets/art/items/ninho_trancado_elementais.png
- assets/art/items/ninho_trancado_elementais.png.import
- assets/art/items/ninho_trancado_espirituais.png
- assets/art/items/ninho_trancado_espirituais.png.import
- assets/art/items/ninho_trancado_golens.png
- assets/art/items/ninho_trancado_golens.png.import
- assets/art/items/ninho_trancado_mortos_vivos.png
- assets/art/items/ninho_trancado_mortos_vivos.png.import
- assets/art/items/ovo.png
- assets/art/items/ovo.png.import
- assets/art/items/ovo_dragao_do_fim_filhote.png
- assets/art/items/ovo_dragao_do_fim_filhote.png.import
- assets/art/items/ovo_litoral_qualquer_1.png
- assets/art/items/ovo_litoral_qualquer_1.png.import
- assets/art/items/ovo_litoral_qualquer_2.png
- assets/art/items/ovo_litoral_qualquer_2.png.import
- assets/art/items/ovo_litoral_qualquer_3.png
- assets/art/items/ovo_litoral_qualquer_3.png.import
- assets/art/items/ovo_lobo_negro_do_mar.png
- assets/art/items/ovo_lobo_negro_do_mar.png.import
- assets/art/items/ovo_serpente_basilisco.png
- assets/art/items/ovo_serpente_basilisco.png.import
- assets/art/items/ovo_tartaruga_de_cristal.png
- assets/art/items/ovo_tartaruga_de_cristal.png.import
- assets/art/items/pao_caseiro.png
- assets/art/items/pao_caseiro.png.import
- assets/art/items/peitoral_de_escamas.png
- assets/art/items/peitoral_de_escamas.png.import
- assets/art/items/peixe_na_brasa.png
- assets/art/items/peixe_na_brasa.png.import
- assets/art/items/pena_espiritual.png
- assets/art/items/pena_espiritual.png.import
- assets/art/items/pergaminho_tubarao_alfa.png
- assets/art/items/pergaminho_tubarao_alfa.png.import
- assets/art/items/pocao_de_energia.png
- assets/art/items/pocao_de_energia.png.import
- assets/art/items/pocao_de_vigor.png
- assets/art/items/pocao_de_vigor.png.import
- assets/art/items/pocao_pequena.png
- assets/art/items/pocao_pequena.png.import
- assets/art/items/prato_do_dia.png
- assets/art/items/prato_do_dia.png.import
- assets/art/items/reserva.png
- assets/art/items/reserva.png.import
- assets/art/items/sanduiche.png
- assets/art/items/sanduiche.png.import
- assets/art/items/suco_de_frutas.png
- assets/art/items/suco_de_frutas.png.import
- assets/art/items/tocha.png
- assets/art/items/tocha.png.import
- assets/art/items/torta_da_mamae.png
- assets/art/items/torta_da_mamae.png.import
- common/art_library.gd
- common/item_icon.gd
- common/item_icon.gd.uid
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- docs/guia-de-arte.md
- resources/ui/paper_theme.tres
- resources/ui/theme.tres
- resources/ui/ui_theme_builder.gd
- resources/ui/ui_tokens.gd
- scenes/bag_ui/bag_ui.gd
- scenes/combat/combat.gd
- scenes/combat/student_action_menu.gd
- scenes/common/choice_dialog.gd
- scenes/common/item_views.gd
- scenes/common/item_views.gd.uid
- scenes/common/leather_panel.gd
- scenes/common/leather_panel.gd.uid
- scenes/common/npc_talk_flow.gd
- scenes/common/quest_flow.gd
- scenes/common/trial_flow.gd
- scenes/egg_choice/egg_choice.gd
- scenes/hud/calendar_strip.gd
- scenes/incubator/incubator_ui.gd
- scenes/mail/letter_ui.gd
- scenes/notebook/bag_page.gd
- scenes/notebook/creatures_page.gd
- scenes/notebook/scroll_teach_ui.gd
- scenes/school/lesson_flow.gd
- scenes/shop/shop_ui.gd
- systems/progression/starter_eggs.gd
- tests/common/test_art_library.gd
- tests/common/test_item_icons.gd
- tests/common/test_item_icons.gd.uid
- tests/scenes/test_backpack.gd
- tests/scenes/test_backpack.gd.uid
- tests/scenes/test_bag_page.gd
- tests/scenes/test_bag_ui_school.gd
- tests/scenes/test_notebook_pages.gd
- tests/systems/progression/test_starter_eggs.gd
- tools/art/build_items.gd
- tools/art/build_items.gd.uid
- tools/art/item_drawings.gd
- tools/art/item_drawings.gd.uid
- tools/smoke/smoke_pvp.gd

### Change Log

- 2026-12-28: Story criada.
- 2026-12-28: Implementada, testada e concluída (code review dispensado a pedido).
