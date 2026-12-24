---
baseline_commit: 6345081
---

# Story 5.5: Comércio local

Status: done

## Story

As a jogador,
I want comprar o que só existe na região,
so that cada lugar tenha algo próprio.

## Acceptance Criteria

1. **Barraca aberta.** Interagir com a barraca da Vila Allegria abre a loja da região, com o saldo e as seções armas, armaduras, acessórios, itens e ovos.
2. **Só da região.** O estoque e os preços são da região (dado próprio), sem repetir o que a loja do Teo vende.
3. **Compra.** Mesmas regras da loja da escola: cobra pelo Economy, recusa com motivo e nada muda na recusa. O item vai para a Bolsa.
4. **Ovos.** O ovo comprado entra direto na lista da incubadora da escola, com o texto dizendo isso, e choca pelo caminho que já existe.
5. **Equipamento.** Armas, armaduras e acessórios são itens com quem usa (aluno ou criatura), espaço e bônus de atributo, mostrados na descrição. Equipar é da 5.6.
6. **Loja do Teo** continua igual.
7. **Conteúdo conferido.** O validador acusa equipamento sem bônus, estoque com id desconhecido, preço inválido e ovo de espécie que não choca.
8. Teclado, controle e mouse, em 640×360 e 1152×648. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. Equipamento e estoque da região como dados** (AC: 2, 5, 7)
- [x] **T2. Regra da compra para mais de uma loja, com ovos** (AC: 3, 4, 6)
- [x] **T3. A barraca abre a loja** (AC: 1, 8)
- [x] **T4. Fechamento** (AC: 8)

## Dev Notes

### Decisões e suposições

- [ASSUMPTION] Estoque e preços iniciais (mesada de 200 por mês):

| Item | Quem usa e espaço | Bônus | Preço |
|---|---|---|---|
| Arpão de pesca | aluno, arma principal | Combate +1 | 90 |
| Cajado de coral | aluno, arma principal | Magia +1 | 90 |
| Broquel de concha | aluno, arma secundária | Resistência +1 | 70 |
| Colete de couro de arraia | aluno, armadura | Resistência +1 | 90 |
| Colar de búzios | aluno, acessório | Carisma +1 | 60 |
| Anel da maré | aluno, acessório | Sentidos +1 | 60 |
| Garras de coral | criatura, arma principal | Combate +1 | 90 |
| Peitoral de escamas | criatura, armadura | Resistência +1 | 90 |
| Guizo de concha | criatura, acessório | Sentidos +1 | 60 |
| Peixe na brasa | item de cura (Vida) | | 20 |
| Água de coco | item de cura (Vigor) | | 15 |

- [ASSUMPTION] Três ovos à venda, um por base: `litoral_qualquer_1` (slime) 80, `litoral_qualquer_3` (fera) 110, `litoral_qualquer_2` (lobo) 150. Sem limite de estoque; o preço e a incubadora alugada já limitam.
- O ovo da barraca é registrado, como pede a Lei das Criaturas da narrativa.
- Não há venda de itens do jogador, como na loja da escola.

### Teste manual (fim do Epic 5)

1. Comprar um de cada tipo na barraca e conferir a Bolsa e a incubadora.
2. Tentar comprar sem moedas.
3. Conferir que a loja do Teo não mudou.

### References

- [Source: epics.md#Story 5.5]; FR54, FR56; [Source: gdd.md] (M3, Comércio local e Equipamento); [Source: game-architecture.md] (`resources/equipment/`)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Code review pulado a pedido do Project Lead.
- Suíte: 1880 casos, 0 falhas, 0 órfãos (eram 1852). Fumaças OK com o mesmo hash.
- A regra de compra é uma só (`Shop`), com estoque opcional; os testes da loja do Teo passaram sem edição.
- Falha antiga corrigida: A e B do controle não estavam ligados a `ui_accept` e `ui_cancel`, então nenhuma tela confirmava nem voltava pelo controle.
- Um teste de encontro da 5.2 falhava às vezes por causa da rivalidade da 5.4; agora conta inimigos e ajudante.
- Conferido em captura a 640×360. Controle testado por eventos simulados, não com um controle de verdade.

### File List

- common/content_db.gd
- common/game_events.gd
- data/items/agua_de_coco.tres
- data/items/anel_da_mare.tres
- data/items/arpao_de_pesca.tres
- data/items/broquel_de_concha.tres
- data/items/cajado_de_coral.tres
- data/items/colar_de_buzios.tres
- data/items/colete_de_couro_de_arraia.tres
- data/items/garras_de_coral.tres
- data/items/guizo_de_concha.tres
- data/items/peitoral_de_escamas.tres
- data/items/peixe_na_brasa.tres
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- data/regions/region_1/comercio_vila_allegria.tres
- data/regions/region_1/litoral.tres
- project.godot
- resources/equipment/equipment_data.gd
- resources/equipment/equipment_data.gd.uid
- resources/item/item.gd
- resources/region/region_map_data.gd
- resources/region/region_shop_data.gd
- resources/region/region_shop_data.gd.uid
- scenes/notebook/bag_page.gd
- scenes/region/region.gd
- scenes/region/region_npc.gd
- scenes/shop/shop_ui.gd
- systems/economy/shop.gd
- tests/common/test_content_db.gd
- tests/common/test_gamepad_actions.gd
- tests/common/test_gamepad_actions.gd.uid
- tests/fixtures/content/equipment_bad/atributo_ruim.tres
- tests/fixtures/content/equipment_bad/bonus_zero.tres
- tests/fixtures/content/equipment_bad/dono_ruim.tres
- tests/fixtures/content/equipment_bad/escudo_de_bicho.tres
- tests/fixtures/content/equipment_bad/espaco_ruim.tres
- tests/fixtures/content/equipment_bad/sem_bonus.tres
- tests/scenes/test_region_encounters.gd
- tests/scenes/test_region_map.gd
- tests/scenes/test_region_shop.gd
- tests/scenes/test_region_shop.gd.uid
- tests/systems/economy/test_region_shop.gd
- tests/systems/economy/test_region_shop.gd.uid

### Change Log

- 2026-12-24: Story criada.
- 2026-12-24: T1 a T4 concluídas. Status → done.
