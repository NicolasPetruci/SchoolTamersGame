# Deferred Work

Achados reais que já existiam antes da mudança que os revelou. Cada item cita a origem.

## Da revisão de `spec-efeitos-combatunit.md` (2026-11-28)

- **Unidade atordoada não conta o tempo das guardas nem do efeito negativo.** O ramo de atordoamento em `_start_next_turn` (`scenes/combat/combat.gd`, `consume_stun`) só chama `tick_end_of_turn()` e pula `tick_guards_end_of_turn`/`tick_negative_effect_end_of_turn`. Guardas e negativos de uma unidade atordoada ficam "congelados" durante o atordoamento.
- ~~**Troca de criatura herda estado da anterior.**~~ **Resolvido (2026-11-28):** a troca chama `CombatUnit.reset_battle_state()`, que também limpa `regen_turns`/`regen_amount` e `_modifiers`. A Sessão 1 deve usar o mesmo método na troca obrigatória. `movement_used_this_turn` ficou de fora de propósito: é o orçamento de movimento do turno (vive em `combat.gd`, não na criatura), e zerá-lo permitiria andar, trocar e andar de novo no mesmo turno.
- **Purificação só limpa o marcador.** Ela zera `active_negative_effect`, mas `stunned_turns`, `poison_turns` e modificadores de atributo criados pelo efeito continuam (Atordoamento purificado ainda tira turnos; Sangramento purificado ainda causa dano).
- **Cliente em coop calcula movimento/reserva sem as guardas do host.** `rpc_apply_state` não sincroniza `active_guards`/`active_negative_effect`, então destaque de movimento e botão de custo no cliente podem divergir do host (o host valida e recusa em silêncio). Já existia antes com `creature.movement`.
- **Guarda consumida para resistir não tira a defesa temporária.** Resistência Física/Mágica/Arcana consumida por "qualquer Guarda" (`_consume_any_guard_to_resist`) sai de `active_guards`, mas a entrada correspondente em `temp_defenses` fica até o fim da luta.

## Da revisão de `spec-derrota-troca-monstro.md` (2026-11-28)

- **Espaço abre a bolsa do overworld durante o combate.** `main.gd:_unhandled_input` (`toggle_bag`) não checa `in_combat`; a bolsa (layer 10) fica atrás do combate (20) e aparece no fim da luta, com botão Salvar — dá pra salvar criaturas com vida 0 no meio da luta.
- **XP dividida inclui criaturas que caíram.** `_apply_victory_xp` reparte entre todas de `_player_creatures_used`. Com a troca obrigatória, vencer depois de perder uma criatura ficou possível: a caída leva parte da XP (e pode subir de nível com vida 0). Decidir a regra com o usuário.
- **Criatura que saiu pelo Portal do Fim pode voltar por troca voluntária.** Ela vai viva para o banco; a regra "saída de campo" não diz se é definitiva. **Resolvido na Story 1.10:** fica fora até o fim da luta (`CombatState.creatures_out`); nenhuma troca a traz de volta.
- **Cliente coop nunca remove a cópia do monstro** (sem RPC de despawn) e não vê a transparência da recarga.

## Deferred from: code review of 1-1-projeto-na-4-7-2-com-testes-e-ferramentas-base (2026-11-29)

- **Cache estático compartilhado do `BalanceConfig`:** alterar `BalanceConfig.current()` em teste ou ferramenta de debug vaza para todo o jogo e deixa os testes dependentes de ordem. Motivo: não há mutação hoje; tratar quando surgir o primeiro teste que ajusta balanceamento (adicionar um gancho de reset/override).
- **Sem validação dos valores do `BalanceConfig`:** mín > máx (obstáculos, HP de árvore, tamanho de arena), dado 0 em `tree_fall_damage_dice`, corte de canto grande demais. Motivo: o validador de conteúdo chega com o `ContentDB` (Story 1.11).
- **Host e cliente com `balance.tres` diferentes no PvP:** os valores deixaram de ser constantes compiladas. Motivo: checagem de versão do jogo no lobby do PvP (Epic 8).

## Deferred from: code review of 1-2-dados-com-seed-e-regras-de-acerto-testaveis (2026-11-29)

- Renovação de esquivas por rodada (AC5) sem teste automatizado; a lógica vive no `combat.gd` (linhas ~440 e ~1388). Testar quando o estado/controlador sair do `combat.gd` (Story 1.4).
- Consequências do 1 e 20 naturais (dano ×2, custo gasto ou não, contra-ataque) sem teste; continuam inline nas ações. Cobrir com a Story 1.3 (dano).
- Empate de iniciativa sem regra estável: `sort_custom` não é estável. Igual a antes; definir regra de desempate se o GDD pedir.
- Pool de criaturas vazio ou grade de tamanho 0 agora falham em silêncio (`Dice.range_i(0, -1)`) em vez do erro de módulo por zero. Entra na validação de config (Story 1.11).
- `Dice.world` é um `RandomNumberGenerator` público e cru: pode ser reatribuído ou usado no combate por engano. Avaliar um wrapper quando o overworld virar sistema próprio.

## Deferred from: code review of 1-3-dano-completo-com-fraqueza-2-e-matriz-de-tipos (2026-11-29)

- Nota do Rei do Fim mostra "+N%" mesmo quando a fúria já está no teto (`rage_cap_percent`). Já era assim antes.
- Prévia de dano do tooltip (`combat.gd:_attack_tooltip`) ignora a matriz de tipos (agora pode errar muito: ×0,25, ×2,25, 0) e soma atributo negativo sem `max(attr, 0)`. Resolver junto com a conta na tela (Story 1.6), usando `CombatRules.resolve_damage`.
- Dados de exemplo caem nos extremos da matriz: selvagens fazem ×0,25 na Fagulha (Dracônicos/Celestiais) e a Fera Vermelha (Bestas) não fere o Lobo Sombrio (Bestas/Espirituais). Revisar o balanceamento com o conteúdo real (Story 1.11 / bestiário).

