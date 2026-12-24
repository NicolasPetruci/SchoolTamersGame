---
baseline_commit: 4caf83a
---

# Story 5.6: Equipamento do aluno e da criatura

Status: done

## Story

As a jogador,
I want equipar o aluno e as criaturas,
so that eu fique mais forte.

## Acceptance Criteria

1. **Espaços do aluno:** 1 armadura, 1 arma principal, 1 arma secundária e 2 acessórios.
2. **Espaços da criatura:** 1 armadura, 1 arma principal e 1 acessório.
3. **Equipar e tirar.** A peça sai da Bolsa ao equipar e volta ao tirar ou trocar. Nada se perde nem se duplica. Peça de aluno não entra em criatura, nem o contrário, nem em espaço errado.
4. **Na luta.** O bônus soma ao atributo em tudo que a luta usa (acerto, dano, defesa, iniciativa, testes do aluno, Apaziguar). O atributo base não muda, e distribuir pontos continua olhando só para ele.
5. **Tela.** A aba Criaturas do Caderno mostra o aluno e o time; ao escolher um, os espaços dele; ao escolher um espaço, as peças da Bolsa que servem e "Tirar". Atributos aparecem com o bônus à parte.
6. **Save.** O equipamento é salvo. Save antigo abre sem nada equipado. Peça que saiu do conteúdo some com aviso; peça que não cabe mais no espaço volta para a Bolsa.
7. **Sem equipamento, nada muda:** as lutas de sempre têm a mesma sequência; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).
8. Teclado, controle (A e B) e mouse, em 640×360 e 1152×648. Testes gdUnit4 e suíte verde.

## Tasks / Subtasks

- [x] **T1. Espaços e serviço de equipar** (AC: 1, 2, 3)
- [x] **T2. Bônus nas regras da luta** (AC: 4, 7)
- [x] **T3. Save** (AC: 6)
- [x] **T4. Aba Criaturas do Caderno** (AC: 5, 8)
- [x] **T5. Fechamento** (AC: 7, 8)

## Dev Notes

### Decisões e suposições

- [ASSUMPTION] O bônus passa do teto de +5 do atributo base: o teto é do atributo, não da soma. Senão a peça não valeria nada para quem já está no teto.
- [ASSUMPTION] Sem restrição por classe, raça ou nível: qualquer aluno usa qualquer arma. Dois acessórios iguais podem ser usados juntos, se houver dois na Bolsa.
- [ASSUMPTION] A criatura leva o equipamento para o estábulo e para o confisco, e volta com ele. A aba mostra só o time; para tirar a peça de uma criatura do estábulo, é preciso trazê-la ao time.
- Equipamento só muda fora da luta (o Caderno não abre em combate).
- O bestiário, os ataques e a evolução na aba Criaturas não são desta story.
- Peça visível no aluno é do Epic 9 (arte).

### Teste manual (fim do Epic 5)

1. Comprar peças na barraca, equipar no aluno e numa criatura e conferir os atributos.
2. Lutar e ver o bônus na conta do dado.
3. Trocar, tirar, salvar e carregar.

### References

- [Source: epics.md#Story 5.6]; FR6, FR56; [Source: gdd.md] (Equipamento); [Source: game-architecture.md] (`resources/equipment/` + `CombatRules`); [Source: EXPERIENCE.md] (Caderno, aba 3)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Code review pulado a pedido do Project Lead.
- Suíte: 1918 casos, 0 falhas, 0 órfãos (eram 1880). Fumaças OK com o mesmo hash.
- O bônus entra num ponto só para a criatura (`CombatUnit.get_attribute`) e num só para o aluno (`_student_attribute`).
- No save, peça que não cabe mais, ou de criatura cuja espécie saiu do conteúdo, volta para a Bolsa.
- `page_style.gd` saiu da página da Bolsa para as duas páginas usarem o mesmo estilo.
- Conferido em captura a 640×360. Mouse e controle testados por eventos simulados.

### File List

- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- resources/creature/creature.gd
- resources/equipment/equipment_data.gd
- resources/student/student_data.gd
- scenes/bag_ui/creature_sheet.gd
- scenes/notebook/bag_page.gd
- scenes/notebook/creatures_page.gd
- scenes/notebook/creatures_page.gd.uid
- scenes/notebook/notebook_ui.gd
- scenes/notebook/page_style.gd
- scenes/notebook/page_style.gd.uid
- systems/combat/combat_controller.gd
- systems/combat/combat_unit.gd
- systems/progression/equipment_service.gd
- systems/progression/equipment_service.gd.uid
- systems/save/save_serializer.gd
- tests/scenes/test_creatures_page.gd
- tests/scenes/test_creatures_page.gd.uid
- tests/scenes/test_notebook_pages.gd
- tests/scenes/test_region_shop.gd
- tests/systems/combat/test_combat_equipment.gd
- tests/systems/combat/test_combat_equipment.gd.uid
- tests/systems/progression/test_equipment_service.gd
- tests/systems/progression/test_equipment_service.gd.uid
- tests/systems/save/test_equipment_save.gd
- tests/systems/save/test_equipment_save.gd.uid

### Change Log

- 2026-12-24: Story criada.
- 2026-12-24: T1 a T5 concluídas. Status → done.
