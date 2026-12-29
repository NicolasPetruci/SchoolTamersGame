# Story 10.9: o mês inteiro, relatório

Data: 2026-12-29. Branch `feat/10-9-mes-inteiro`, Godot 4.7.2, tudo headless e com APPDATA próprio.

O roteiro fica em `tools/smoke/month/` e roda com `run_month.ps1` (perfis, interrupções e saves antigos). Ele não substitui a partida manual: não julga ritmo, clareza nem diversão.

## Resultado final

| Verificação | Resultado |
|---|---|
| `--import` | código 0, sem SCRIPT ERROR |
| Suíte gdUnit4 | 2767 casos em 204 arquivos, 6 partes com código 0 |
| Fumaças do combate | 7 OK, hash `4cb816d1e1483524064681b25e8dac9c` |
| `run_month.ps1` | 30 de 30: 15 meses, 12 interrupções (cada uma com retomada), 3 saves antigos do repositório |

## Perfis e sementes

Sementes 1, 2 e 3 em cada perfil. Os dias são as sementes 1 / 2 / 3. "Fecho" é o dia do cartão do fim; depois vêm 4 dias de jogo livre, já no mês 2. A cada dia: salva pelo dormitório, confere o arquivo, volta ao título, aperta "Continuar" e compara o estado inteiro (30 a 41 vezes por jogada). Cada jogada leva de 30 a 85 s.

| Perfil | O que faz | Fecho | Último dia | Lutas (vitórias/derrotas/fugas) |
|---|---|---|---|---|
| cuidadoso | aulas, conversas, guarda o segundo ovo | 28 / 29 / 28 | 32 / 33 / 32 | 7/0/0, 7/3/0, 7/0/0 |
| descuidado | falta, perde, é punido | 36 / 39 / 38 | 40 / 43 / 42 | 1/2/0, 2/2/0, 1/2/0 |
| explorador | vila quase todo dia, mato, ninhos, barraca | 34 / 35 / 28 | 38 / 39 / 32 | 11/5/3, 14/6/4, 22/1/8 |
| sem_ovo | recusa o pedido da Agatha | 28 / 28 / 28 | 32 / 32 / 32 | 7/0/0, 8/4/0, 8/1/0 |
| ovo_chocado | choca o segundo ovo antes do roubo | 28 / 28 / 28 | 32 / 32 / 32 | 16/0/0, 15/0/0, 14/0/0 |

- O ovo inicial nasceu na hora nas 15 jogadas.
- Roubo do ovo do jogador (cuidadoso, descuidado, explorador): o ovo sai e volta depois do confronto. Roubo pelos ovos da Agatha (sem_ovo, ovo_chocado): aplicado e marcado como devolvido.
- Descuidado: advertências, detenção, escolha da criatura, Provação perdida e confronto perdido nas três sementes.
- Regras conferidas todo dia: dia não volta, período e advertências na faixa, time até 3, Vida na faixa, criaturas não somem, segundo ovo nem some nem duplica, uma incubadora por ovo, beats sem repetição, na ordem, depois do dia e do requisito.

## Beats

Os 12 beats da narrativa são 17 ids no jogo. Todos aconteceram em todas as jogadas, menos `pedido_agatha` em 8 das 15 (cuidadoso 1, descuidado 1-3, explorador 1-3, ovo_chocado 1). Motivo: a missão foi aceita pela conversa no dia 8 e entregue antes da tarde do dia 9, e aí a condição `agatha_com_assunto` (Story 10.2) é falsa. O segundo ovo é dado do mesmo jeito, pela missão.

`lembrete_ovo` (dia 6, fora dos 12) não disparou em nenhuma jogada: o ovo inicial nasce na hora e nenhuma jogada tinha outro ovo antes do dia 6.

## Problemas achados

### Corrigido

**Cartão do fim: gravação com falha perdia o fim da v1.0.** Se a gravação no espaço em uso falhasse, a tela de espaços abria; ao apertar "Voltar" sem gravar, o jogo ia para o título porque `current_slot` continuava marcado. O save anterior ficava inteiro, mas o confronto tinha de ser refeito. Correção: `SaveSlotsUI` ganhou o sinal `saved` e o cartão só sai quando ele chega (`scenes/common/ending_card.gd`, `scenes/save_slots/save_slots.gd`).

