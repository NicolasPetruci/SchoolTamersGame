---
baseline_commit: 4f3380a
---

# Story 4.9: Moedas, mesada e loja da escola

Status: done

## Story

As a jogador,
I want ganhar e gastar moedas,
so that eu me prepare para explorar.

## Acceptance Criteria

1. **Estado.** `PlayerData.economy` (`EconomyState`: `coins`, `allowance_notice`) vai para o save em chave opcional, sem subir a versão. Save sem a chave abre com `starting_coins`; valor negativo ou de tipo errado não quebra.
2. **Autoload `Economy`** (sem estado próprio, `data` nulo usa o `GameState.player`): `coins`, `can_afford`, `add_coins`, `spend`, `pay_allowance`. Toda mudança emite `GameEvents.coins_changed(total)`. O saldo nunca fica negativo.
3. **Mesada.** Quando o mês vira (dias 29, 57...), `monthly_allowance` é creditada uma vez, antes do `day_advanced`. Vale também quando o mês vira na volta da região. O hub avisa na fila, uma vez, e o aviso pendente sobrevive ao save.
4. **Combate não dá moedas** (teste de regressão).
5. **Loja do Teo.** O lugar `shop` do hub abre a loja: comida (Vida), líquidos (Vigor), poções (Vida, Vigor, Energia), mapa da cidade, itens básicos (adornos de ovo). Preços e estoque no `BalanceConfig`.
6. **Compra.** Desconta e entrega 1 unidade. Recusa com motivo: sem moedas (diz quantas faltam), item chave que o jogador já tem, pilha cheia (`max_stack`), item fora do estoque. Recusa não muda nada.
7. **Itens de Vigor e Energia** funcionam no Caderno e no combate (bolsa e aluno). Energia recupera as reservas que a criatura usa (`max_value` > 0). Itens antigos seguem iguais.
8. **Aluguel de incubadora** cobra `incubator_rent_cost` (promessa da 3.2). O preço aparece na linha; sem moedas, recusa com o motivo. As já alugadas continuam.
9. **Faixa do calendário** mostra o saldo real e se atualiza por `coins_changed`. A loja mostra o saldo.
10. A loja herda da `ModalScreen` e segue o guia de foco; funciona por teclado, controle e mouse; cabe em 640×360 e 1152×648.
11. Testes gdUnit4. Suíte verde e fumaças com o hash `6dbc93124bba5bb80fe9ffd2192308f3`.

## Tasks / Subtasks

- [x] **T1. Economia e save** (AC: 1, 2, 3, 4)
- [x] **T2. Itens de Vigor e Energia** (AC: 7)
- [x] **T3. Regra da loja e aluguel** (AC: 5, 6, 8)
- [x] **T4. Tela da loja, hub e faixa** (AC: 3, 5, 6, 8, 9, 10)
- [x] **T5. Fechamento** (AC: 11)

## Dev Notes

### Suposições de balanceamento (o GDD deixa em aberto; todas no BalanceConfig)

- `starting_coins` 200 e `monthly_allowance` 200. O aluno começa com a mesada do primeiro mês: sem isso, a primeira incubadora (50) e o mapa da semana 2 só poderiam ser pagos no dia 29.
- Preços: sanduíche 8, prato do dia 18, suco 8, chá gelado 18, Poção de Cura 20, Poção de Vigor 20, Poção de Energia 25, mapa da Vila Allegria 10 (a fala do Teo no narrative-design), adorno 30 (já existia).
- Não há venda de itens (o GDD não decidiu).
- O mapa é item chave; o efeito de revelar a região chega na 5.1.

### Teste manual (fim do Epic 4)

1. Comprar na loja do Teo até faltar dinheiro.
2. Usar um líquido e uma poção de Energia no Caderno e no combate.
3. Alugar uma incubadora e ver o saldo cair.
4. Passar do dia 28 para o 29 e ver a mesada.

### References

- [Source: epics.md#Story 4.9]; FR52; [Source: gdd.md#Economy and Resources]; [Source: project-context.md]

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Code review pulado a pedido do Project Lead (2026-12-24), que também aprovou os valores de balanceamento.
- Suíte: 1645 casos, 0 falhas, 0 órfãos (eram 1605). Fumaças OK com o hash. Loja conferida em janela real em 1152×648 e 640×360; mouse e controle físicos ficam para o teste manual.
- `shop_categories` no BalanceConfig define a seção de cada item: o tipo não distingue comida de poção.
- O menu Intervir não desabilita item de Vigor/Energia sem efeito: a recusa sai no log, sem gastar item nem ação.
- "Pocao de Cura" virou "Poção de Cura". Ícones dos itens novos são provisórios.

### File List

- common/game_events.gd
- data/balance/balance.tres
- data/items/pocao_pequena.tres
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- project.godot
- resources/balance/balance_config.gd
- resources/healing_item/healing_item.gd
- resources/player/player.gd
- scenes/hud/calendar_strip.gd
- scenes/incubator/incubator_ui.gd
- scenes/notebook/bag_page.gd
- scenes/school/school_hub.gd
- systems/calendar/calendar.gd
- systems/combat/combat_controller.gd
- systems/eggs/hatchery.gd
- systems/items/item_use.gd
- systems/save/save_serializer.gd
- tests/common/test_content_db.gd
- tests/scenes/combat/test_combat_victory_xp.gd
- tests/scenes/test_bag_page.gd
- tests/scenes/test_calendar_strip.gd
- tests/scenes/test_incubator_ui.gd
- tests/scenes/test_lesson_flow.gd
- tests/scenes/test_school_hub_warnings.gd
- tests/systems/combat/test_combat_actions.gd
- tests/systems/combat/test_combat_student_action.gd
- tests/systems/items/test_item_use.gd
- data/items/cha_gelado.tres
- data/items/mapa_vila_allegria.tres
- data/items/pocao_de_energia.tres
- data/items/pocao_de_vigor.tres
- data/items/prato_do_dia.tres
- data/items/sanduiche.tres
- data/items/suco_de_frutas.tres
- resources/economy/
- scenes/shop/
- systems/economy/
- tests/scenes/test_shop_ui.gd
- tests/systems/economy/

### Change Log

- 2026-12-24: Story criada. Status → ready-for-dev.
- 2026-12-24: T1 a T5 concluídas. Status → done.