## Deferred from: code review of 1-4-estado-e-controlador-de-combate-por-comandos (2026-11-29)

- O movimento da IA (`move` com `ai_reason`) pula a validação de célula ocupada/bloqueada e do orçamento de movimento, como no protótipo. Validar quando o movimento for para o controlador (Story 1.5). O host não repassa `ai_reason` vindo do cliente. **Resolvido na Story 1.9:** o orçamento vale para a IA também.
- Host e cliente em versões diferentes: o formato do pedido mudou (`type`/`cell`); uma ação desconhecida é ignorada só com aviso no log. Entra na checagem de versão do lobby (Epic 8).

## Deferred from: code review of 1-5-acoes-movimento-e-camera-no-controlador (2026-11-29)

- O comando `move` com `ai_reason` pula o orçamento de movimento e o controlador não confere se o ator é controlado pela IA. A rede não repassa `ai_reason`, então só código local pode usar. A célula já é validada para todos. Resolver junto com a regra de movimento da IA (Story 1.9). **Resolvido na Story 1.9:** o orçamento vale para a IA também; `ai_reason` só escolhe o texto.

## Deferred from: code review of 1-6-rolagens-visiveis-com-a-conta (2026-11-29)

- O log de rolagens começa fechado e não tem atalho (o EXPERIENCE.md pede Select / L e "aberto por padrão" no perfil Mesa); aberto, cobre parte da HUD do canto esquerdo. Resolver com o visual e os controles finais do combate (Epic 9).
- Os textos do popup montados com `tr()` na criação (botão e título do log) não mudam se o idioma mudar com o jogo aberto. Resolver com a troca de idioma (Story 4.11).

## Deferred from: code review of 1-7-arena-procedural-e-terreno-no-novo-modulo (2026-11-29)

- `hit_landed` informa o dano rolado mesmo quando uma Guarda (Sobrevida, Ressurreição) ou o Portal do Fim impede o dano — vale para todos os golpes, não só a queda de árvore. Revisar junto com os efeitos (Story 1.8), quando o `deal_damage` puder dizer quanto dano entrou.

## Deferred from: code review of 1-8-os-64-efeitos-do-soh-no-estado-de-combate (2026-11-29)

- Defesa temporária órfã: uma Guarda de Resistência gasta para resistir (`_consume_any_guard_to_resist`) sai sem remover sua `DefenseData`, e o Roubo de Resistências passa a defesa para o lançador sem Guarda — a defesa fica até o fim da luta. Não vaza para o `CreatureData`; regra do protótipo, decidir com o autor.
- Roubo de Vida tira vida com `vida.modify` direto, sem `deal_damage`: ignora Ressurreição/Sobrevida/Portal do Fim e não dispara `unit_fell`.
- Mortes por efeito (Execução Verdadeira/Falsa, Justiça, Penetração, Perfuração) chamam `deal_damage` sem `source`: `unit_fell.by` vem nulo (afeta crédito de abate/XP futuros).
- Fim de um negativo de veneno zera `poison_turns` inteiro, levando junto um Envenenar antigo ou Impureza ativos.
- Efeito bônus do ataque é aplicado com `dmg > 0` mesmo quando o alvo fugiu pelo Portal do Fim ou caiu (o `deal_damage` já devolve o dano aplicado).

## Deferred from: code review of 1-9-ia-que-usa-tecnicas-magias-e-terreno (2026-11-29)

- O orçamento de movimento (`_handle_move`) cobra a distância em grade até o destino, não o tamanho do caminho: contornar obstáculo sai mais barato. Vale para o jogador e para a IA; revisar com a regra de movimento do SoH.
- A cena descarta o retorno do `submit()` do comando da IA: se o `_rejection_reason` recusar (fase/ator errados), ninguém chama a IA de novo e o turno trava. Hoje não acontece (a IA só manda comando na própria vez, em `AWAITING_COMMAND`); tratar com a ponte de rede (D2).

## Deferred from: code review of 1-10-fim-de-luta-troca-obrigatoria-fuga-e-portal-do-fim (2026-11-30)

- A criatura que saiu pelo Portal do Fim ainda entra na divisão do XP da vitória (`player_creatures_used`). Resolver junto com o XP dividido entre criaturas que caíram.
- Coop em rede: se um jogador foge e o outro cai depois, `battle_outcome` devolve fuga para os dois (basta uma unidade do time com `has_fled`). Mesma regra do protótipo; rever com o PvP/rede (Epic 8).

## Deferred from: code review of 1-11-encontros-selvagens-pelo-contentdb (2026-11-30)

- O modelo de espécie do `ContentDB` é a mesma instância em cache que o `preload` do `starter_creature` (`player.gd`) e a `resources/inventory/exemplo_bolsa.tres` usam: o "somente leitura" vale por convenção. Hoje o starter é duplicado e a bolsa de exemplo não é carregada. Resolver quando o save passar a guardar só ids (JSON) e o starter vier da `CreatureFactory`.
- `duplicate(true)` na `CreatureFactory` não copia sub-recursos que moram em outro `.tres` (externos); hoje os das espécies são embutidos. Se uma espécie passar a apontar para um `GrowthData`/ataque externo e alguém escrever nele, o modelo muda.

## Deferred from: code review of 2-1-criar-o-aluno (2026-11-30)

- `PlayerData.student` é nulo em save de antes da 2.1, no multiplayer e nas fumaças (que abrem o `main.tscn` direto). Da Story 2.2 em diante, todo uso de `GameState.player.student` precisa tratar o nulo ou criar um aluno padrão. (Story 2.3: o combate trata o nulo — sem aluno, sem painel. Os pontos da criação de um save da 2.1 continuam perdidos.)
- Os bônus em `data/races/*.tres` são chaves numéricas do `CombatAttributes.AttributeType`; reordenar o enum trocaria os bônus em silêncio. A regra "valor novo no fim" protege hoje; um formato por nome do atributo (ou validação por nome) seria mais seguro.

