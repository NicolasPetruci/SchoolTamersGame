---
baseline_commit: 2a66540
---

# Story 10.10: Export e Steam

Status: done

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

- [x] **T1. Preset, exclusões e teclas de teste** (AC: 1, 4, 5, 6)
- [x] **T2. Gerar e conferir a build** (AC: 2, 3): precisa dos modelos de exportação do Godot
- [x] **T3. SteamPipe e passo a passo** (AC: 7): o envio precisa da conta de Nicolas
- [x] **T4. Testes e fechamento** (AC: 8)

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

- Suíte: 2790 casos, 0 falhas. Fumaças do solo com o mesmo hash.
- `tools/build/build.ps1` gerou a build 0.10.0 completa (cerca de 117 MB) e conferiu o pacote: 180 `.tres` iguais aos do projeto, sons, imagens, idiomas, salvar e carregar, luta com o mesmo hash.
- Achado: a conversão de `.tres` para binário na exportação estragava 24 espécies. Desligada em `project.godot`, com teste e conferência em toda build.
- O `.exe` abre sem o Steam em 5,9 s na primeira vez e 2,8 s depois (RTX 2060, computador de desenvolvimento, que já tinha o cache de shaders do driver).
- Uma cópia de teste exportada em release, com o roteiro da 10.9 dentro, jogou o mês inteiro em 4 perfis sem falha; capturas da noite e da lanterna conferidas.
- Modelos de exportação 4.7.2 baixados com o OK de Nicolas, com o SHA-512 oficial conferido; só os de Windows x86_64 foram instalados.
- **O envio ao Steam não foi feito**: depende da conta, da taxa e do AppID de Nicolas. O jogo ainda usa o 480 de testes.
- Não testado: som ouvido, outro PC sem o Godot, GTX 660, teclas de teste apertadas à mão na build, instalação pelo Steam.

### File List

- _bmad-output/implementation-artifacts/10-10-export-e-steam.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml
- assets/icon/icon.ico
- assets/icon/icon.png
- assets/icon/icon.png.import
- common/build_flags.gd
- common/build_flags.gd.uid
- common/network_manager.gd
- docs/publicar-no-steam.md
- export_presets.cfg
- project.godot
- scenes/debug/debug_overlay.gd
- scenes/main/main.gd
- scenes/multiplayer_menu/multiplayer_menu.gd
- scenes/repertoire/repertoire_ui.gd
- scenes/school/school_hub.gd
- tests/common/test_build.gd
- tests/common/test_build.gd.uid
- tools/art/build_icon.gd
- tools/art/build_icon.gd.uid
- tools/build/build.ps1
- tools/build/steam/app_build.vdf
- tools/build/steam/depot_build.vdf
- tools/smoke/README.md
- tools/smoke/smoke_build.gd
- tools/smoke/smoke_build.gd.uid

### Change Log

- 2026-12-29: Story criada.
- 2026-12-29: Implementada, testada e concluída (code review dispensado a pedido).
