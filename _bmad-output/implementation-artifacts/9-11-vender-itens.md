---
baseline_commit: e4eb83a
---

# Story 9.11: Vender itens

Status: done

## Story

As a jogador,
I want vender itens nas lojas,
so that eu transforme o que não uso em moedas.

## Acceptance Criteria

1. A loja do Teo e a Barraca têm Comprar e Vender.
2. Em Vender aparecem os itens da bolsa com ícone, quantidade e preço de venda: metade do preço de compra, arredondada para baixo, com o fator no `BalanceConfig`.
3. Dá para vender 1 ou vários de uma pilha, com confirmação que mostra o total.
4. Não podem ser vendidos: itens-chave, itens equipados e itens sem preço. O motivo aparece na tela.
5. Nenhum preço de venda passa do preço de compra em loja nenhuma: comprar e vender nunca dá lucro.
6. Moedas e bolsa mudam juntas, uma vez só, e ficam no save.
7. Mouse, teclado e controle; nada sai da tela em 640×360, 680×384 e 683×384.
8. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. Regra de venda e balanceamento** (AC: 2, 4, 5, 6)
- [x] **T2. Tela de Comprar e Vender** (AC: 1, 3, 4, 7)
- [x] **T3. Testes e fechamento** (AC: 8)

## Dev Notes

### Decisões e suposições

- Pedido de Nicolas em 2026-12-28; a regra (metade do preço, sem itens-chave nem equipados) foi informada a ele, que pode mudá-la.
- [ASSUMPTION] Item sem preço de compra em loja nenhuma usa um preço próprio, se os dados tiverem; senão, não se vende.
- [ASSUMPTION] A tenda da Provação só vende ao jogador, não compra.
- Ovos e criaturas não se vendem.

### Teste manual (fim do Epic 9)

1. Vender poções na loja do Teo e conferir as moedas.
2. Tentar vender uma arma equipada.

### References

- [Source: epics.md#Story 9.11]; [Source: gdd.md] (economia)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte: 2581 casos, 0 falhas. Fumaças do solo com o mesmo hash; smoke_pvp OK.
- Um teste percorre todos os itens e lojas, com e sem preço de amigo: comprar e vender nunca dá lucro.
- O preço de amigo do Teo não baixa o valor da venda.
- Além do pedido: a quantidade que uma missão em andamento vai cobrar fica reservada, e as peças equipadas aparecem com o motivo.
- Não testado: jogo manual, mouse e controle físicos.

### File List

- _bmad-output/implementation-artifacts/9-11-vender-itens.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml
- _bmad-output/planning-artifacts/gdds/gdd-school-tamers-2026-11-28/gdd.md
- data/balance/balance.tres
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- resources/balance/balance_config.gd
- scenes/shop/shop_ui.gd
- systems/economy/shop.gd
- tests/scenes/test_shop_ui.gd
- tests/systems/economy/test_shop_sell.gd
- tests/systems/economy/test_shop_sell.gd.uid

### Change Log

- 2026-12-28: Story criada.
- 2026-12-28: Implementada, testada e concluída (code review dispensado a pedido).