## Deferred from: code review of 2-2-atributos-e-recursos-do-aluno (2026-12-02)

- A ordem da sugestão de atributos nos `.tres` das classes usa os números do `AttributeType` (mesmo risco dos bônus de raça): reordenar o enum troca a sugestão em silêncio.

## Deferred from: code review of 2-3-o-aluno-fora-da-grade (2026-12-03)

- O painel do aluno no combate não segue o DESIGN.md no botão (estilos normal/hover/pressed `night-700`, deslocamento de 1px no foco) nem nas fontes (rótulo 9px, número 11px mono). O resto da HUD de combate também não segue; resolver na HUD final (Story 9.5).

## Deferred from: code review of 2-5-janela-de-reacao-e-as-4-skills-iniciais.md (2026-12-03)

- Ciclo de referência forte `CombatController` ↔ `ReactionSystem` (ambos `RefCounted`): o controlador/estado de cada luta não é liberado. Mesmo padrão já existente de `CombatAI`/`CombatEffects`; resolver junto (weakref ou `free` explícito no fim da luta).

## Deferred from: code review of 2-6-repertorio-de-10-skills-e-4-ativas (2026-12-03)

- Espaço é `ui_accept` e `toggle_bag` ao mesmo tempo: com foco num botão da bolsa (ou do repertório), Espaço aperta o botão em vez de fechar a bolsa; ao fechar o repertório o foco volta ao botão "Repertório" e Espaço o reabre. Conflito do Input Map anterior à 2.6 (revisar no remapeamento, Story 9.x).
- Skill conhecida que sumiu do `ContentDB` (id renomeado/removido) aparece como "skill desconhecida", pode ser marcada e ocupa uma vaga ativa. Tratar na migração do save (Story 4.1).

## Deferred from: dev da Story 2.7 (2026-12-03)

- ~~**Fagulha de save antigo sem `species_id`:** a criatura inicial salva antes da 2.7 veio de `duplicate(true)` do `.tres` e tem `species_id` vazio, então não recebe a sinergia espécie × classe. Preencher o id na migração do save (Story 4.1).~~ **Resolvido na revisão da 2.7** (`CreatureFactory.backfill_species_id` no load).

## Regras de save antigo — entrada da Story 4.1 (retro do Epic 2, 2026-12-05)

Lista única do que o load do `.tres` remenda hoje, ou deixa de remendar. A migração `migrate_vN_to_vN+1` da 4.1 precisa cobrir cada item, com teste, e depois tirar os remendos espalhados.

**Migrada na 4.1 (2026-12-06).** O save agora é JSON (`systems/save/`). Os remendos saíram do `player.gd`: as regras com remendo rodam no `SaveSerializer.player_from_dict` (todo load) e as que dependem do `.tres` só na importação (`SaveService._import_legacy_if_needed`). Coluna "Onde (4.1)" com o lugar novo.

