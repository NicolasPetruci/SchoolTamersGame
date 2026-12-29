---
name: School Tamers
status: final
created: 2026-11-29
updated: 2026-11-29
design: ./DESIGN.md
form_factor: 'PC Windows (Steam): mesa com teclado+mouse e sofá com controle'
sources:
  - ../../gdds/gdd-school-tamers-2026-11-28/gdd.md
  - ../../narrative-design.md
  - ../../game-architecture.md
---

# EXPERIENCE.md — School Tamers

## Foundation

- **Plataforma:** PC Windows, distribuído pelo Steam, com dois modos de uso de igual peso: **mesa**
  (teclado + mouse, monitor) e **sofá** (controle, TV). Todo o jogo, inclusive as reações do aluno no
  combate, é jogável **só com o controle** (requisito do GDD).
- **Engine:** Godot 4.7.2, com a UI feita em nós Control montados por código (`_build_ui()`) e camadas
  `CanvasLayer` fixas (ver project-context).
- **Resolução:** base de 640×360, com escala inteira.
- **Idiomas:** PT-BR, EN e IT, por `tr("CHAVE")`.
- **Identidade visual:** DESIGN.md.

## Information Architecture

Tudo fica a no máximo dois níveis da tela de jogo. O Caderno abre com um botão de qualquer lugar fora do
combate.

- **Título:** Novo Jogo · Continuar (3 slots) · PvP Rankeado · Opções · Sair.
- **Criação do aluno** (linear, com voltar): Nome e aparência → Raça (com os bônus) → Classe (com a skill
  inicial) → Atributos (rola 1d4 e distribui, com a sugestão da classe; Story 2.2) → Ambição → Confirmação.
- **Hub da escola** (mapa explorável): Salas por professor · Incubadoras · Estábulo · Loja do Teo ·
  Cantina · Dormitório · Observatório · Biblioteca · Pátio · Arenas · Direção.
  - **Save e cura** acontecem só no **Dormitório**.
  - **Sair para a região** fica no cais ou na torre de saída, e consome um período.
- **Região** (mapa explorável): Vila Allegria (Xamã, missões, comércio local), arredores com encontros e
  ninhos, e a volta à escola.
- **Caderno do Aluno** (pausa, diegético): é o menu principal. As abas, ciclando com LB/RB ou Q/E:
  1. **Calendário:** semana atual, aulas sorteadas, cota, beats já revelados, advertências.
  2. **Bolsa:** mochila de couro com 4 bolsos (Criaturas, Cura, Gerais, Chave); itens como objetos.
  3. **Criaturas:** time de 3 + estábulo, atributos, ataques, evolução, equipamento.
  4. **Bestiário:** livro com as espécies vistas e chocadas, por ecossistema e período.
  5. **Amizades:** rostos dos NPCs, nível de 1 a 7, progresso até o limiar, missão de grau pendente.
  6. **Missões:** ativas, disponíveis, concluídas, falhadas e expiradas.
  7. **Biblioteca:** os 10 documentos de lore encontrados e as cartas dos pais.
  8. **Opções:** áudio, vídeo, idioma, controles, acessibilidade.
- **Combate** (overlay na grade, sem navegação de menu): HUD fixa + menu de ação da criatura no turno
  dela + Intervir a qualquer momento.
- **Diálogo e cutscene:** caixa de papel com respostas; as cutscenes podem ser puladas ou aceleradas.
- **Aula:** tela da atividade (quiz, minigame ou luta de treino) com resultado e skill aprendida.
- **Incubadora:** escolher ovo → incubadora ou clima → adorno opcional → contagem de dias.
- **PvP:** Lobby (liga atual, pontos, sequência) → Procurar partida → Combate → Resultado (pontos ±) →
  Lobby.

**Fechamento:** toda necessidade do GDD tem uma superfície, e toda superfície tem uma jornada.
[NOTE FOR UX: as telas de cada minigame de aula ficam para o design de conteúdo.]

## Voice and Tone

