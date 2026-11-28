# Investigação: efeitos persistentes no CreatureData e líder sem vida entrando em combate

## Hand-off Brief

1. **O que aconteceu.** Uma derrota deixa a criatura domada com vida 0, e todo esbarrão seguinte vira derrota instantânea que ainda apaga o monstro (bug real, acontece hoje); os 5 efeitos que escrevem no `CreatureData` vazam para a criatura e para o save por 5 caminhos sem reversão (bug real, latente: nenhum conteúdo os usa).
2. **Onde o caso está.** Concluído com confiança High no código; causa raiz confirmada por leitura, com planos de reprodução R1–R5 ainda não executados.
3. **O que é preciso a seguir.** Rodar R1 (2 minutos, determinístico) para confirmar H2 em execução e então abrir a correção dos dois mecanismos.

## Case Info

| Field            | Value |
| ---------------- | ----- |
| Ticket           | N/A |
| Date opened      | 2026-11-28 |
| Status           | Concluded |
| System           | Godot 4.7, GDScript, Windows 11; branch `main` @ 74a22bd |
| Evidence sources | Código-fonte, `.tres` de conteúdo, git log, 1 save real; sem logs de execução, sem testes |

## Problem Statement

Pedido do usuário (verbatim): "Investigue os riscos listados em docs/architecture.md seção 11, começando pelos efeitos que alteram o CreatureData persistente (Camuflagem, Aceleração/Lentidão, Sobremana/Sobrevigor) quando o combate termina antes de expirarem, e pela criatura líder com vida 0 entrando em combate. Quero saber o que é bug real e como reproduzir."

## Evidence Inventory

| Source | Status | Notes |
| ------ | ------ | ----- |
| Código-fonte (`scenes/combat/combat.gd`, `combat_unit.gd`, `scenes/main/main.gd`, `resources/creature/creature.gd`, `common/save_manager.gd`) | Available | Lido integralmente na sessão de documentação de 2026-11-28 |
| Conteúdo `.tres` (`resources/**`) | Available | Determina se algum conteúdo existente dispara os efeitos |
| Save real do usuário | Available | `%APPDATA%\Godot\app_userdata\School Tamers\saves\slot_0.tres`, gravado 2026-08-23 16:58 (`saved_at_unix = 1787515094`). 1 criatura: Fagulha Nv 4, XP 460, vida 24/26, vigor máx. 15, mana máx. 30, `dodge_class = 11`, `max_dodges = 2`, `movement` ausente (= padrão 3) |
| Logs de execução | Missing | Godot não grava log de combate em disco; o log é só em memória (`log_lines`) |
| Testes automatizados | Missing | Projeto não tem framework de teste |
| Issue tracker | Missing | `gh issue list` não retornou nada para o repositório |
| Análise estática | Missing | Nenhum linter/analisador configurado |
| Histórico de versão | Available | Efeitos de Guarda e `start_combat` com `player_creatures[0]` vêm de `bc3aa6c` e `6e5a93f` (2026-08-23); `_swap_active_creature` vem de `6e5a93f` |

## Investigation Backlog

| # | Path to Explore | Priority | Status | Notes |
| - | --------------- | -------- | ------ | ----- |
| 1 | Aplicação e reversão dos 5 efeitos que mutam `CreatureData` | High | Done | Findings 1–2 |
| 2 | Caminhos em que o combate termina sem reverter | High | Done | Finding 3 |
| 3 | O time do jogador é cópia ou referência? | High | Done | Finding 4 — referência |
| 4 | Algum conteúdo existente dispara esses efeitos? | High | Done | Finding 6 — nenhum |
| 5 | Líder com vida 0 em `start_combat` | High | Done | Finding 7 |
| 6 | Como uma criatura domada chega a vida 0 fora de combate | High | Done | Finding 8 |
| 7 | Troca de criatura pela bolsa limpa guardas sem reverter | High | Done | Finding 5 — confirmado, mas inalcançável hoje (Finding 9) |
| 8 | Comparar save real com valores-base do starter | Medium | Done | Finding 10 — save íntegro |
| 9 | Monstro selvagem removido do mapa mesmo em derrota/fuga | Low | Done | Side finding confirmado; entra na direção de correção do Mecanismo B |
| 10 | Assimetria de clamp em Lentidão (ganho permanente de movimento) | Medium | Done | Rebaixado: a reversão nunca roda (Finding 12) |
| 11 | Reprodução em execução (Godot) | High | Open | Requer o usuário rodar o jogo; planos R1–R5 |
| 12 | Outros caminhos de descarte sem reversão | High | Done | Finding 11 |
| 13 | Itens restantes da §11 de `docs/architecture.md` (4–8) | Low | Open | Fora do escopo pedido; são dívida técnica, não bugs |