| Save de antes de | O que falta no save | Remendo de hoje | Onde | Onde (4.1) |
|---|---|---|---|---|
| 2.1 | `PlayerData.student` nulo | Tudo trata o nulo: sem aluno, sem painel, sem reação, sem sinergia. Multiplayer e fumaças também vêm sem aluno | `combat.gd` (`state.student`), `bag_ui.gd`, `player.gd` | `SaveSerializer.player_from_dict`: sem `student` no JSON, segue nulo |
| 2.2 | Pontos de atributo da criação | Nenhum: os pontos ficam perdidos | (sem remendo) | (sem remendo, como antes) |
| 2.3 | Vida/Vigor/Energia do aluno em 0/0 | `StudentProgression.ensure_resources` aplica os recursos da classe; classe desconhecida gera aviso e mantém 0 | `player.gd` no load | `SaveSerializer.student_from_dict` (`ensure_resources`) e a importação |
| 2.6 | `active_skills` vazio | `active_skill_ids()` cai nas 4 primeiras conhecidas, também quando todas as ativas salvas sumiram | `student_data.gd` | `student_from_dict` guarda só as ativas conhecidas; o padrão segue em `active_skill_ids()` |
| 2.6 | Skill conhecida que sumiu do `ContentDB` | Nenhum: aparece como "skill desconhecida" e ocupa uma vaga ativa | (sem remendo) | `student_from_dict`: skill fora do `ContentDB` sai do repertório com `Log.warn` (passou a ter remendo) |
| 2.7 | `CreatureData.species_id` vazio (Fagulha de `duplicate(true)`) | `CreatureFactory.backfill_species_id` procura pela `evolution_line` (ou pelo nome da espécie, sem linha) | `player.gd` no load | Só na importação do `.tres` (`backfill_species_id`); o JSON sempre tem `species_id` |
| 3.2 | `PlayerData.calendar` e `PlayerData.hatchery` (sem dia, ovos nem aluguéis). O `.tres` antigo pode vir sem os campos (fica o padrão do script) ou com nulo | `Hatchery.ensure_state` cria dia 1, sem ovos e sem aluguéis | `player.gd` no load e no jogo novo | `player_from_dict` (dia 1 sem chave) + `Hatchery.ensure_state` |
| 3.2 | `CreatureData.hatch_climate` (−1) e `hatch_days` gravados em cada criatura do time | Nenhum: são valores da espécie copiados pela `CreatureFactory`; não usar para saber se algo é ovo | (sem remendo) | Saiu do save: o JSON não guarda campos da espécie |
| 3.3 | `EggState.adornment_id` (ovo sem adorno). Adorno que saiu do `ContentDB`: o id fica no ovo, e a pilha da bolsa aponta para um `.tres` que não existe | O ovo sem o campo carrega vazio (sem adorno); no nascimento, adorno sumido não dá efeito (`Log.warn`). A pilha órfã na bolsa não tem remendo | `Hatchery._apply_birth_effect`; bolsa (sem remendo) | `hatchery_from_dict` (adorno vazio sem chave); item da bolsa fora do `ContentDB` sai com `Log.warn` (passou a ter remendo); `birth_adornment_id` reaplica a skill |
| 3.4 | `InventoryData.stable_creatures` (sem estábulo) | O `.tres` sem o campo carrega com o estábulo vazio; as guardadas passam pelo `backfill_species_id` no load, como o time | `player.gd` no load | `inventory_from_dict` (estábulo vazio sem chave); importação faz o backfill nas guardadas |
| 3.5 | XP da curva linear velha (N × 100), abaixo do piso da curva nova; `GrowthData.vida_per_level`/`vigor_per_level` (campos removidos) | `XpCurve.settle` no load (time + estábulo): sobe o XP ao piso do nível salvo e, se o XP já paga níveis da curva nova, sobe esses níveis (Vida, Vigor, pontos, evolução). O nível nunca cai. Os campos velhos do `GrowthData` são ignorados no load | `player.gd` no load | `creature_from_dict` (`XpCurve.settle`) e a importação; o `GrowthData` não vai para o save |
| 4.2 | `CalendarState.period` (manhã, tarde, noite) | Save sem `calendar.period` ou com valor fora do enum abre na manhã; sem subir o `save_version` (chave opcional com padrão) | — | `player_from_dict` |
| 4.3 | `CalendarState.last_exploration_day`; `overworld_position` do mapa antigo | Sem a chave → 0 (pode explorar hoje). A posição do save é ignorada no load: o aluno aparece no dormitório do hub (o save só acontece lá) | `school_hub.gd` no load | `player_from_dict` |
| 4.4 | `calendar.fired_beats`, `pending_beats` e `beat_retry_days` (beats da história) | Sem as chaves → vazios: nenhum beat disparado, pendente nem reagendado; sem subir a versão do save (chaves opcionais com padrão); id em `fired_beats` e em `pending_beats` fica só em `fired_beats`; dia de retry < 1 é descartado | — | `player_from_dict` (`_beat_ids` e `_retry_days_from`) |
| 4.5 | `student.current_xp` (XP do aluno); `calendar.schedule_week`, `lessons`, `seen_disciplines` e `week_event` (grade da semana e evento) | Sem `student.current_xp` → piso do nível (`StudentProgression.floor_xp`); sem `calendar.schedule_week`, `lessons`, `seen_disciplines` e `week_event` → sem grade: o hub gera ao entrar; sem subir a versão do save (chaves opcionais com padrão) | — | `student_from_dict` (XP) e `player_from_dict` (grade, `_lessons_from`, `_week_event_from`) |
| 4.6 | `calendar.warnings`, `warnings_seen`, `detention_until` e `detention_announced` (advertências e punição); `lessons[].mandatory`; `inventory.seized_creatures` (criaturas confiscadas) | Sem as chaves → 0 advertências, sem punição e sem confiscadas. Valor fora da faixa é limitado (contador até o limite, último dia da punição até `day + detention_days`). Punição vencida sem confiscadas é limpa no load; sem subir a versão do save (chaves opcionais com padrão) | — | `player_from_dict` (contador e punição), `_lessons_from` (`mandatory`) e `inventory_from_dict` (confiscadas) |
| — | Bônus de raça e sugestão de classe por número do `AttributeType` | Regra "valor novo no fim do enum" | `data/races`, `data/classes` | Enums salvos como número no JSON: a regra continua |

Ao trocar a criatura inicial pelo ovo (Story 3.1), um save com a Fagulha precisa continuar válido. O `STARTER_SPECIES` só vale para jogo novo.

## Deferred from: code review of 3-1-escolher-o-ovo-inicial (2026-12-05)

- `hatch_days` é copiado pela `CreatureFactory` para a criatura do time e vai para o save (ResourceSaver grava todo `@export`). A Story 3.2 não deve usar "`hatch_days > 0`" para saber se algo é ovo; o ovo da incubadora deve ser estado próprio. Save antigo carrega 0.
- Os glifos ★ ☆ ▶ da tela do ovo dependem do fallback de fonte do sistema: o projeto não tem fonte nem tema. Conferir quando entrar a fonte do jogo (export Web sem fallback mostraria quadrados).
- O campo do nome da criação do aluno (Story 2.1) tem o mesmo problema que a revisão da 3.1 achou no ovo: o LineEdit em edição come o `ui_cancel` e o primeiro Esc só sai da edição. Corrigir como no `egg_choice.gd` (`gui_input` do campo chama o voltar).

## Deferred from: code review of 3-2-chocagem-por-dias-clima-e-incubadora (2026-12-05)

- `GameEvents` sem o histórico dos últimos 100 eventos em build de debug (game-architecture.md, Event System). Entra com o overlay F3 / console F1.
- ~~A contagem dos ovos só acontece com o `main.tscn` carregado: o `main.gd` é o único ouvinte do `day_advanced`. A Story 4.2 (Calendar) deve mover o `DayDriver.apply_day` para um ouvinte fora da cena.~~ **Resolvido na 4.2:** o autoload `Calendar` conta os ovos ao virar o dia.
- Ovo órfão (espécie que saiu do conteúdo) fica no save, sem contar e ocupando a incubadora. A migração da 4.1 deve descartá-lo com log.
- A ligação do `main.gd` (`day_advanced` → `apply_day`, guardas de multiplayer e debug, estação só no solo) não tem teste automatizado: falta um harness do overworld além das fumaças.
- Diálogo do curandeiro e avisos (camada 15) não entram no grupo `blocks_player_movement`: o avatar anda com eles abertos (pré-existente).

## Deferred from: code review of 3-3-adornos-de-ovo (2026-12-05)

