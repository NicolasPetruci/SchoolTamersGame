---
baseline_commit: 2c798b8
---

# Story 10.6: Os 10 documentos de lore

Status: in-progress

## Story

As a jogador,
I want achar documentos pelo mundo,
so that eu descubra os segredos da ilha.

## Acceptance Criteria

1. Os 10 documentos da tabela "Found Documents" do `narrative-design.md` existem como dado e, achados, ficam na aba Biblioteca do Caderno (FR67).
2. Os documentos 1 e 2 (bilhete e carta dos pais) já chegam pela história e aparecem na Biblioteca, sem duplicar. O 10 (bilhete amassado) fica pronto como dado, e a Story 10.4 o entrega.
3. Os documentos 3 a 9 se acham nos lugares da tabela, são opcionais e só dão lore: nenhum bônus, nenhuma trava.
4. A leitura acontece num papel com o visual do documento, com rolagem, texto maior, teclado, controle e mouse.
5. A Biblioteca mostra os achados e quantos faltam, sem revelar títulos nem conteúdo dos que faltam.
6. O que foi achado fica no save; saves antigos abrem.
7. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [ ] **T1. Dado, regra e save** (AC: 1, 2, 6)
- [ ] **T2. Textos dos documentos** (AC: 1)
- [ ] **T3. Achar no mundo** (AC: 3)
- [ ] **T4. Leitura e Biblioteca** (AC: 4, 5)
- [ ] **T5. Testes e fechamento** (AC: 7)

## Dev Notes

- [ASSUMPTION] Biblioteca, Observatório, Direção e Sala de Ciências ainda não têm interior: o documento se acha interagindo com o lugar no pátio da escola.
- Os textos são primeira versão; Nicolas revisa.

### Teste manual

1. Achar um documento em cada lugar e reler na Biblioteca.

### References

- [Source: epics.md#Story 10.6]; [Source: narrative-design.md] ("Found Documents", "History and Backstory")

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

### File List

### Change Log

- 2026-12-29: Story criada.
