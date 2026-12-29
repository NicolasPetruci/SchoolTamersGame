---
baseline_commit: 2a66540
---

# Story 10.10: Export e Steam

Status: in-progress

## Story

As a jogador,
I want instalar o jogo pelo Steam,
so that eu possa jogar.

## Acceptance Criteria

1. Um preset "Windows Desktop x86_64" versionado gera a build, sem o gdUnit4, os testes, as ferramentas nem os documentos do projeto (NFR8).
2. Um comando único gera a build numa pasta fora do repositório, com nome, ícone e versão do jogo.
3. A build abre, cria um jogo, salva, carrega e entra numa luta, sem erro de script, com os três idiomas, os sons e as luzes; a primeira abertura segue rápida.
4. Teclas de teste (N, P e outras) e o F3 não funcionam na build de venda.
5. O jogo funciona sem o Steam aberto; só o multiplayer pede o Steam.
6. O AppID fica num lugar só, para trocar o 480 pelo do jogo.
7. Os arquivos do SteamPipe ficam prontos, com um passo a passo. O envio é feito por Nicolas, na conta dele.
8. Testes gdUnit4; suíte verde; fumaças com o mesmo hash (`4cb816d1e1483524064681b25e8dac9c`).

## Tasks / Subtasks

- [ ] **T1. Preset, exclusões e teclas de teste** (AC: 1, 4, 5, 6)
- [ ] **T2. Gerar e conferir a build** (AC: 2, 3): precisa dos modelos de exportação do Godot
- [ ] **T3. SteamPipe e passo a passo** (AC: 7): o envio precisa da conta de Nicolas
- [ ] **T4. Testes e fechamento** (AC: 8)

## Dev Notes

- Baixar os modelos de exportação exige o OK de Nicolas.
- Publicar no Steam exige o OK de Nicolas na hora.

### Teste manual

1. Instalar a build num PC sem o Godot e jogar 15 minutos.

### References

- [Source: epics.md#Story 10.10]; [Source: game-architecture.md] (Build, Distribuição)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

### File List

### Change Log

- 2026-12-29: Story criada.