## Timeline of Events

| Time | Event | Source | Confidence |
| ---- | ----- | ------ | ---------- |
| 2026-08-23 | Guardas com mutação de `CreatureData` e `start_combat` introduzidos | `bc3aa6c` | Confirmed |
| 2026-08-23 | Troca de criatura (`_swap_active_creature`, `active_guards.clear()`) e "só 1 criatura em campo" introduzidos | `6e5a93f` | Confirmed |
| 2026-08-23 16:58 | Último save do usuário gravado, sem mutação | `slot_0.tres` | Confirmed |

Ciclo de vida de uma Guarda aplicada pela própria criatura (habilidade em si mesma):

| Momento | O que acontece | Source | Confidence |
| ------- | -------------- | ------ | ---------- |
| Turno T1 | `_use_special_ability` → `_apply_guard` muta o `CreatureData` e registra `turns_left = D` | `combat.gd:3089-3100`, `:2591-2683` | Confirmed |
| Fim de T1 | `_end_action` → `tick_guards_end_of_turn` → `turns_left = D-1` | `combat.gd:3120-3132`, `combat_unit.gd:138-147` | Confirmed |
| Fim de cada ação própria | −1; só ao chegar a 0 chama `_revert_expired_guard` | `combat.gd:3127-3128` | Confirmed |
| Vitória/derrota | `_start_next_turn` → `_check_victory` → `finished.emit` → `queue_free` do combate; guardas restantes descartadas com o `CombatUnit` | `combat.gd:1086-1088`, `:1351-1380`; `main.gd:363-377` | Confirmed |

## Confirmed Findings

### Finding 1: Os 5 efeitos escrevem direto no `CreatureData`, não no `CombatUnit`

**Evidence:** `scenes/combat/combat.gd:2620` (Camuflagem `max_dodges += 1`), `:2672` (Aceleração `movement += magnitude`), `:2612` e `:2660` → `:2687-2689` (Sobremana/Sobrevigor `stat.increase_max`), `:3049` (Lentidão `movement = maxi(0, movement - magnitude)`).

**Detail:** Todos alteram campos do Resource da criatura (`target.creature.*`), que é o objeto persistente.

### Finding 2: A reversão só existe no caminho de expiração

**Evidence:** `scenes/combat/combat.gd:2711-2735` (`_revert_expired_guard`), `:3071-3081` (`_revert_expired_negative_effect`), chamados apenas em `_end_action` `:3127-3131`.

**Detail:** Nenhum outro ponto chama essas funções.

### Finding 3: Nenhuma limpeza no fim do combate

**Evidence:** `scenes/combat/combat.gd:1351-1380` (`_check_victory` só loga, distribui XP e emite `finished`); `scenes/main/main.gd:363-377` (`_on_combat_finished` só dá `queue_free` no combate, restaura luz e reativa física).

**Detail:** Guardas e o efeito negativo ainda ativos são descartados junto com os `CombatUnit`, sem passar pela reversão.

### Finding 4: No combate solo, o time do jogador é a lista de criaturas domadas por referência

**Evidence:** `scenes/main/main.gd:304` (`var player_team = GameState.player.inventory.tamed_creatures`, sem `duplicate`); `combat.gd:373` (`u.creature = player_creatures[0]`).

