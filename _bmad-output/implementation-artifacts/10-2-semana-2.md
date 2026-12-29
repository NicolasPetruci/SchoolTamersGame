---
baseline_commit: f4afa96
---

# Story 10.2: Semana 2 — a vila, o segundo ovo e a noite com Sadal

Status: done

## Story

As a jogador,
I want sair pela primeira vez e conhecer a vila,
so that a exploração e a escola se liguem.

## Acceptance Criteria

1. Beat 6, primeira saída: no Dia 8 de manhã, uma cena na escola convida a sair e apresenta o mapa do Teo. Na primeira chegada ao litoral, uma cena curta apresenta a Vila Allegria.
2. Beat 7, segundo ovo: no Dia 9 à tarde, a Agatha pede ajuda e oferece a missão `agatha_segundo_ovo`, que já existe. Cumprida, o ovo vai para a incubadora.
3. Beat 8, noite com o Prof. Sadal: no Dia 11, no toque de recolher, a conversa franca sobre pesquisa e esgotamento.
4. Cada cena toca uma vez, na data fixa, com pular e acelerar, usando o executor da 10.1 (FR64).
5. Nada trava quem já foi à vila, já fez a missão ou já tem amizade com a Agatha: a cena se adapta ou não toca.
6. O segundo ovo da história fica identificado no save, para a Semana 4.
7. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. Primeira saída e chegada à vila** (AC: 1, 4, 5)
- [x] **T2. A missão da Agatha na história** (AC: 2, 5, 6)
- [x] **T3. A noite com o Prof. Sadal** (AC: 3, 4)
- [x] **T4. Testes e fechamento** (AC: 7)

## Dev Notes

- [ASSUMPTION] O cais continua aberto desde o Dia 1: a história convida, não tranca.
- [ASSUMPTION] A missão da Agatha, aceita pela história, não exige nível de amizade. O caminho antigo, pela amizade, continua valendo e não dá o ovo duas vezes.
- O segundo ovo pode chocar antes da Semana 4: guardar quem ele é (ovo ou criatura) para a 10.4 decidir.

### Teste manual

1. Jogar do Dia 8 ao Dia 11 e cumprir a missão da Agatha.

### References

- [Source: epics.md#Story 10.2]; [Source: narrative-design.md] (beats 6 a 8, "A noite com o Prof. Sadal")

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte, já com a main: 2699 casos, 0 falhas. Fumaças do solo com o mesmo hash; smoke_pvp OK.
- Falas para revisão de Nicolas em `10-2-falas.md`.
- O segundo ovo leva `story_id = &"segundo_ovo"` no ovo e na criatura; consulta por `StoryRules.second_egg(data)`.
- A noite com o Sadal não gasta o período nem a conversa da noite.
- Corrigidos da 10.1: prédios cortados na aula e cena de nascimento que podia repetir.
- Não testado: jogo manual e controle físico.

### File List

- _bmad-output/implementation-artifacts/10-2-semana-2.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml

### Change Log

- 2026-12-29: Story criada.
- 2026-12-29: Implementada, testada e concluída (code review dispensado a pedido).
