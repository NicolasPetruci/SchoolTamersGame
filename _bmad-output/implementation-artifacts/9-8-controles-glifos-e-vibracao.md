---
baseline_commit: e4eb83a
---

# Story 9.8: Controles, glifos e vibração

Status: done

## Story

As a jogador,
I want jogar do meu jeito, no controle ou no teclado,
so that o jogo se adapte a mim.

## Acceptance Criteria

1. O mapa de controles do EXPERIENCE.md vale no jogo todo, e os glifos trocam conforme o último dispositivo usado (UX-DR16).
2. No combate, o analógico direito move a câmera e LT/RT fazem o zoom.
3. O jogo inteiro é jogável só com o controle e só com o teclado (NFR5), inclusive andar pela grade, mirar ataque em área, ver detalhes de célula e efeitos, e as reações do aluno.
4. Tela de remapeamento por esquema (teclado e controle), com detecção de conflito e restaurar padrão (UX-DR17), gravada em `settings.cfg`.
5. Ações destrutivas pedem segurar o botão (UX-DR18): desistir da Provação, soltar criatura, sair do PvP, e apagar ou sobrescrever save, se existirem.
6. Vibração leve no acerto, média no crítico recebido e forte no 20 natural (UX-DR19), com opção de desligar.
7. Controle desconectado pausa com "Reconecte o controle"; no PvP, só o tempo de reação continua (UX-DR21).
8. Tela cheia fica gravada.
9. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [x] **T1. Ações, dispositivo em uso e glifos** (AC: 1)
- [x] **T2. Combate por teclado e controle** (AC: 2, 3)
- [x] **T3. Resto do jogo por teclado e controle** (AC: 3)
- [x] **T4. Remapeamento e configuração** (AC: 4, 8)
- [x] **T5. Segurar para confirmar, vibração e desconexão** (AC: 5, 6, 7)
- [x] **T6. Testes e fechamento** (AC: 9)

## Dev Notes

### Decisões e suposições

- [ASSUMPTION] Glifos próprios em pixel art, no estilo Xbox (A, B, X, Y, LB, RB, LT, RT), com os da PlayStation se o controle detectado for um deles.
- [ASSUMPTION] "Segurar" dura 0,8 s, num lugar só: a 9.9 terá "segurar ou alternar".
- Pendências que entram aqui: papel de detalhes da mochila que não rola no controle; lista completa de efeitos só no mouse; faixa de subida de nível sem rolagem pelo teclado; dica "Passe o mouse" fixa na tela do combate; F11 lido fora do mapa de ações.

### Teste manual (fim do Epic 9)

1. Jogar um dia inteiro só no controle, com uma luta.
2. Trocar uma tecla, criar um conflito e restaurar o padrão.
3. Desligar o controle no meio da luta.

### References

- [Source: epics.md#Story 9.8]; [Source: EXPERIENCE.md] (mapa de controles); [Source: DESIGN.md]

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte, já com a venda de itens: 2604 casos, 0 falhas. Fumaças do solo com o mesmo hash; smoke_pvp OK.
- Uma varredura reprova ação sem teclado ou sem controle e texto com tecla fixa.
- Mudou no controle: A interage (era X) e X abre a bolsa, como no EXPERIENCE.md.
- "Soltar criatura" e "apagar save" não existem no jogo; Fugir (Provação e PvP) e gravar por cima pedem segurar.
- NÃO testado com controle físico: vibração, desconexão real, detecção de PlayStation, folga dos analógicos.

### File List

- _bmad-output/implementation-artifacts/9-8-controles-glifos-e-vibracao.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml

### Change Log

- 2026-12-28: Story criada.
- 2026-12-28: Implementada, testada e concluída (code review dispensado a pedido).