Testes em `tests/scenes/test_story_confrontation.gd`:
- `test_a_failed_save_keeps_the_ending_card_until_the_game_is_saved` (falhava antes, passa depois);
- `test_without_a_free_slot_the_ending_card_opens_the_slot_screen` (pendência do `deferred-work.md`; já passava).

**Jogo morto entre as duas renomeações da gravação.** O slot aparecia como "Página rasgada" e o `.tmp` completo, com o save novo, era ignorado. Correção: sem `.json` e com `.tmp` que passa pela mesma validação de um save, `SaveService.read` promove o `.tmp` (ao listar os slots ou carregar); o `.bak` não é tocado. `.tmp` pela metade ou inválido segue o caminho do backup, e com o `.json` no lugar o `.tmp` é ignorado. Testes em `tests/systems/save/test_save_service.gd` (6 novos).

| Mortes durante gravação em laço | Mortes | Caíram sem `.json` | Slot rasgado ao abrir |
|---|---|---|---|
| Antes (2 rodadas) | 48 | 8 | 8 |
| Depois (3 rodadas) | 72 | 6 | 0 |

Na janela logo antes das renomeações, o `.bak` já foi apagado e o `.json` ainda está inteiro: nada muda ali.

**Teste intermitente `test_going_back_and_forth_counts_as_steps`.** Causa: grupo misto (20% por padrão) com duas espécies rivais; uma vira ajudante do jogador antes do 1º turno (Story 5.4) e pode derrubar a outra, e a luta acaba na abertura. Reproduzido com a semente de combate da falha (1963804861): a Vida de sobra da criatura do teste não protege disso. Correção: `mixed_group_chance = 0` em `test_region_encounters.gd` e `test_region_closed.gd`, os dois que abrem encontro real na vila sem zerar a chance (`test_region_eggs.gd` e `test_quest_flow.gd` já zeravam). Não muda o jogo.

### Para o autor decidir (nada mudado)

2. **`pedido_agatha` pode não tocar** (ver Beats). Proposta, se a cena for obrigatória: tocar a fala de missão pronta (`P1`/`P2`) mesmo com a missão já entregue, ou só oferecer a missão pela conversa depois do beat.
3. **`lembrete_ovo` na prática não dispara** (ver Beats). Proposta: remover o beat ou movê-lo para depois de o jogador poder ter um ovo.
4. **Save sem os beats e já depois do dia 24** (montado à mão, como um save anterior à Epic 10): a história não anda mais e a v1.0 não fecha. O jogo abre e segue em jogo livre. Só importa se existir save assim fora das builds de desenvolvimento.
5. **Saldo negativo** apareceu no explorador. É a indenização (Story 6.4), prevista. Fica como está.

Os itens 2, 3 e 4 ficam como estão, por decisão de quem coordena a story (2026-12-29). O item 1 foi implementado (ver Corrigido).

## Atalhos do roteiro

- Andar: o avatar aparece ao lado do lugar ou na célula de mato.
- Vencer ou perder: um lado fica com 1 de Vida (lutas da história e parte das selvagens) e a luta segue pelas regras. Nas "honestas", o turno do jogador é jogado pela IA do combate. A reação é sempre recusada.
- Luta com mais de 40 turnos seria encerrada à força (não aconteceu).
- Botões apertados pelo sinal `pressed`, lugares pelo evento de clique, "segurar" por `hold(true)`: foco, sobreposição, botão desabilitado e navegação por teclado ou controle **não** são conferidos.
- Criação do aluno, incubadora, estábulo e caderno: pelos métodos das telas.
- Cenas puladas, menos no cuidadoso.
- "Fechar e abrir" diário: limpa o `GameState` e volta ao título no mesmo processo. Nas interrupções o processo é morto de verdade (`OS.kill`) e reaberto.
- Disco sem permissão: uma pasta no lugar do `.tmp` (só no teste gdUnit4).

## O que não foi testado

- Partida manual, janela e desenho (tudo headless), áudio.
- Disco cheio de verdade e permissão negada pelo sistema.
- Morte durante a criação do aluno, o nascimento ou o cartão do fim.
- Idiomas além do pt_BR, PvP, Steam, build exportada.
- Saves antigos: os 3 do repositório entram no `run_month.ps1`. Três variantes montadas à mão a partir de um save atual (sem os sistemas posteriores à 4.1; dia 40 sem história; segundo ovo sem marca) foram rodadas uma vez e não ficaram no repositório.