**Detail:** Contraste: inimigos, debug e coop usam `duplicate(true)` (`main.gd:257-269`, `:183-194`, `:297-298`).

### Finding 5: A troca de criatura descarta as guardas sem reverter

**Evidence:** `scenes/combat/combat.gd:1874` (`player_unit.active_guards.clear()`), `:1875-1880` (limpa defesas temporárias, efeito negativo, atordoamento, veneno, fúria).

**Detail:** A criatura que sai já foi para o banco (`:1870`) com as mutações aplicadas e nunca mais é tickada nessa luta.

### Finding 6: Nenhum conteúdo atual aplica esses 5 efeitos

**Evidence:** Os únicos `bonus_effect` são `resources/creature/exemplo_starter.tres:22` (34 = ROUBO_DE_VIDA) e `:46` (26 = QUEIMADURA). Nenhum `.tres` tem `has_catalog_reference`/`catalog_effect`. As habilidades existentes usam o sistema antigo `EffectData` (Slime: CURA; Lobo: DEBUFF_ATAQUE, que é modificador do `CombatUnit`). A IA só usa ataque básico (`combat.gd:3141-3180`).

### Finding 7: `start_combat` põe a líder em campo sem checar se está viva

**Evidence:** `scenes/combat/combat.gd:371-378`.

**Detail:** Usa `player_creatures[0]` incondicionalmente; o resto vira banco.

### Finding 8: A derrota não restaura a vida e remove o monstro mesmo assim

**Evidence:** `scenes/combat/combat.gd:1361-1368` (derrota só loga e emite `finished(false)`); `scenes/main/main.gd:363-370` (`_on_combat_finished` ignora `_victory` e remove o monstro).

**Detail:** A única cura fora de combate é o NPC curandeiro (`main.gd:171-182`); a bolsa no overworld não usa itens (`bag_ui.gd` só liga o uso em `combat_mode`).

### Finding 9: Não existe forma de obter uma segunda criatura no jogo atual

**Evidence:** O único chamador de `add_creature` é `scenes/player/player.gd:57` (starter no Novo Jogo).

**Detail:** O banco (`player_bench`) fica sempre vazio no jogo normal, então a troca pela bolsa (Finding 5) não é alcançável sem editar save ou inventário.

### Finding 10: O save real está íntegro

**Evidence:** `slot_0.tres`: `max_dodges = 2` (= base do starter, `exemplo_starter.tres`), `movement` padrão, vigor máx. 15 = 12 + 1×3 níveis, vida máx. 26 = 20 + 2×3, mana máx. 30 = base.

**Detail:** Os máximos batem exatamente com base + crescimento por nível; nenhuma mutação de efeito persistiu.

## Deduced Conclusions

### Deduction 1: H1 é um bug real

**Based on:** Findings 1, 2, 3, 4.

**Reasoning:** A mutação vai para o Resource persistente; só a expiração reverte; o fim do combate não reverte; o Resource é a criatura domada (sem cópia); e `SaveManager.save_game` copia o `GameState.player` inteiro (`common/save_manager.gd:31`).

**Conclusion:** Se o combate acabar com o efeito ativo em uma criatura do jogador, a alteração fica permanente e vai para o save.

### Deduction 2: H1 é latente — não alcançável com o conteúdo atual

**Based on:** Findings 6, 9, 10.

**Reasoning:** Nenhum ataque, habilidade ou item atual aplica esses efeitos, e o save real confirma que nada foi mutado. Basta adicionar uma habilidade ou ataque com um desses `EffectCatalog.Kind` para o bug aparecer.

**Conclusion:** Bug real e determinístico no código, sem impacto hoje.

### Deduction 3: A janela de persistência depende da duração

**Based on:** Timeline (tick no fim da ação de quem tem a guarda; `_check_victory` roda depois do tick).

