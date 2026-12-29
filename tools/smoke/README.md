# Fumaças do combate

Scripts `-s` (`extends SceneTree`) que abrem o jogo sem janela e jogam lutas
inteiras. Servem de rede de segurança para refatorações do combate (Epic 1).

| Script | O que faz | Passa quando |
|---|---|---|
| `smoke_seed.gd` | Luta de debug (tecla C) com `Dice.world.seed = 777`, jogador sempre defende; imprime o hash do log | Hash igual em duas rodadas e igual ao esperado em `run_smokes.ps1` |
| `smoke_attack.gd` | Jogador ataca (Técnica se der, senão básico) até a luta acabar; `-- bump` usa um encontro de esbarrão | Imprime "fim apos" |
| `smoke_bump.gd` | Amostra 200 encontros (tamanhos e mistos) e joga um esbarrão até o fim | Imprime "encontro terminou" |
| `smoke_rolls.gd` | Confere o texto das rolagens (acerto, iniciativa) | Imprime linhas "SMOKE ROLL" |
| `smoke_popup_end.gd` | Popup do dado some depois do fim da luta | "popups na raiz = 0" |
| `smoke_pvp.gd` | Partida 1v1 entre dois processos em 127.0.0.1 (porta 18931), cada um com APPDATA próprio; os dois usam item e trocam pela bolsa; compara arena, cada estado (com efeitos e durações), rolagens e o save, e confere que a bolsa e a reserva do host não chegam ao cliente. `-- queda` derruba o cliente no meio; `-- recusa` e `-- versao` conferem o texto de cada recusa | "SMOKE PVP: OK" |

`smoke_steam.gd` é opcional e fica fora do `run_smokes.ps1`: com o Steam aberto,
inicia (AppID 480), cria uma sala, acha-a na lista e sai; com o Steam fechado,
diz o motivo e termina com código 0.

`smoke_build.gd` (Story 10.10) confere o pacote exportado por fora, com
`--main-pack`, sem pôr argumento de teste no jogo. Quem a roda é o
`tools/build/build.ps1`.

Rodar todas, na raiz do projeto:

```powershell
powershell -ExecutionPolicy Bypass -File tools/smoke/run_smokes.ps1 -Godot "C:\caminho\Godot_v4.7.2-stable_win64_console.exe"
```

Uma só:

```powershell
& "C:\caminho\Godot_v4.7.2-stable_win64_console.exe" --headless --path . -s tools/smoke/smoke_seed.gd
```

Notas:

- No modo `-s`, o script compila antes dos autoloads existirem: não citar
  `class_name` que dependa de autoload no topo (ex.: `EncounterBuilder`);
  carregar com `load("res://...")` dentro do `_process`.
- O hash muda quando o jogo muda de propósito (ex.: Story 1.9, IA com
  Técnicas). Atualizar `$ExpectedHash` no `run_smokes.ps1` e registrar o novo
  valor no Dev Agent Record da história.
- `smoke_bump.gd` não tem seed fixo: o número de turnos varia a cada rodada.

## O mês inteiro (Story 10.9)

`month/` joga a v1.0 pelas telas: criação do aluno, escola, vila, lutas, os
beats, o cartão do fim, título e "Continuar", com save e recarga do disco a cada
dia. Perfis: `cuidadoso`, `descuidado`, `explorador`, `sem_ovo`, `ovo_chocado`.
Os atalhos do roteiro (andar, vencer ou perder uma luta, fechar o processo) estão
todos no fim de `month/bot.gd`. Não julga ritmo, clareza nem diversão.

```powershell
powershell -ExecutionPolicy Bypass -File tools/smoke/month/run_month.ps1 -Godot "C:\caminho\Godot_v4.7.2-stable_win64_console.exe"
```