Microtexto de escola com alma de RPG de mesa:
- **Menus** com voz de anotação de caderno, curta e em primeira pessoa do aluno ("Cota da semana: 2 de 4
  aulas").
- **Rolagens** sempre explícitas ("d20 (14) + Combate 3 = 17 vs CE 15: acerto!").
- **Erros** ditos com calma e solução ("Não dá para salvar aqui. Volte ao dormitório.").
- **Momentos grandes** com banners curtos no estilo Persona ("PROVAÇÃO!", "NOVA SEMANA", "OVO CHOCOU!").
- **A voz do vilão** e do roubo é a única que usa o vermelho-serpente.
- **Sem jargão de sistema:** "Advertência" em vez de "warning"; "Ação do aluno" em vez de "AP".

## Component Patterns

- **Item de menu:** o direcional ou o analógico navega; A/Enter confirma; B/Esc volta um nível. O foco
  usa `{colors.star-gold}`. O mouse sobre um item equivale ao foco.
- **Aba do caderno:** LB/RB ou Q/E ciclam as abas; a aba lembra a última posição do cursor.
- **Painel de criatura:** só leitura no combate. As barras animam até o valor novo em ~0,3 s, e o número
  muda na hora.
- **Indicador de ação do aluno:** a gema acende no início da rodada e apaga quando a ação é usada, seja
  como Intervir ou como reação.
- **Prompt de reação:** abre quando um gatilho dispara.
  - Um botão aceita e outro recusa.
  - Com vários gatilhos, as opções aparecem lado a lado e o direcional escolhe.
  - **Solo:** espera sem limite. **PvP:** timer de 15 s; quando estoura, conta como recusa.
- **Botão Intervir:** sempre visível no painel do aluno enquanto a ação estiver disponível. Apertado, abre
  o menu de skills ativas do aluno (4), e a ação acontece no próximo ponto de interrupção.
- **Popup do dado:** aparece em toda rolagem relevante: acerto, teste oposto, fuga, iniciativa, drop de
  ovo, pontos de liga.
- **Log de rolagens:** painel recolhível com as últimas 20 rolagens e as contas.
- **Diálogo com escolhas:** três respostas, normalmente negativa, neutra e positiva, **sem** mostrar os
  pontos de amizade. Depois da escolha, um ícone discreto sobe ou desce no rosto do NPC.

## State Patterns

- **Vida baixa (< 25%):** a barra fica `health-low` e pisca devagar, e há um som curto.
- **Criatura caída:** o painel fica acinzentado. Se houver reserva viva, abre na hora a escolha da
  substituta (troca obrigatória gratuita).
- **Ação do aluno gasta:** a gema apaga e o botão Intervir fica desabilitado até a próxima rodada.
- **Janela de reação aberta:** a grade congela, o resto da HUD escurece 30% e a grade continua visível.
- **Beat pendente:** quando o aluno está na região e um beat da história é marcado, um ícone de carta
  aparece na faixa do calendário ("Algo aconteceu na escola"), e o beat toca ao voltar.
- **Advertências:** o contador no Calendário muda de cor em 5 e em 8, e um aviso aparece antes de faltar
  a uma aula.
- **Região prestes a fechar:** um aviso no Calendário 7 dias antes, depois 3 dias, depois 1 dia; as
  missões que vão expirar ficam marcadas.
- **Save corrompido:** o slot aparece como "Página rasgada" e oferece o backup.
- **PvP, desconexão:** quem ficou vê "O oponente saiu. Esta partida não vale pontos para você."
  e volta ao lobby. Quem saiu vê, ao abrir o jogo, "Você saiu de uma partida: −20 pts".
- **Controle desconectado:** o jogo pausa e mostra "Reconecte o controle"; no PvP, só o timer de reação
  continua.
- **Carregamento:** uma transição diegética (página do caderno virando, ou a ilha planando), nunca um
  spinner solto.

## Interaction Primitives

| Ação | Controle | Teclado + mouse |
|---|---|---|
| Mover (overworld) | Analógico esq. / D-pad | WASD / setas |
| Confirmar / interagir | A | Enter / clique esq. |
| Voltar / cancelar | B | Esc / clique dir. |
| Abrir o Caderno | Start | Tab |
| Abrir a Bolsa direto | X | Espaço |
| **Intervir** (combate) | **Y** | **R** |
| Aceitar reação / recusar | A / B | Enter / Esc |
| Ciclar abas | LB / RB | Q / E |
| Log de rolagens | Select | L |
| Câmera do combate | Analógico dir. | Arrastar / WASD (sem unidade selecionada) |
| Zoom do combate | LT / RT | Roda do mouse |
| Acelerar texto e dado | Segurar A | Segurar Enter |

- **Ações destrutivas** pedem confirmação por segurar o botão: desistir da Provação, soltar uma criatura,
  sair do PvP.
- **Vibração** leve ao acertar, média ao receber um crítico e forte no 20 natural.

## HUD & Diegetic UI

Referências visuais: [HUD de combate com a janela de reação](mockups/key-combat-hud.html) · [Caderno do Aluno, aba Calendário](mockups/key-notebook.html). Os documentos vencem os mockups em qualquer conflito.

**Diegéticos** (existem no mundo):
- o **Caderno do Aluno** (menu principal);
- o **Bestiário** (livro);
- os **livros e pergaminhos** da Biblioteca;
- as **cartas dos pais**;
- os itens como objetos: poções, selas, espadas, varinhas, adornos;
- a **tocha** do aluno, cuja luz é a própria visibilidade da noite.

**Não-diegéticos** (overlay):
- a faixa do calendário;
- as moedas;
- a HUD de combate;
- o popup do dado;
- o prompt de reação;
- os banners do estilo Persona.

**Hierarquia no combate:**
1. **Crítico, sempre opaco:** os painéis das criaturas, o indicador de ação do aluno e o prompt de reação.
2. **Secundário:** a barra de iniciativa e o log recolhido.
3. **Transitório:** o popup do dado e os números de dano.

**Fora do combate:** a faixa do calendário fica sempre visível no overworld e some nas cutscenes. Nada
crítico some durante o combate.

## Input Schemes

- **Controle (de igual peso):**
  - **Glifos:** trocam conforme o dispositivo detectado (Xbox, PlayStation, Switch Pro ou Steam Input).
  - **Grade:** o cursor na grade do combate tem passo por célula, e segurar acelera.
- **Teclado + mouse:**
  - **Combate:** o mouse arrasta a unidade e a câmera, como no protótipo; cada ação de mouse tem um
    equivalente no teclado.
  - **Foco:** o mouse sobre um item equivale ao foco do controle.
- **Steam Deck:** tratado como controle, com um teste de legibilidade de 11px na escala 2×.
  [ASSUMPTION: verificação no Deck não é meta da v1.0]
- **Remapeamento:** tela completa nas Opções, com detecção de conflito e "restaurar padrão" por esquema.
- **Prompts contextuais:** o glifo de interação aparece só perto de algo interagível.

## Game Feel & Juice

- **Rolagem do d20:** gira e assenta em ~0,8 s, com um "clac" de dado na mesa. O **20 natural** faz flash
  `crit-success`, uma parada de ~80 ms, tremor leve e um acorde. O **1 natural** faz o dado cair torto,
  com um tom grave e um flash `crit-fail`.
- **Acerto:** número de dano flutuante na fonte mono, piscada branca de 1 frame no alvo e vibração leve.
  **Altura** (dano ×2) mostra um selo "▲×2".
- **Reação disparada:** a gema do aluno pulsa `reaction` e o prompt entra com um corte diagonal.
  **Reação aceita:** um feixe curto do aluno até o alvo.
- **Nascimento de ovo:** a casca racha em 3 tempos, e então vêm um flash, o som próprio do nascimento e o
  nome dado pelo jogador.
- **Nova semana, Provação e vitória:** banners com corte diagonal no estilo Persona, de ~1,2 s.
- **Ajustável:** nas Opções, a velocidade do dado tem três valores (normal, rápida, instantânea), e um
  modo **reduzir efeitos** zera tremor, flash e parada, mantendo os números e os sons.

## Accessibility Floor

Padrão comercial (inspirado nas diretrizes da AbleGamers e do Xbox):
- **Controles remapeáveis** para todas as ações, nos dois esquemas.
- **Modos para daltonismo** (protanopia, deuteranopia, tritanopia). As barras e os críticos nunca dependem
  só da cor: há ícone, número e forma.
- **Tamanho do texto** com 3 níveis, e um tamanho mínimo efetivo para a leitura no sofá.
- **Legendas** para todos os sons importantes ("O ovo racha", "Rugido da criatura alfa").
- **Reduzir efeitos** (tremor, flash, parada) e velocidade do dado ajustável.
- **Tempo:** no solo, a reação tem 10 s (decisão de 2026-12-29), com opção de 20 s ou sem limite. No PvP, o timer de 15 s
  aparece em texto e em anel.
- **Segurar ou alternar** nas ações de segurar (acelerar texto, confirmações destrutivas).
- **Texto do diálogo** com avanço manual por padrão; avanço automático opcional.

## Responsive & Platform

- **Mesa:** dicas mais densas, foco pelo mouse, log de rolagens aberto por padrão.
- **Sofá:** anéis de foco maiores, texto no nível médio por padrão, log recolhido e margem segura de 16px.
- **Âncoras fixas:** as âncoras da HUD não mudam entre os modos. Só mudam a escala e a densidade.

## Inspiration & Anti-patterns

**Inspiração:**
- Pokémon: a leitura instantânea dos painéis e barras de combate.
- Persona: o calendário como personagem, as transições ousadas e os laços sociais visíveis.
- RPG de mesa: a conta da rolagem sempre à mostra.

**Anti-padrões:**
- esconder a matemática do dado;
- modais empilhados;
- usar `serpent-red` em erro comum;
- texto longo em cortes diagonais;
- exigir reflexo no modo solo;
- mostrar os pontos de amizade numéricos ao escolher uma resposta, porque isso quebra a conversa;
- menus a mais de dois níveis da tela de jogo.

## Key Flows

### Lia chega à ilha e enfrenta os herdeiros no fim do primeiro mês

Lia é Defensora, fada, com a ambição de "estudante comum". Joga com controle no sofá.

1. **Embarque.** A cutscene da ilha nos ombros de Zéfiro é pulável. Os pais entregam o bilhete e 3 Pães
   caseiros, que vão para o bolso Cura da mochila. Aparece a primeira dica: "Start abre o Caderno".
2. **O ovo.** A Madre Tessália mostra os 4 ovos em cartões de papel, com a sinergia por classe em
   estrelas. Lia escolhe a Tartaruga de Cristal. A incubadora mostra "5 dias".
3. **A semana.** A faixa do calendário mostra "Seg · Manhã · Cota 0/4". No Caderno, a aba Calendário
   mostra as aulas sorteadas. Lia falta a uma e vê a advertência subir, com aviso antes.
4. **O nascimento.** A casca racha em 3 tempos, aparece o banner "OVO CHOCOU!" e Lia dá o nome Brisa à
   criatura.
5. **A Provação.** O banner "PROVAÇÃO!" entra em corte diagonal. Os itens da bolsa aparecem riscados no
   Caderno. O d20 do tubarão alfa sai 20 natural: flash dourado, parada, tremor. Lia perde a maestria,
   mas a aba Calendário anota "Nova tentativa: próxima semana".
6. **Os sumiços.** Na região, Lia vê o ícone de carta na faixa: "Algo aconteceu na escola". Ao voltar,
   vem a cutscene da incubadora arrombada. Pela primeira vez aparece o **vermelho-serpente**, no bilhete
   amassado.
7. **Clímax.** No confronto com Cássio, a criatura inimiga usa uma Técnica. A gema `reaction` de Lia
   pulsa e o prompt mostra "Defesa Rápida: Resistência vs acerto". Ela aperta A. Os dois dados rolam lado
   a lado no centro, o dela vence, o dano é anulado e um selo de escudo bate na tela. O ovo roubado é
   recuperado e o banner de vitória entra. Lia sente que a dupla venceu, não só a criatura.
8. A cena final da v1.0 fecha com o gancho do selo e volta ao título.

### Davi sobe para a liga Prata no PvP

Davi é Espadachim, orc, joga na mesa com um controle de PlayStation, e está com 97 pontos e 2 vitórias
seguidas na liga Ferro.

1. No Lobby, o painel mostra "Ferro · 97 pts · Sequência 2" e os glifos de PlayStation. Ele aperta
   "Procurar partida" e o lobby do Steam encontra um oponente da mesma liga.
2. A partida começa com um banner de corte diagonal. A arena procedural com terreno aparece igual nos dois lados, e a barra de iniciativa mostra
   a ordem.
3. A criatura inimiga erra um ataque. A gema de Davi pulsa, o prompt de **Ataque Rápido** entra com o anel
   de 15 s e ele aceita aos 11 s. O d20 mostra a conta inteira.
4. **Clímax:** a última criatura do oponente cai. O resultado mostra o d10 rolando, "+7 + sequência 3 =
   +10", e então "**107 pts · 3 vitórias seguidas → PROMOVIDO: PRATA**", com um banner dourado-estelar e
   vibração forte. A promoção é lida em dados à vista, como na mesa.
5. De volta ao Lobby, a liga Prata aparece com o novo emblema.