- A bolsa (`InventoryData`) empilha, conta e tira itens por referência do objeto, não por id. Uma segunda instância do mesmo adorno (load com cache ignorado em profundidade, `duplicate()`) vira outra pilha, e `count_of(ContentDB.adornment(id))` não a enxerga. Hoje o save reaproveita o `.tres` externo (testado). Dar id a todo `ItemData` na 4.1/4.9 e comparar por id.
- O ovo guarda só o `adornment_id`; o efeito de atributo e de skill é relido do `ContentDB` no nascimento. Mudar o `.tres` de um adorno no balanceamento muda o efeito de um adorno já aplicado. Decidir na migração do save (4.1) se o ovo grava o efeito.
- O `ContentDB` registra conteúdo que falhou na validação (o boot só loga os erros), para todos os tipos. Quem usa o conteúdo precisa se proteger de valores fora do enum.

## Deferred from: code review of 3-4-time-de-3-e-estabulo (2026-12-06)

- Nome de criatura com `{…}` é substituído pelo `String.format` nas mensagens (`STABLE.*`, `INCUBATOR.HATCHED`): um nome `{other}` troca o texto. Padrão de `tr().format` do projeto; resolver junto com a validação de nome.
- Esbarrão de selvagem com o estábulo (ou a incubadora) aberto: o aviso fecha a tela, ou o combate começa no meio da edição do time. O mundo não pausa com menu do mapa aberto.
- Pontos de atributo pendentes de criatura guardada não aparecem (a bolsa só mostra o time). Aba "Criaturas" do Caderno (Epic 4) / Story 3.5.
- Nada impede a mesma criatura nas duas listas (save editado ou corrompido): `store`/`heal_all` a tratam em dobro. Validação de save da 4.1.
- A ligação no `main.gd` da 3.4 (time e não estábulo no combate, fechar o estábulo na luta e no aviso, backfill das guardadas no load) não tem teste automatizado: falta harness do overworld (mesmo adiado da 3.2).
- "Trocar por {nome}" não distingue criaturas do time com o mesmo nome. Mostrar a posição se virar problema.
- Ovo pronto de espécie que saiu do `ContentDB` (`ERR_NO_SPECIES`) não choca nem sai da incubadora pela tela (ovo pronto sempre choca, decisão da revisão da 3.4) e trava o tipo dela. Conteúdo removido é caso de save da 4.1.

## Deferred from: code review of 3-5-xp-niveis-e-evolucao (2026-12-06)

- O banner de subida/evolução espera clique ou tecla e não tem proteção headless: hoje nenhuma fumaça vence com subida (slime Nv 3 com 300 XP ganha 50 do lobo Nv 5), mas mudar o balanceamento ou os dados do smoke pode travar a corrida esperando o banner.
- O piso de XP no load do `player.gd` (time + estábulo) não tem teste automatizado; só o `XpCurve.floor_xp` puro é testado. Falta harness do overworld (mesmo adiado da 3.2/3.4).

## Deferred from: code review of 4-1-save-em-json-versionado (2026-12-07)

- Ataques e habilidade especial da criatura não vão para o save JSON: voltam da espécie no nível (`CreatureFactory.from_species`). Hoje nada muda ataques depois da criação. Quando a 7.4 (Pergaminho de Conhecimento) ensinar ataque da alfa, o `creature_to_dict` precisa guardar os ataques aprendidos (e a migração v1 → v2).
- Se o nível do modelo de uma espécie subir no conteúdo (ex.: slime Nv 3 → Nv 5), a criatura salva abaixo dele carrega no nível novo com a Vida/Vigor do save. Só importa ao mexer no nível dos modelos.
- A importação do `.tres` do protótipo usa o `ResourceLoader` num arquivo de `user://`, que pode trazer script embutido. Roda uma vez por slot e o arquivo é do próprio jogador (o load antigo já fazia o mesmo).

## Deferred from: code review of 4-2-calendario-com-dias-periodos-e-semanas (2026-12-07)

- `week_started` emitido durante o combate não mostra o banner e se perde (o `main.gd` só faz `return`). Hoje P/N são bloqueados em combate; quando a 4.4 (ou outro chamador) avançar o tempo em combate, guardar a semana e mostrar o banner na volta.
- A faixa do calendário e o banner montam os textos uma vez e não escutam `NOTIFICATION_TRANSLATION_CHANGED`: trocar de idioma em runtime deixa "Cota" congelado até a cena recarregar. Resolver com a troca de idioma nas Opções.
- P/N (e o banner na camada 28) funcionam com a bolsa aberta: a `bag_ui` não entra no grupo `blocks_player_movement` (mesma lacuna da 3.2 com o diálogo do curandeiro).


## Deferred from: code review of 4-4-agendador-de-beats-da-historia (2026-12-09)

- Multiplayer (vai direto para a região, sem hub): o `StoryDirector` põe o beat devido em `pending_beats`, mas ninguém o apresenta e não existe volta à escola, então os beats ficam pendentes para sempre. Com o desenho "só conta ao fechar", o ícone de carta da faixa aparece fora da escola sempre que há pendentes, então no multiplayer ele fica aceso e preso. Adiado até o multiplayer ter escola e beats (ou até o `StoryDirector` ignorar partida multiplayer).

## Deferred from: story 4-5-aulas-sorteadas-e-progressao-do-aluno (2026-12-09)

- Minigame como terceira atividade de aula: adiado por decisão do usuário. Hoje existem quiz e luta de treino (`LessonData.Activity`).
- Esquecer uma skill quando o aluno já conhece 10 (limite do `learn_skill`): só importa quando houver mais de 10 skills. Hoje a aula diria "Ainda não foi dessa vez" mesmo com tudo certo.
- A luta de treino no hub repete o preparo do `main.gd` (tochas, luz, faixa, avatar). Se um terceiro mapa precisar lutar, extrair para o `OverworldUi`.

## Deferred from: code review of 4-5-aulas-sorteadas-e-progressao-do-aluno (2026-12-09)

