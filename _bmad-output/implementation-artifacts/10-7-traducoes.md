---
baseline_commit: d9fe2be
---

# Story 10.7: Traduções em inglês e italiano

Status: done

## Story

As a jogador,
I want jogar em inglês ou italiano,
so that mais pessoas joguem.

## Acceptance Criteria

1. O idioma se escolhe em Opções (PT, EN, IT), vale na hora em todas as telas e fica guardado. O padrão segue sendo o português.
2. `ui.csv` e `dialogue.csv` têm EN e IT completos, com as mesmas variáveis e marcações do português. Os nomes italianos de lugares, casas e escolas são iguais em todos os idiomas (NFR6).
3. Um glossário comum fixa os termos do jogo nos três idiomas.
4. O texto escrito dentro do código ou dos dados, fora dos CSV, também muda de idioma.
5. Nenhuma tela corta texto com até 30% a mais de largura, em 640×360, 680×384 e 683×384.
6. Um teste falha se faltar tradução, variável ou marcação.
7. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. Escolha de idioma e glossário** (AC: 1, 3, 4)
- [x] **T2. Traduzir a interface e as cenas** (AC: 2)
- [x] **T3. Traduzir os diálogos** (AC: 2)
- [x] **T4. Textos que não cabem** (AC: 5)
- [x] **T5. Testes e fechamento** (AC: 6, 7)

## Dev Notes

- Tradução feita por IA: vale revisão de falantes nativos antes de vender nesses idiomas.
- As falas do confronto final (10.5) chegam depois e se traduzem no fechamento.

### Teste manual

1. Trocar o idioma no meio do jogo e conferir Caderno, loja, luta, diálogo e uma cena.

### References

- [Source: epics.md#Story 10.7]; [Source: narrative-design.md] (idiomas)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte, já com o confronto: 2770 casos, 0 falhas. Fumaças do solo com o mesmo hash; smoke_pvp OK.
- `common/loc.gd` traduz na exibição o texto que vive em dados e código; o save segue em português.
- Texto novo entra com EN e IT: `test_translations.gd` falha se faltar tradução, variável ou marcação.
- Glossário em `10-7-glossario.md`; o confronto nas três línguas em `10-7-confronto-traduzido.md`.
- Não testado: jogo manual nos outros idiomas e PvP entre dois idiomas.

### File List

- _bmad-output/implementation-artifacts/10-7-traducoes.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml

### Change Log

- 2026-12-29: Story criada.
- 2026-12-29: Implementada, testada e concluída (code review dispensado a pedido).
