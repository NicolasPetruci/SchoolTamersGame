---
baseline_commit: 0e605a6
---

# Story 9.10: Luz por período e lanterna

Status: done

## Story

As a jogador,
I want que a luz mude com o período e que meu aluno leve uma lanterna,
so that eu sinta a passagem do dia.

## Acceptance Criteria

1. **Manhã:** a escola e a região ficam claras, e o aluno não emite luz.
2. **Tarde:** tom dourado, um pouco mais escuro; luz fraca em volta do aluno.
3. **Noite:** mapa escuro; luz forte em volta do aluno, com as sombras de hoje.
4. A troca de período muda a luz aos poucos; carregar um jogo ou trocar de mapa já abre na luz certa.
5. O aluno leva uma lanterninha visível, que balança ao andar, de frente e de costas: apagada de manhã, acesa à tarde e à noite.
6. Depois de luta, Provação, PvP, aula ou Caderno, a luz do mapa volta certa. A luz do combate não muda.
7. À noite, nomes, placas, NPCs, balões e caminhos continuam legíveis.
8. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. Ambiente por período, igual nos mapas** (AC: 1, 2, 3, 4, 6)
- [x] **T2. Luz do aluno por período** (AC: 1, 2, 3, 6)
- [x] **T3. Lanterna no sprite e no item** (AC: 5)
- [x] **T4. Legibilidade, testes e fechamento** (AC: 7, 8)

## Dev Notes

### Decisões e suposições

- Pedido de Nicolas em 2026-12-28.
- [ASSUMPTION] O item inicial "Tocha" (id `tocha`) passa a se chamar "Lanterna", com ícone de lanterna. O id fica igual, para os saves antigos valerem.
- [ASSUMPTION] Lampiões e janelas dos cenários podem acender à noite, se couber sem pesar.
- Medir o tempo de quadro à noite e comparar com a 9.3.

### Teste manual (fim do Epic 9)

1. Andar na escola e no litoral de manhã, à tarde e à noite.
2. Dizer se a noite está escura demais ou clara demais.

### References

- [Source: epics.md#Story 9.10]; [Source: gdd.md#Art Style] (iluminação)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte, já com o conserto das telas: 2567 casos, 0 falhas. Fumaças do solo com o mesmo hash; smoke_pvp OK.
- Valores dos três períodos num lugar só (scenes/common/map_light.gd).
- O item "Tocha" virou "Lanterna"; o id não mudou.
- Tempo de quadro médio: até 1,25 ms (litoral à noite).
- Não testado: jogo manual, save real carregado à noite.

### File List

- _bmad-output/implementation-artifacts/9-10-luz-por-periodo-e-lanterna.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml

### Change Log

- 2026-12-28: Story criada.
- 2026-12-28: Implementada, testada e concluída (code review dispensado a pedido).