- Beat com `blocks_period` reagendado (`StoryDirector.resolve_beat`) no meio da semana cai em cima de aula ou evento já sorteado: a grade só consulta os períodos bloqueados ao ser gerada. Hoje ninguém chama `resolve_beat` no jogo. A primeira história que chamar precisa mover ou tirar a aula pendente e o evento daquele período.

## Deferred from: story 4-6-advertencias-cota-e-confisco (2026-12-10)

- Resgate das criaturas confiscadas (`InventoryData.seized_creatures`) por 10 pontos de Provação cada: fica para a Story 7.2. Hoje a lista é salva e exibida no estábulo com o preço.
- Cota de atividades obrigatórias não-aula (`WarningService.add_quota_warning`, +2 advertências): implementada e testada, mas ainda sem chamador no jogo até entrar a primeira atividade obrigatória que não seja aula.
- Contador de advertências na aba Calendário do Caderno: fica para a Story 4.8. Por enquanto aparece na faixa (`calendar_strip.gd`).

## Deferred from: code review of 4-6-advertencias-cota-e-confisco (2026-12-18)

- Viagem noturna no último dia da semana, num dia sem aula, volta na tarde de segunda (2 passos) e perde a aula da manhã sem o aviso antes de faltar: na saída a grade da semana nova ainda não existe (`LessonService.lessons_at_risk`). Pode ser a décima advertência sem aviso.
- O load limita `detention_until` a `day + detention_days` do BalanceConfig atual: se um patch de balanço diminuir os dias, uma punição em curso encolhe ao carregar.

## Story 4.7 (code review, 2026-12-18)

- Com o Caderno aberto na região, o congelamento só desliga o `_physics_process` do avatar e dos monstros: animações, `_process` e timers internos seguem (o mesmo padrão da entrada do combate). Parar tudo de vez (`process_mode`) quando o Caderno ganhar conteúdo animado.
- As ações `open_notebook`, `notebook_tab_prev` e `notebook_tab_next` aceitam modificadores (Shift+Tab, Ctrl+E). Sem efeito hoje; marcar como exatas se um atalho com modificador usar essas teclas.
- `smoke_bump` às vezes passa dos 6000 quadros, porque o encontro usa dados sem semente. Fixar a semente da fumaça ou subir o limite.

## Story 4.11 (2026-12-24)

- Log de combate ainda sem acento e fora do `ui.csv`: `combat_controller.gd`, `combat_effects.gd`, `combat_ai.gd`, `effect_catalog.gd` e as frases `_log` do `combat.gd`. O `EffectCatalog.describe` também aparece na dica dos golpes com efeito extra. Mudar essas frases muda o hash da fumaça: atualizar o `$ExpectedHash` com prova.
- Nomes de tipo, dano, defesa e efeito em `resources/` seguem sem acento, porque entram no log.
- `CombatController.cost_type_name()` ficou sem uso.

## Story 5.1 (2026-12-24)

- `main.gd`: o monstro que esbarra com um diálogo aberto fica parado para sempre. Na região já ganha a recarga; no `main.tscn` (multiplayer) segue assim.
- `REGION.NAME.LITORAL` existe, mas o nome da região ainda não aparece ao chegar.
- Abrir `region.tscn` ou `main.tscn` direto no editor entra pelo caminho de multiplayer (peer padrão do Godot). Pelo menu é solo, porque ele chama `disconnect_game()`.

## Story 5.3 (2026-12-24)

- Ovo das espécies provisórias: a criatura nasce no nível do modelo (2, 3 ou 5) e o diálogo mostra o nome provisório ("Provisória do Litoral (Noite 2)"). O bestiário resolve os dois.
- As rolagens de ovo no fim da luta levam 1,5 s por fêmea, sem atalho para pular.
- O inimigo pode agir primeiro e vencer antes do primeiro turno do jogador (3 de 1321 lutas simuladas com um inicial de nível 1). Avaliar no balanceamento.

## Story 5.4 (2026-12-24)

- A habilidade da criatura do jogador ainda pode mirar o ajudante, e uma árvore que cai pode acertá-lo. Ataque básico, técnica e ataque do aluno já são bloqueados.
- Par rival aparece em 4% a 6% dos encontros do litoral (30 mil simulados por período). Avaliar no balanceamento.

## Story 5.5 (2026-12-24)

- O mapa de botões do UX pede A para interagir e X para abrir a Bolsa. Hoje interagir é X e a Bolsa não tem botão no controle. A e B já confirmam e voltam.
- Os ovos da barraca aparecem com o nome provisório da espécie, sem dizer se é slime, fera ou lobo. Resolve com o bestiário.
- Só o arpão e o peixe na brasa têm ícone.

## Story 5.6 (2026-12-24)

- Na bolsa aberta durante a luta, a ficha de uma criatura do banco mostra o atributo base, sem o equipamento. A criatura em campo mostra o valor certo.
- No coop as criaturas são montadas pela espécie nas duas pontas e não levam equipamento.

## Story 5.7 (2026-12-24)

- Epic 6: ouvir `GameEvents.region_closed` para expirar as missões e marcá-las no Calendário a partir de 7 dias antes.
- A loja do Teo continua vendendo o mapa da Vila Allegria com a região fechada.
- A ponte diz "até o fim do primeiro mês" também depois do primeiro mês.

## Deferred from: Story 6.1 (2026-12-24)

- A grade 20 do hub não tem lugar para os outros NPCs principais com a distância mínima entre pontos de interação: aumentar a grade ou rearranjar os lugares na 6.5.
- A região ainda não cria NPCs a partir do `NpcData` (o Xamã Tobias entra na 6.6).
- Em 640×360 a faixa do calendário cobre o que está no canto do mapa, inclusive NPCs.
- Ao preencher `en` ou `it` no `dialogue.csv`, registrar as traduções novas em `project.godot`.
- Retratos provisórios desenhados por código até a arte do Epic 9.

## Deferred from: Story 6.2 (2026-12-24)

- Numa tela montada em 640×360 a faixa do calendário pode cobrir o balãozinho do NPC.