**Reasoning:** Com duração D, a guarda é aplicada no turno T1 e já cai para D−1 no fim de T1. Se o golpe final acontecer na ação em que ela chegaria a 0, a reversão roda antes de `_check_victory`. Ela persiste quando a luta termina com `turns_left ≥ 1` depois do tick.

**Conclusion:**
- Sem escala (D = `EFFECT_DURATION_TURNS` = 3, `combat.gd:9`): aplicar em T1 e vencer em T2 basta.
- Com escala no Nv 1–5 (D = 2): só persiste se a luta acabar entre as ações próprias — no turno do inimigo (derrota, inimigo morto por veneno/reflexo) ou numa troca (Finding 5).

### Deduction 4: H2 é um bug real e alcançável com o conteúdo atual

**Based on:** Findings 4, 7, 8.

**Reasoning:** Perder uma luta deixa a líder com vida 0 na criatura domada. O monstro é removido mesmo na derrota, mas o próximo esbarrão (o spawn é a cada 60 s) monta o combate com a mesma criatura. Com 1 unidade do jogador morta, o primeiro `_start_next_turn` (`combat.gd:417` → `:1087`) encontra `player_alive = false`, loga "Voce perdeu a luta..." e emite `finished(false)` antes de qualquer turno.

**Conclusion:** Cada esbarrão vira uma derrota instantânea e apaga mais um monstro do mapa, até o jogador usar o curandeiro. Gravar o save nesse estado mantém o problema ao carregar.

### Deduction 5: A premissa de H2 é mais ampla do que "líder"

**Based on:** Findings 7, 9 e `combat.gd:1351-1360`.

**Reasoning:** `_check_victory` olha só as unidades em campo, não o `player_bench`.

**Conclusion:** Com mais de uma criatura, uma líder morta causa derrota mesmo com o banco vivo, e a queda da ativa no meio da luta também encerra a luta sem oferecer troca. Isso está latente pelo mesmo motivo do Finding 9.

## Hypothesized Paths

### Hypothesis 1: Efeitos que mutam CreatureData ficam permanentes se o combate acaba antes da expiração

**Status:** Confirmed (no código); latente no conteúdo atual
**Theory:** Camuflagem/Aceleração/Lentidão/Sobremana/Sobrevigor alteram campos do `CreatureData`; a reversão só roda na expiração em `_end_action`; se o combate termina antes, a mudança persiste na criatura domada e no save.
**Would confirm:** ausência de limpeza no fim do combate + time do jogador por referência + save copiando o estado.
**Would refute:** limpeza no `finished`/`queue_free`, ou time do jogador duplicado.
**Resolution:** Refutação procurada e não encontrada: não há limpeza em `_check_victory` nem em `_on_combat_finished` (Finding 3); o time não é duplicado (Finding 4). Ressalva contra a premissa: nenhum conteúdo dispara esses efeitos hoje (Finding 6) e o save real está íntegro (Finding 10). Falta reprodução em execução.

### Hypothesis 2: Líder com vida 0 entra em combate e causa derrota imediata

**Status:** Confirmed (no código); alcançável no jogo atual
**Theory:** `start_combat` sempre usa `player_creatures[0]` sem checar `is_alive()`.
**Would confirm:** ausência de filtro + caminho em que a vida 0 persiste após um combate.
**Would refute:** filtro de vivos antes de montar o time, ou cura automática ao fim do combate.
**Resolution:** Refutação procurada e não encontrada: `main.gd:271-306` não filtra vivos, e não há cura ao fim do combate (Finding 8). Ressalva: Fagulha tem Portal do Fim (`exemplo_starter.tres`, `escape_dc = 10`), então um golpe fatal só zera a vida com 1d20 ≤ 10 (50%); na outra metade a criatura foge viva. Falta reprodução em execução.

### Hypothesis 3: Troca pela bolsa torna as mutações permanentes mesmo no meio da luta

