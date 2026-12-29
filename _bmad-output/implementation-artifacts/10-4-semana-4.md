---
baseline_commit: edebf01
---

# Story 10.4: Semana 4 — os sumiços e as pistas

Status: done

## Story

As a jogador,
I want descobrir que os ovos estão sumindo,
so that a tensão suba até o confronto.

## Acceptance Criteria

1. Dia 22, manhã: colegas relatam ovos desaparecidos.
2. Dia 24, manhã: a cena da incubadora arrombada. O segundo ovo do jogador some, e o bilhete amassado (documento 10) aparece com o destaque `serpent-red` (FR64).
3. Dias 25 e 26: as pistas. Ícaro, Guto e a Profa. Shaula ajudam a ligar os sumiços aos rivais.
4. O que some depende do segundo ovo:
   - ainda não chocou: ele some e fica guardado para voltar na 10.5, com os mesmos dados;
   - já chocou, nunca existiu ou é desconhecido: some um ovo da Agatha, que ela tinha deixado com o aluno. Nada do jogador se perde.
5. Nenhum outro ovo, criatura, adorno ou moeda do jogador muda.
6. Cada cena toca uma vez, pode ser pulada ou acelerada, e resiste a salvar, carregar, punição e viagem.
7. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. Os relatos** (AC: 1, 6)
- [x] **T2. A incubadora arrombada e o que some** (AC: 2, 4, 5, 6)
- [x] **T3. As pistas** (AC: 3, 6)
- [x] **T4. Testes e fechamento** (AC: 7)

## Dev Notes

- [ASSUMPTION] As datas acima; o confronto (10.5) fica no Dia 28 à noite.
- [ASSUMPTION] O ovo que some é o da Agatha quando o jogador não tem o segundo ovo por chocar: ninguém perde criatura já nascida.
- O documento 10 vem da Story 10.6, feita em paralelo.

### Teste manual

1. Jogar do Dia 22 ao 26 com o segundo ovo por chocar; em outro save, já chocado.

### References

- [Source: epics.md#Story 10.4]; [Source: narrative-design.md] (beats 10 e 11)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte, já com a main: 2744 casos, 0 falhas. Fumaças do solo com o mesmo hash.
- Falas para revisão de Nicolas em `10-4-falas.md`.
- Regra do roubo em `systems/story/egg_theft.gd`; `EggTheft.give_back(player)` devolve uma vez só.
- O bilhete amassado vai para a Biblioteca do Caderno, vendo ou pulando a cena.
- Saves que já passaram do Dia 24 não recebem o arrombamento nem as pistas.
- Não testado: jogo manual e controle físico.

### File List

- _bmad-output/implementation-artifacts/10-4-semana-4.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml

### Change Log

- 2026-12-29: Story criada.
- 2026-12-29: Implementada, testada e concluída (code review dispensado a pedido).