## Deferred from: Story 6.4 (2026-12-24)

- Decidir com o designer o que mais a dívida bloqueia, além das compras.
- Enquanto a barraca tem missão, abrir a loja pede um clique a mais.

## Deferred from: Story 6.5 (2026-12-24)

- Revisão das falas pelo Nicolas (tom de cada personagem).

## Deferred from: Story 6.6 (2026-12-24)

- Pedida depois de a região fechar, a missão 2 do Sadal ainda manda buscar na praia; a conversa seguinte já oferece a entrega.
- Recompensa do Xamã que não coube na mochila se perde se a região fechar.
- A luta do Dabih depende muito da criatura inicial; conferir no playtest.

## Deferred from: Story 6.7 (2026-12-24)

- Epic 10: criar o beat `confronto_final`, que abre a amizade do Cássio, e tirá-lo de `PLANNED_BEATS`.
- A revanche do Cássio é difícil para quem tem só o lobo; rever quando a amizade dele abrir.
- O ovo da Agatha usa o nome provisório da espécie.
- Romance da Agatha previsto na narrativa: fora do jogo por ora, decisão do Nicolas.

## Deferred from: Story 7.1 (2026-12-24)

- A Serpente sozinha quase não vence a Provação (3% a 15%). Rever no playtest ou no bestiário final.
- Em 640×360, os painéis do combate cobrem parte da grade e do log: resolver na 9.5 (HUD de combate final).

## Deferred from: Story 7.3 (2026-12-24)

- Na última semana da região, a fala de derrota do Xamã ainda diz "volte"; ao falar de novo, ele avisa que a ilha zarpa antes.
- Em 640×360, a linha "último dia: Litoral da Vila Allegria" do Calendário é cortada com reticências.

## Deferred from: Story 7.4 (2026-12-24)

- `AttackData` não tem id: renomear um ataque da alfa, ou trocar o nome por chave de tradução (Story 10.7), apaga o ataque aprendido dos saves. Criar um id antes disso.
- Submenu de ataques com 5 ou mais do mesmo tipo passa da largura da tela: resolver na 9.5.

## Deferred from: Story 8.3 (2026-12-24)

- O painel de log cobre a criatura do cliente, que nasce na direita (pior em 640×360): resolver no HUD final (9.5).
- Sem limite de tempo por turno: quem fica parado segura a partida. Decidir com Nicolas.
- Num `user://` novo, a compilação de shaders do Lit cobre a tela por uns 20 s no primeiro combate; no PvP o outro lado só vê a espera. Rever na 9.1.
- O log do host vai em texto pronto: com idiomas diferentes o cliente leria no idioma do host. Rever na 10.7.

## Deferred from: Story 8.1 (2026-12-24)

- Conexão real pelo Steam (dois PCs, duas contas) ainda não testada: teste de Nicolas a partir de 2026-12-28.
- Se o Steam cair enquanto o host espera alguém, a tela não avisa: é preciso cancelar.
- Trocar o AppID 480 pelo do jogo quando houver conta Steamworks (Epic 10).
- Convite pela lista de amigos do Steam.

## Deferred from: Story 8.2 (2026-12-24)

- Subir `application/config/version` a cada entrega que mude a rede ou o balanceamento: é ela que impede versões diferentes de se enfrentarem.
- Partida com amigo, sem valer pontos.
- Atraso real para uma sala aparecer na busca do Steam: só simulado.

## Deferred from: Story 8.4 (2026-12-24)

- Decidir com Nicolas se o item usado no PvP deve ser gasto do save (hoje não é).

## Deferred from: Story 8.5 (2026-12-24)

- Turno e troca obrigatória sem limite de tempo no PvP: sugerido 60 s a Nicolas, sem resposta ainda.
- O painel do aluno cobre o fim do log do combate: resolver na 9.5.
- Incluir a camada 35 (aviso do controle) no mapa de camadas da arquitetura.

## Deferred from: Story 8.6 (2026-12-24)

- O leaderboard tem uma entrada por conta Steam e recebe o save que jogou por último: decidir com Nicolas se deve valer o melhor save.
- Não se sabe se o AppID 480 aceita criar o leaderboard; conferir no teste com o Steam e refazer com o AppID próprio (Epic 10).
- O host escolhe os dados de pontos; um host adulterado pode escolher valores dentro da faixa.

## Deferred from: Story 8.7 (2026-12-24)

- Fechar o jogo enquanto o cliente espera o resultado (até 10 s) ainda cobra os 20 pontos, mesmo com a luta encerrada.
- Conferir com o Steam real se `loggedOn()` já é falso quando a rede de quem caiu some; se não for, essa pessoa escapa da punição.
- Copiar ou restaurar arquivos de save à mão pode duplicar ou apagar a marca de partida aberta.

## Deferred from: Story 9.1 (2026-12-28)

- Primeira abertura leva cerca de 38 s sem cache de shaders (pré-compilação do Lit): avaliar uma tela de carregamento.
- Medir o Forward+ numa GTX 660 ou parecida (Epic 10).
- Placas com nomes no mundo ainda usam a fonte antiga: resolver na 9.3.
- Combate apertado em 640x360 (popup do dado e menu do aluno cobrem a HUD): resolver na 9.5.
- A lista do banner de subida de nível não rola pelo teclado se for muito longa.

## Deferred from: Story 9.2 (2026-12-28)

- O zoom do mapa dá 3,33 px de tela por pixel de arte: acertar para inteiro na 9.3.
- NPCs e o acompanhante de escolta seguem desenhados por código.
- A cor de aparência escolhida na criação não muda o sprite do aluno: decidir na 9.4.

## Deferred from: Story 9.3 (2026-12-28)

- De manhã, à tarde e à noite o mapa tem a mesma luz escura; só o ícone do período muda. Sugerir a Nicolas uma luz por período.
- Unidades longe continuam escuras no combate, pela névoa de visão: rever a leitura na 9.5.
- Arenas grandes abrem em 0,5×, com sprites pequenos.