**Status:** Confirmed (no código); inalcançável hoje
**Theory:** `_swap_active_creature` limpa as guardas sem reverter.
**Would confirm:** `active_guards.clear()` sem chamada de reversão.
**Would refute:** reversão antes do `clear`.
**Resolution:** Finding 5 confirma; Finding 9 mostra que exige uma segunda criatura, que o jogo não permite obter.

### Finding 11: Há mais 3 caminhos que descartam efeitos sem reverter, mesmo no meio da luta

**Evidence:**
- `scenes/combat/combat.gd:2766-2772` — `_consume_any_guard_to_resist` remove `active_guards[0]` (qualquer guarda, inclusive Camuflagem/Aceleração/Sobremana/Sobrevigor) para bloquear um controle, sem `_revert_expired_guard`.
- `combat.gd:2598-2601` — Purificação zera `active_negative_effect` sem `_revert_expired_negative_effect` (Lentidão purificada nunca devolve o movimento).
- `combat.gd:2854-2856` e `:3022-3024` — um negativo novo substitui o anterior sem reverter o antigo (Lentidão substituída nunca devolve o movimento).

### Finding 12: Lentidão dura o combate inteiro

**Evidence:** `resources/effect_catalog/effect_catalog.gd:101` (`"duration": "Ate fim do combate"`) → `combat.gd:2829-2834` converte em 999 turnos, aplicado em `:3019`.

**Detail:** Numa criatura do jogador, a Lentidão **sempre** persiste ao fim da luta: a expiração nunca chega.

## Missing Evidence

| Gap | Impact | How to Obtain |
| --- | ------ | ------------- |
| Execução real dos cenários | Elevaria H1/H2 de "confirmado no código" para "reproduzido" | Reproduction Plan abaixo |
| Log de combate persistido | Permitiria provar a ordem tick → vitória num caso real | Ler o log na tela durante a reprodução; não existe log em disco |

## Source Code Trace

### H1 — mutações permanentes no `CreatureData`

| Element | Detail |
| ------- | ------ |
| Error origin | Mutação: `scenes/combat/combat.gd:2620`, `:2672`, `:2687-2689` (via `:2612`/`:2660`), `:3049`. Reversão única: `:2711-2735` e `:3071-3081`, só a partir de `_end_action` `:3127-3131` |
| Trigger | Habilidade com `has_catalog_reference` ou ataque com `has_bonus_effect` usando CAMUFLAGEM, ACELERACAO, SOBREMANA, SOBREVIGOR ou LENTIDAO numa criatura do jogador |
| Condition | O efeito sai do `CombatUnit` por qualquer caminho que não seja a expiração: fim da luta (`_check_victory` `:1351-1380`), troca (`:1874`), guarda consumida para resistir (`:2766-2772`), Purificação (`:2598-2601`) ou substituição (`:2854-2856`, `:3022-3024`) |
| Related files | `scenes/main/main.gd:304` (time por referência), `common/save_manager.gd:31` (save copia o estado), `scenes/combat/combat_unit.gd:61-69`, `:138-147` |

**Modelo da área.** O projeto guarda o estado efêmero de batalha no `CombatUnit` (modificadores de atributo `_modifiers`, `temp_defenses`, guardas). Esses 5 efeitos são a exceção: escrevem no Resource persistente e dependem de uma reversão pareada. Há 6 saídas do estado "efeito ativo" e só 1 delas reverte. A causa raiz é estrutural (mutação do Resource + reversão opcional), não um caso isolado.

**Avaliação de correção trivial:** não é trivial. São 5 saídas sem reversão a tratar ou uma mudança de modelo (mover os bônus para o `CombatUnit`).

### H2 — líder com vida 0

| Element | Detail |
| ------- | ------ |
| Error origin | `scenes/combat/combat.gd:371-378` (`start_combat` usa `player_creatures[0]` sem checar vida) |
| Trigger | Esbarrar num monstro selvagem (`scenes/main/main.gd:271-306`) com a primeira criatura domada em vida 0 |
| Condition | Vida 0 persistida por uma derrota anterior (`main.gd:304` sem cópia; `combat.gd:1361-1368` sem restauração) |
| Related files | `combat.gd:1351-1360` (`_check_victory` ignora o banco), `main.gd:363-370` (remove o monstro também na derrota), `main.gd:171-182` (curandeiro, única cura) |

