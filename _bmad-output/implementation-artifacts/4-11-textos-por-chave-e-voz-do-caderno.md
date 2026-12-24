---
baseline_commit: a86061c
---

# Story 4.11: Textos por chave e voz do caderno

Status: done

## Story

As a jogador,
I want textos claros e com acento,
so that o jogo fale comigo do jeito certo.

## Acceptance Criteria

1. **Chaves.** A UI nova (telas dos Epics 2 a 4) só exibe texto por `tr("DOMINIO.CHAVE")`. Um teste de auditoria lê os `.gd` e acusa chave usada que não existe no `ui.csv` e texto fixo atribuído a `text`, `title`, `tooltip_text` ou `placeholder_text`.
2. **CSV.** Colunas `keys,pt_BR,en,it`; pt_BR preenchido em toda linha; sem chave repetida; 4 colunas em toda linha. Testado.
3. **Telas antigas.** Menu inicial, opções, multiplayer, bolsa de combate, ficha da criatura e os botões e painéis do combate passam para `tr()`, com acento.
4. **Conteúdo.** Nomes e descrições em `data/` com acento. Save antigo com o nome antigo de uma habilidade ainda a encontra.
5. **Voz.** Menus em primeira pessoa do aluno onde são anotação de caderno; erro diz a solução; sem jargão de sistema; rolagens explícitas (já feitas na 1.x).
6. **Vermelho-serpente.** `#c8343e` não aparece em nenhuma tela de hoje (o vilão chega nos próximos epics). Testado, com lista de exceções vazia.
7. Suíte verde e fumaças OK.

## Tasks / Subtasks

- [x] **T1. Auditoria automática** (AC: 1, 2, 6)
- [x] **T2. Telas antigas por chave** (AC: 3)
- [x] **T3. Nomes do conteúdo** (AC: 4)
- [x] **T4. Voz e erros com solução** (AC: 5)
- [x] **T5. Fechamento** (AC: 7)

## Dev Notes

### Fora do escopo

- As frases do **log de combate** (`combat_controller.gd`, `combat_effects.gd`, `combat_ai.gd`, `effect_catalog.gd`, cerca de 290 textos sem acento). Não são UI nova, e entram no hash das fumaças. Ficam para uma story própria.
- Traduções en e it: só as colunas prontas.
- Nomes de itens e espécies seguem no `.tres`; chaves para eles ficam para a tradução.

### Teste manual (fim do Epic 4)

1. Passar por menu, opções, bolsa de combate, ficha e combate procurando texto sem acento ou cortado.
2. Carregar um save antigo e conferir as criaturas.

### References

- [Source: epics.md#Story 4.11]; NFR6; UX-DR25; [Source: EXPERIENCE.md#Voice and Tone]; [Source: DESIGN.md] (`serpent-red`)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Code review pulado a pedido do Project Lead.
- Suíte: 1699 casos, 0 falhas, 0 órfãos (eram 1684).
- **Hash da fumaça atualizado de propósito:** `6dbc93124bba5bb80fe9ffd2192308f3` → `4cb816d1e1483524064681b25e8dac9c`. A causa é o golpe "Uivo Amaldicoado" → "Uivo Amaldiçoado". Prova: devolvendo só esse nome, o hash antigo volta.
- `common/name_match.gd` compara nomes sem acento e sem caixa, para o save antigo ainda achar a habilidade e a espécie.
- Menu, ficha e combate conferidos em captura de janela real em 640×360. Multiplayer com duas instâncias não foi testado.
- O log de combate segue sem acento (ver deferred-work.md).

### File List

- common/creature_factory.gd
- common/name_match.gd
- common/name_match.gd.uid
- data/items/pao_caseiro.tres
- data/items/tocha.tres
- data/items/torta_da_mamae.tres
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- data/species/dragao_do_fim_filhote.tres
- data/species/lobo_sombrio.tres
- data/species/slime.tres
- resources/evolution/exemplo_dragao_do_fim.tres
- resources/passive_trait/garras_do_fim.tres
- resources/passive_trait/rei_do_fim.tres
- scenes/bag_ui/bag_ui.gd
- scenes/bag_ui/creature_sheet.gd
- scenes/combat/combat.gd
- scenes/main_menu/main_menu.gd
- scenes/main_menu/options_menu.gd
- scenes/multiplayer_menu/multiplayer_menu.gd
- systems/save/save_service.gd
- tests/common/test_name_match.gd
- tests/common/test_name_match.gd.uid
- tests/common/test_ui_texts.gd
- tests/common/test_ui_texts.gd.uid
- tests/scenes/test_incubator_ui.gd
- tests/scenes/test_letter_ui.gd
- tests/scenes/test_library_page.gd
- tests/scenes/test_shop_ui.gd
- tests/scenes/test_stable_ui.gd
- tests/systems/economy/test_parents_mail.gd
- tools/smoke/run_smokes.ps1

### Change Log

- 2026-12-24: Story criada.
- 2026-12-24: T1 a T5 concluídas. Status → done.