## Deferred from: Story 9.4 (2026-12-28)

- As 16 espécies do litoral são provisórias nos dados e na arte: o bestiário é decisão de Nicolas.
- Pouco contraste entre a roupa do aluno e o fundo do retrato no painel do combate: resolver na 9.5.
- Criaturas não têm folha de andar própria.

## Deferred from: Story 9.5 (2026-12-28)

- Andar pela grade e mirar ataque em área só funcionam com o mouse: tratar na 9.8.
- O painel do inimigo no PvP mostra as energias dele: confirmar com Nicolas se é desejado.
- A lista completa de efeitos (além de 2) só aparece pelo mouse: rever na 9.8.
- A dica "Passe o mouse ou clique numa célula" ocupa espaço o tempo todo: rever com os glifos da 9.8.

## Deferred from: Story 9.6 (2026-12-28)

- O papel de detalhes da mochila não rola pelo controle: tratar na 9.8.
- Em itens de cura, a linha de efeito repete a descrição.
- Vender itens não existe: decidir com Nicolas se entra no jogo.

## Deferred from: Story 9.7 (2026-12-28)

- Nicolas precisa ouvir e aprovar as músicas e os efeitos.
- O controle deslizante de volume usa o desenho padrão do Godot, com pouco realce no papel: dar estilo na 9.9.
- Falas em ChoiceDialog não têm voz; alugar incubadora não toca som de compra.

## Deferred from: Story 9.10 (2026-12-28)

- Lampiões e janelas acesas à noite: opcional, se Nicolas quiser.
- Nicolas decide se a noite está escura ou clara demais (tabela PROFILES em map_light.gd).

## Deferred from: Story 9.11 (2026-12-28)

- Presentes dos pais, pergaminhos e adornos raros não têm preço e não se vendem: Nicolas decide se devem ter.
- Subir `config/version` no fechamento do Epic 9 (o balanceamento mudou).

## Deferred from: Story 9.8 (2026-12-28)

- O popup do dado cobre a criatura da vez e o cursor em arenas grandes: resolver na 9.9.
- Nicolas precisa jogar com um controle físico.

## Deferred from: Story 9.9 (2026-12-29)

- [Resolvido em 2026-12-29] Conferir no texto Grande: incubadora, estábulo, prova, carta, tenda da Provação, subida de nível, repertório e resultado do PvP (branch fix/texto-grande).

## Deferred from: Story 9.12 (2026-12-29)

- Com criaturas coladas, os números cobrem parte dos desenhos: ver com Nicolas depois de jogar.
- Sem teste automático: a tela de resultado do PvP esperando a última ação ser lida.

## Deferred from: Story 10.1 (2026-12-29)

- [Resolvido em 2026-12-29: nasce na hora] Nicolas decide: o ovo inicial nasce na hora ou em 5 dias (e com o que o aluno luta até lá).
- Fechar o jogo entre dar o nome e as boas-vindas faz a cena de nascimento repetir no próximo ovo.
- No cenário da aula, os prédios aparecem cortados no alto.

## Deferred from: Story 10.2 (2026-12-29)

- Save antigo com a missão da Agatha já feita e o ovo já chocado fica como `EGG_UNKNOWN`: a 10.4 decide o que mostrar.

## Deferred from: Story 10.6 (2026-12-29)

- Log `Error calling deferred method: 'GDScript::fit'`: `BigText.fit` adiado roda com a tela já liberada. Não falha teste; corrigir na 10.8.

## Deferred from: Story 10.4 (2026-12-29)

- Os retratos sorriem em cena triste: a 10.5 cria expressões.
- O nome da espécie do segundo ovo ainda é provisório ("Provisória do Litoral"): muda no bestiário do litoral.

## Deferred from: Story 10.8 (2026-12-29)

- Conferir na build exportada (10.10) se `lit_precompile.cfg` entra e se a primeira abertura segue rápida.
- Medir na máquina de referência (GTX 660): teste manual em `10-8-medicoes.md`.
- Juntar os redesenhos da grade no mesmo quadro (cerca de 4,5 ms por redesenho): só se a máquina de referência engasgar.

## Deferred from: Story 10.5 (2026-12-29)

- A abertura da tela de espaços pelo cartão do fim (save sem espaço livre) não tem teste: cobrir na 10.9.
- As falas do confronto (chaves `CUTSCENE.CONFRONTO`, `CUTSCENE.DESFECHO`, `CONFRONT`, `ENDING`, `SAVE.CONCLUDED`, `STORY.CONFRONTO_FINAL`) precisam de EN e IT na 10.7.
- Decisão de Nicolas: um selvagem Nv 5 do litoral, com iniciativa e crítico, derruba a criatura inicial Nv 1 (28 de dano contra 22 de Vida) antes do primeiro turno. Raro, mas possível.

## Deferred from: Story 10.7 (2026-12-29)

- Revisão de falantes nativos de EN e IT antes de vender nesses idiomas.
- PvP entre idiomas diferentes: o log da luta aparece no idioma do host.
- As criaturas do bestiário do litoral, quando descritas, precisam de EN e IT.

## Deferred from: Story 10.9 (2026-12-29)

- `lembrete_ovo` quase nunca toca, porque o ovo inicial nasce na hora: remover ou mover, a critério de Nicolas.
- `pedido_agatha` não toca se a missão for aceita na conversa e entregue antes da tarde do Dia 9: comportamento aceito.

## Deferred from: Story 10.10 (2026-12-29)

- Envio ao Steam: conta de parceiro, AppID próprio, depósito, loja e branch de teste (`docs/publicar-no-steam.md`).
- Tela de créditos com os avisos de licença de terceiros (Godot, GodotSteam, Steamworks, Lit, Dialogue Manager, assets de loja).
- Nome da empresa e direitos autorais no `.exe`; assinatura do executável.
- Medir a build na GTX 660 antes de publicar os requisitos mínimos.
