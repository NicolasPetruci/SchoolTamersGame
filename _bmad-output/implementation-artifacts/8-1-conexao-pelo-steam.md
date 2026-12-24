---
baseline_commit: a8095ad
---

# Story 8.1: Conexão pelo Steam

Status: done

## Story

As a jogador,
I want conectar com outro jogador pelo Steam,
so that eu possa jogar PvP online.

## Acceptance Criteria

1. **Spike:** o GodotSteam 4.24 (GDExtension) carrega na 4.7.2, com `Steam` e `SteamMultiplayerPeer`. (Feito: ver Dev Notes.)
2. **Sala:** com o Steam aberto (AppID 480), um jogador cria uma sala e o outro a vê na lista e entra. A conexão usa `SteamMultiplayerPeer`, quem criou é o host, e a partida da 8.3 roda sem mudar os `@rpc`.
3. **Sem Steam** (fechado, sem conta, extensão ausente): a tela diz o que fazer e deixa tentar de novo. O resto do jogo funciona igual.
4. **Erros:** sala cheia, sala que sumiu, falha ou demora na conexão e cancelar a espera voltam à tela com um texto claro, sem sala aberta esquecida.
5. **ENet fora do fluxo:** a tela do jogo não mostra mais IP. A conexão local continua só em builds de debug, para os testes e para jogar com duas janelas no mesmo PC.
6. Só `systems/net/` conhece o Steam.
7. Testes gdUnit4 com um Steam falso; suíte verde; fumaças com o mesmo hash; a fumaça de dois processos continua passando.

## Tasks / Subtasks

- [x] **T1. SteamService e transporte** (AC: 1, 2, 3, 6)
- [x] **T2. Salas: criar, listar, entrar, cancelar** (AC: 2, 4)
- [x] **T3. Tela do PvP** (AC: 2, 3, 4, 5)
- [x] **T4. Testes e fechamento** (AC: 7)

## Dev Notes

### Spike (2026-12-24)

- Origem: Codeberg oficial, `godotsteam-4.24-gdextension-plugin-4.4.zip` (SHA-256 `d4358888959a03f4df0c71aafbcdca8f34b8cb9d4522aa5c8454f0e9e3debbf7`), licença MIT, autorizado por Nicolas.
- Na 4.7.2 a extensão carrega, `SteamMultiplayerPeer` herda de `MultiplayerPeer` e tem `host_with_lobby` e `connect_to_lobby`. Com o Steam fechado, `steamInitEx(480, false)` devolve `{status = 2, verbal = "Cannot create IPC pipe..."}` sem derrubar o jogo.
- Em `addons/godotsteam/` ficaram só as bibliotecas de Windows e Linux 64 bits. O plugin de editor ficou de fora: ele só procura atualizações na internet.

### Decisões e suposições

- `systems/net/steam_service.gd` é o único que fala com o singleton `Steam`, sempre por `Engine.get_singleton`, para o projeto abrir mesmo sem a extensão. O objeto do Steam é injetável, para os testes.
- O Steam só inicia ao abrir a tela do PvP. Com o AppID 480, iniciar antes mostraria "jogando Spacewar" para quem está no solo. Rever quando houver AppID próprio.
- O AppID 480 é dividido com o mundo todo: as salas levam metadados `game` e `version`, e a lista filtra pelos dois.
- A versão vem de `application/config/version` do projeto.
- [ASSUMPTION] Aqui o jogador escolhe a sala numa lista. A procura automática por liga é da 8.2 e reaproveita estas funções.
- Convite pela lista de amigos do Steam fica para depois.

### Teste manual (fim do Epic 8)

1. Dois PCs, duas contas Steam, Steam aberto nos dois.
2. Um cria a sala, o outro entra, e os dois jogam uma partida.
3. Fechar o Steam e abrir a tela: ver o aviso.

### References

- [Source: epics.md#Story 8.1]; [Source: game-architecture.md] (Networking D1)

## Dev Agent Record

### Agent Model Used

Planejamento e conferência na sessão principal; implementação pelo dev-medio.

### Completion Notes List

- Suíte: 2280 casos, 0 falhas. Fumaças com o mesmo hash; a partida entre dois processos continua passando.
- Testado com um Steam falso e, no Steam de verdade, só o caminho com ele fechado.
- Falta conferir com o Steam aberto: criar e achar a sala (`tools/smoke/smoke_steam.gd`) e uma partida entre dois PCs com duas contas.

### File List

- _bmad-output/implementation-artifacts/8-1-conexao-pelo-steam.md
- _bmad-output/implementation-artifacts/deferred-work.md
- _bmad-output/implementation-artifacts/sprint-status.yaml
- addons/godotsteam/godotsteam.gdextension
- addons/godotsteam/godotsteam.gdextension.uid
- addons/godotsteam/license.md
- addons/godotsteam/linux64/libgodotsteam.linux.template_debug.x86_64.so
- addons/godotsteam/linux64/libgodotsteam.linux.template_release.x86_64.so
- addons/godotsteam/linux64/libsteam_api.so
- addons/godotsteam/readme.md
- addons/godotsteam/win64/libgodotsteam.windows.template_debug.x86_64.dll
- addons/godotsteam/win64/libgodotsteam.windows.template_release.x86_64.dll
- addons/godotsteam/win64/steam_api64.dll
- common/network_manager.gd
- data/localization/ui.csv
- data/localization/ui.pt_BR.translation
- project.godot
- scenes/multiplayer_menu/multiplayer_menu.gd
- systems/net/steam_service.gd
- systems/net/steam_service.gd.uid
- tests/scenes/pvp/test_multiplayer_menu.gd
- tests/scenes/pvp/test_multiplayer_menu.gd.uid
- tests/systems/net/fake_steam.gd
- tests/systems/net/fake_steam.gd.uid
- tests/systems/net/test_steam_service.gd
- tests/systems/net/test_steam_service.gd.uid
- tools/smoke/README.md
- tools/smoke/smoke_steam.gd
- tools/smoke/smoke_steam.gd.uid

### Change Log

- 2026-12-24: Story criada.
- 2026-12-24: Implementada, testada e concluída (code review dispensado a pedido).