**Avaliação de correção trivial:** não é trivial. Exige decisão de design: o que fazer quando todas as criaturas estão sem vida (bloquear o encontro? curar? mandar para o curandeiro?) e se a queda da ativa deve oferecer troca pelo banco.

## Conclusion

**Confidence:** High no código (causa raiz Confirmada por leitura, caminho determinístico); a reprodução em execução ainda não foi feita.

- **H2 é bug real e acontece hoje.** Uma derrota deixa a criatura domada com vida 0, e cada esbarrão seguinte vira derrota instantânea que ainda apaga um monstro do mapa, até o jogador usar o curandeiro. Em 50% das derrotas, Portal do Fim da Fagulha faz ela fugir viva e o problema não aparece.
- **H1 é bug real, mas latente.** Nenhum conteúdo aplica os 5 efeitos e o save real está íntegro. Assim que alguém criar uma habilidade/ataque com eles, as alterações vazam para a criatura domada e para o save por 5 caminhos diferentes. A Lentidão vaza sempre, porque dura o combate inteiro.
- **Premissa ampliada:** o problema de H2 não é só da "líder". `_check_victory` ignora o banco, então a queda da ativa também encerra a luta com o banco vivo. Também está latente, porque o jogo não permite obter uma segunda criatura.

## Recommended Next Steps

### Fix direction

**Mecanismo A — estado efêmero escrito no Resource persistente (H1, H3, Finding 11).**
- Opção preferida (alinhada à regra do `project-context.md`): mover os bônus para o `CombatUnit` (ex.: `bonus_dodges`, `movement_delta`, delta de máximo de stat) e ler os valores efetivos dali. Elimina as 5 saídas sem reversão de uma vez.
- Opção mínima: um único ponto de remoção (`_remove_guard(unit, guard)` / `_clear_negative(unit)`) que sempre reverte, usado por expiração, troca, resistência, Purificação e substituição, mais uma limpeza de todas as unidades do jogador (em campo e no banco) antes de `finished.emit` em `_check_victory`.

**Mecanismo B — combate montado sem considerar a vida das criaturas (H2, Deduction 5).**
- Em `start_combat` (modo local), escolher a primeira criatura **viva** como ativa.
- Antes de montar o encontro em `main.gd:_on_wild_monster_bumped`, tratar o caso "todas sem vida" (decisão de design pendente).
- Em `_check_victory`, considerar o `player_bench` vivo e oferecer troca em vez de derrota (decisão de design).
- Relacionado: `_on_combat_finished` só deveria remover o monstro em caso de vitória.

### Diagnostic

Nenhum passo de diagnóstico adicional é necessário para a causa raiz. Para elevar a "reproduzido", executar o Reproduction Plan.

## Reproduction Plan

> Antes de começar, faça backup de `%APPDATA%\Godot\app_userdata\School Tamers\saves\slot_0.tres`. Não commite as mudanças de teste em `.tres`.

### R1 — H2, determinística (editando o save)

1. Em `slot_0.tres`, no `[sub_resource type="Resource" id="Resource_l5hgd"]` (a vida da Fagulha, referenciada em `vida = SubResource("Resource_l5hgd")`), troque `current_value = 24` por `current_value = 0`.
2. Abra o jogo → **Continuar** → Slot 1. Bolsa (Espaço) → Fagulha → "Vida: 0/26".
3. Ande até o monstro vermelho.
4. **Esperado:** o combate abre e fecha imediatamente; o log mostra "Ordem de turno: …" e "Voce perdeu a luta..."; o monstro some do mapa.
5. Espere o próximo spawn (60 s) e repita → mesmo resultado.
6. Clique no curandeiro de perto → Sim → vida 26/26 → o próximo esbarrão vira um combate normal.

