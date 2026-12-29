---
baseline_commit: 0fbbc3e
---

# Story 10.8: Desempenho e carregamento

Status: done

## Story

As a jogador,
I want o jogo leve e rápido,
so that ele rode bem no meu PC.

## Acceptance Criteria

1. Há uma medição repetível, em janela real, do tempo de quadro (CPU e GPU) num combate 20×20 com 5 unidades e luzes Lit, no pátio e no litoral, de dia e à noite. A meta é 16,6 ms na máquina de referência (NFR1, NFR3).
2. O overlay F3 mostra tempo de quadro, e o `Log` registra em INFO o tempo de iniciar, carregar save e entrar em região. A meta é 20 s (NFR2).
3. Os maiores custos medidos são reduzidos sem mudar o visual nem as regras. Cada mudança traz o número de antes e o de depois.
4. O erro de log `GDScript::fit` (tela liberada antes do ajuste adiado) some.
5. O que só a máquina de referência confirma fica escrito como teste manual, com passos.
6. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. Medição e registro dos tempos** (AC: 1, 2)
- [x] **T2. Reduzir os maiores custos** (AC: 3)
- [x] **T3. Corrigir o erro de log** (AC: 4)
- [x] **T4. Testes, resultados e fechamento** (AC: 5, 6)

## Dev Notes

- A GTX 660 não está disponível: os números daqui são deste PC e não provam a meta na máquina de referência.

### Teste manual

1. Ligar o F3 num combate 20×20 à noite, na máquina mais fraca disponível, e anotar o tempo de quadro.

### References

- [Source: epics.md#Story 10.8]; [Source: game-architecture.md] (orçamento de desempenho, overlay F3)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte, já com a main: 2750 casos, 0 falhas. Fumaças do solo com o mesmo hash.
- Medido num Ryzen 7 5700X com RTX 2060: primeira abertura de 47,0 s para 7,3 a 7,5 s; quadro mediano do combate em 1,3 ms.
- Causa da abertura lenta: o Lit compilava 64 shaders. `lit_precompile.cfg` lista só os usados.
- Se o jogo passar a usar outro recurso do Lit, atualizar `lit_precompile.cfg`.
- A meta na GTX 660 não foi verificada; passos em `10-8-medicoes.md`.

### File List

- _bmad-output/implementation-artifacts/10-8-desempenho-e-carregamento.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml

### Change Log

- 2026-12-29: Story criada.
- 2026-12-29: Implementada, testada e concluída (code review dispensado a pedido).
