---
baseline_commit: d3f82ea
---

# Story 10.9: O mês inteiro sem quebrar

Status: in-progress

## Story

As a jogador,
I want jogar o mês inteiro sem perder nada,
so that eu confie no jogo.

## Acceptance Criteria

1. Um roteiro automático joga do Dia 1 ao fecho da v1.0 pelas telas de verdade, salvando e recarregando todos os dias, sem erro de script, travamento nem save corrompido (NFR4).
2. O roteiro roda com vários perfis: cuidadoso, descuidado (perde, falta, é punido), explorador, sem segundo ovo e com ovo já chocado.
3. A cada save, o que foi gravado e recarregado é igual, e as regras que nunca podem quebrar são conferidas (dia, moedas, ovos, criaturas, beats em ordem e uma vez só).
4. Fechar o jogo em momentos ruins (durante cena, luta, viagem e gravação) não perde o save anterior.
5. Os 12 beats da história acontecem em todos os perfis, ou o motivo de não acontecerem está escrito.
6. Os problemas pequenos são corrigidos aqui, com teste; os grandes viram stories.
7. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [ ] **T1. O roteiro automático e os perfis** (AC: 1, 2, 5)
- [ ] **T2. Conferências de save e de regras** (AC: 3, 4)
- [ ] **T3. Corrigir o que aparecer** (AC: 6)
- [ ] **T4. Testes, relatório e fechamento** (AC: 7)

## Dev Notes

- O roteiro automático não substitui a partida manual de Nicolas: não julga ritmo, clareza nem diversão.

### Teste manual

1. Jogar um mês inteiro, salvando todo dia.

### References

- [Source: epics.md#Story 10.9]

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

### File List

### Change Log

- 2026-12-29: Story criada.