### R2 — H2, natural (sem editar nada)

1. **Novo Jogo**. Espere até aparecer o Lobo Sombrio (Nv 5, 34 de vida, Combate +3). Ele surge pelo gerador de 60 s, que prefere espécies ainda ausentes.
2. Lute e perca. Se aparecer "ativa Portal do Fim e escapa", a vida não zerou (50% de chance); repita.
3. Bolsa → "Vida: 0/20" → esbarre em outro monstro → esperado igual a R1 passo 4.

### R3 — H1, Camuflagem persistindo (requer conteúdo de teste)

1. No editor, abra `resources/creature/exemplo_starter.tres` → `special_ability` → *Novo AbilityData*: `ability_name = "Teste Camuflagem"`, `has_catalog_reference = true`, `catalog_effect = CAMUFLAGEM`, `use_level_scaling = false` (duração 3), `range_squares = 1`.
2. **Novo Jogo** (o starter é copiado desse `.tres`). Bolsa → Fagulha → "Esquivas/rodada: 2".
3. Esbarre num monstro. No seu turno: Ataque → "Teste Camuflagem [Especial]" → clique na **própria** Fagulha. Log: "ganha +1 esquiva por 3 turnos".
4. No turno seguinte: **Fugir** até ter sucesso (roll > 10). A fuga encerra a luta com a guarda ainda com 1 turno.
5. **Esperado:** Bolsa → "Esquivas/rodada: 3". Salve num slot e abra o `.tres` → `max_dodges = 3`. Cada repetição soma +1.
6. Variante por vitória: com 2 esquivas extras, vença no 2º turno próprio (1 ataque depois da habilidade); se precisar de mais turnos, a guarda expira e é revertida (o comportamento correto que serve de controle).

### R4 — H1, Aceleração / Sobremana (mesma montagem de R3)

- `catalog_effect = ACELERACAO`, `magnitude = 2` → "Movimentacao: 3" vira 5 após fugir no turno seguinte.
- `catalog_effect = SOBREMANA`, `magnitude = 10` → barra de Mana 30/30 vira 40/40.

### R5 — H1, Lentidão (sempre persiste)

- `catalog_effect = LENTIDAO`, `magnitude = 2`, alvo a própria Fagulha. O teste de resistência é `1d20 + Sentidos + Resistência ≥ 5 + nível`, então a Fagulha resiste na maioria das vezes; repita até o log mostrar "-2 de movimento".
- Termine a luta de qualquer forma. **Esperado:** "Movimentacao: 1" permanente.

### Limpeza

Restaure o backup de `slot_0.tres` e desfaça a alteração de `exemplo_starter.tres` (`git checkout -- resources/creature/exemplo_starter.tres`).

## Side Findings

- **Reversão assimétrica de Lentidão** (Deduced, rebaixado para baixo impacto). A aplicação usa clamp em 0 (`combat.gd:3049`), mas a reversão soma a magnitude cheia (`:3078`): movimento 3 com Lentidão 5 → 0, e ao reverter → 5. Na prática a reversão nunca roda, porque Lentidão dura 999 turnos (Finding 12). Aceleração/Camuflagem usam `maxi(1, …)` na reversão (`:2724`, `:2726`), o que também quebra a simetria se o valor-base for 0.
- **Derrota e fuga também removem o monstro selvagem** (Confirmed, `main.gd:363-370`): `_victory` é ignorado.
- **A habilidade especial pode mirar a própria criatura** (Confirmed): `_on_cell_pressed` "target_ability" não exclui a própria célula (`combat.gd:1993-2005`), embora o destaque visual a pule (`:1483`). É o caminho de R3/R4/R5.
- **Sobremana/Sobrevigor ao expirar tiram a magnitude do valor atual** (Confirmed, `combat.gd:2715-2722`): se o recurso já foi gasto abaixo do bônus, a criatura perde mana/vigor além do bônus recebido (com clamp em 0).
