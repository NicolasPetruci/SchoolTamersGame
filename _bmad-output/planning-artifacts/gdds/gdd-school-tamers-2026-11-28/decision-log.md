# Decision Log — GDD School Tamers

| Data | Tipo | Decisão / Mudança | Origem |
|---|---|---|---|
| 2026-11-28 | estado | Workspace criado (intent: Create). Versão 0.1 draft. | gds-gdd |
| 2026-11-28 | fonte | Fontes: _bmad-output/project-context.md, docs/*.md (document-project), deferred-work.md, specs, cofre Obsidian STGame (Visão do Jogo, Decisões de Design). planning-artifacts/ estava vazia. | gds-gdd |
| 2026-11-28 | visão | Fantasia: explorar o mundo, obter monstros novos, conhecer NPCs marcantes e aprender coisas/magias novas nas aulas. Vibe RPG de mesa (rolagem de dados visível). | Nicolas |
| 2026-11-28 | mundo | A escola é uma ilha voadora que atravessa as regiões de um continente. Cada jogo = um continente. A ilha avança, novas áreas abrem e as já passadas ficam inacessíveis. | Nicolas |
| 2026-11-28 | estrutura | 3 anos letivos (ensino médio). Um mapa novo por ano. Cada ano tem uma cota semanal de aulas e atividades. | Nicolas |
| 2026-11-28 | progressão | O aluno progride como PERSONAGEM pelas aulas (magias, skills, build). Os monstros progridem explorando fora da escola. | Nicolas |
| 2026-11-28 | criaturas | Monstros permanentes só vêm de ovos. Selvagens não são domáveis. Ovo pode cair ao abater uma criatura fêmea. A chocagem é feita em incubadoras na escola. | Nicolas |
| 2026-11-28 | criaturas | Possível mecânica temporária: "ser auxiliado" (às vezes uma criatura selvagem se vira contra outra), sem domínio permanente. | Nicolas |
| 2026-11-28 | jogador | O aluno é o SUPORTE das criaturas no combate e usa skills conforme a build (mago/espadachim/curandeiro/defensor). As habilidades são trocáveis para reforçar o estilo de jogo. | Nicolas |
| 2026-11-28 | multiplayer | O "coop" é PvP 1v1 puro de combate, rankeado. Não é coop contra monstros. | Nicolas |
| 2026-11-28 | escopo | Projeto solo. Meta v1.0 = primeiro momento da história: escolher o primeiro ovo, chocar, aprender magia, conhecer NPCs base, lutar e explorar a primeira cidade (ovos, criaturas). | Nicolas |
| 2026-11-28 | arte | Pixel art clássica no estilo dos RPGs de monstros portáteis antigos. | Nicolas |
| 2026-11-28 | fonte | Novo input: cofre D:\CofreObsidian\RPGData (sistema SoH). Base forte para reaproveitar, mas não é idêntico. | Nicolas |
| 2026-11-28 | processo | Modo de trabalho: Facilitativo. Ordem: tipo de jogo → pilares → loop → mecânicas → seções RPG/Tática → demais seções → rascunho. | Nicolas |
| 2026-11-28 | fonte | Extração do RPGData: no SoH, Fraqueza arcana = recebe 2× (decisão do autor em 30/10), sem reflexo. Isso contradiz o código (×0,5 + reflexo). Pendente de decisão. | subagente RPGData |
| 2026-11-28 | fonte | A matriz 11×11 de tipos de criatura não existe no SoH; é criação do jogo e ainda não afeta o dano. Pendente de decisão. | subagente RPGData |
| 2026-11-28 | fonte | Reaproveitável do SoH: Pontos de Lista, repertório 10 guardadas/4 ativas, grades de custo por energia, Guardas, padrão de suporte reativo, sub-classe Domador (Vínculo Selvagem/Caça em Dupla), cuidados de mascote, Descanso, Áreas do Conhecimento como possíveis disciplinas. "Usos" foi renomeado para "Usarias". | subagente RPGData |
| 2026-11-28 | tipo | Tipo de jogo confirmado: RPG primário + Turn-Based Tactics (combate). Guias: rpg.md e turn-based-tactics.md. needs_narrative = true (o guia de tática recomenda narrativa). | Nicolas |
| 2026-11-28 | pilares | 5 pilares mantidos: (1) A escola faz o aluno, com os NPCs dentro deste pilar; (2) Toda criatura nasce com você; (3) Aluno e criatura lutam juntos, o coração do jogo; (4) Dados na mesa; (5) Uma viagem sem volta (pilar e estrutura). Desvio consciente da recomendação de 2–4 pilares. | Nicolas |
| 2026-11-28 | combate | As ações do aluno ficam fora do turno da criatura, sem consumir nem pular esse turno. O aluno pode agir fora do próprio turno para atrapalhar a criatura inimiga. Os números (quantas ações, custo, gatilho) serão definidos nas mecânicas. | Nicolas |
| 2026-11-28 | loop | Loop aprovado: escola → saída → exploração → retorno. Três ciclos: diário/semanal, combate e ano/região. | Nicolas |
| 2026-11-28 | tempo | Dia em 3 períodos. Manhã: aulas e atividades. Tarde: exploração ou aula de combate. Noite: exploração ou toque de recolher com NPCs. Cada exploração consome um período inteiro. No máximo 1 exploração por dia. Em dia sem aula, voltar da exploração pula um período. | Nicolas |
| 2026-11-28 | regra | Falta à aula ou cota semanal não cumprida gera advertência e não dá a skill/habilidade/nível daquela aula. Com 10 advertências: monstros recolhidos e 10 dias de aula obrigatória. Depois disso, recupera 1 monstro à escolha e os demais ficam confiscados. | Nicolas |
| 2026-11-28 | ilha | A ilha avança numa data fixa, após o período de provas. | Nicolas |
| 2026-11-28 | escola | Cura, chocagem de ovos e save só acontecem dentro da escola. (Resolve o item adiado "salvar no meio da luta pela bolsa".) | Nicolas |
| 2026-11-28 | repetição | Cada região tem comércio local (preços, itens, armaduras, armas) e ovos próprios. Provações concluídas com maestria somam pontos que desbloqueiam skills nas aulas. | Nicolas |
| 2026-11-28 | economia | Moedas vêm de missões de NPCs nas cidades e de uma mesada mensal da escola. Derrotar criaturas não dá moedas. | Nicolas |
| 2026-11-28 | tempo | Confirmado: em dia sem aula, a volta da exploração consome o período seguinte. | Nicolas |
| 2026-11-28 | itens | Poções da bolsa funcionam na exploração. A cura completa só acontece na escola. | Nicolas |
| 2026-11-28 | regra | Advertências: falta = 1, cota semanal não cumprida = 2. Zeram a cada ano letivo. Monstros confiscados (com 10 advertências) podem ser resgatados com pontos de Provação. | Nicolas |
| 2026-11-28 | derrota | Derrota na exploração: o aluno volta automaticamente para a escola e perde o resto do dia. O aluno fica fora do alcance dos inimigos; a derrota é quando todas as criaturas caem. | Nicolas |
| 2026-11-28 | provas | Provas são lutas sem itens, só o aluno e os monstros dele. | Nicolas |
| 2026-11-28 | MUDANÇA | A estrutura de 3 anos foi substituída: o jogo termina no fim do 1º ano letivo, e a cada quadrimestre a ilha troca de região. A v1.0 termina no fim do 1º mês, numa cena específica da história. Pendente: são 3 ou 4 regiões? | Nicolas |
| 2026-11-28 | mundo | 4 mapas: a ilha-escola (explorável) + 3 regiões, uma por quadrimestre. | Nicolas |
| 2026-11-28 | provas | Reprovar na prova: as criaturas chocadas de ovos daquela região ficam agressivas e não podem mais ser controladas nem domadas. | Nicolas |
| 2026-11-28 | aluno | 1 ação por rodada (atacar, curar, defender, habilidade, magia, item). Age fora do turno por reações com gatilho (opção B). Recursos próprios. Repertório de 10 conhecidas e 4 ativas, trocadas só na escola. Classe fixa escolhida no início (opção A). Acerto = d20 + atributo vs CE. | Nicolas |
| 2026-11-28 | skills | Skills iniciais: Cura Rápida (cura metade da vida da criatura), Ataque Rápido (reação a erro do inimigo), Defesa Rápida (reação a Técnica/Magia do inimigo), Atrapalhar (reação a 2 acertos seguidos do inimigo: reduz o acerto do próximo golpe). | Nicolas |
| 2026-11-28 | aluno | A reação consome a ação única da rodada. | Nicolas |
| 2026-11-28 | provas | Criaturas agressivas ficam no time, mas desobedecem. Podem ser guardadas. Itens futuros poderão domá-las de novo. | Nicolas |
| 2026-11-28 | skills | Cura Rápida: 10% da vida máxima, 10 Mana. Ataque Rápido: 1d6 + Combate, custa Vigor. Defesa Rápida: teste oposto 1d20 + Resistência; se vencer, anula o dano; custa Vigor. Atrapalhar: −1d4 no acerto, custa energia. Cada classe começa com 1 skill. | Nicolas |
| 2026-11-28 | skills | Aceitas as suposições: Cura → Curandeiro, Ataque → Espadachim, Defesa → Defensor, Atrapalhar → Mago. 10 Vigor / 10 Mana. Ataque Rápido rola acerto. | Nicolas |
| 2026-11-28 | ovos | 3 ovos iniciais: Dragão do Fim (ex-"Fagulha", nomeado pelo jogador), Lobo Negro do Mar, Serpente Basilisco de Duas Cabeças. | Nicolas |
| 2026-11-28 | ovos | Sexo visível só no sprite. Drop de 10–25% conforme a espécie. Ovos também vêm de ninhos (coletar) e de recompensas de missão. | Nicolas |
| 2026-11-28 | ovos | Chocagem de 1–10 dias conforme a espécie. Exige clima ou incubadora específica por raça (alugar ou subir amizade com o NPC de incubação). Adornos opcionais, comprados e por raça: atributos iniciais, troca de skill, ajuda a chocar. | Nicolas |
| 2026-11-28 | time | 3 criaturas, 1 em campo, estábulo na escola. Controle direto. Sinergia classe × tipo de criatura dá bônus de acerto. | Nicolas |
| 2026-11-28 | xp | Criaturas caídas recebem XP. Se subirem de nível, voltam com 1 de vida. (Resolve o item adiado sobre XP de criatura caída.) | Nicolas |
| 2026-11-28 | escopo | A mecânica "ser auxiliado" entra na v1.0. | Nicolas |
| 2026-11-28 | ovos | "Raça" = tipo de criatura (11 tipos). São 11 incubadoras, e os adornos são por tipo. | Nicolas |
| 2026-11-28 | sinergia | Sinergia por espécie × classe (bônus de acerto da criatura). Tabela de 0 a +3 proposta pelo facilitador para os 3 ovos iniciais [ASSUMPTION]. | Nicolas/facilitador |
| 2026-11-28 | auxílio | "Ser auxiliado" tem gatilho por rivalidade entre espécies (2+ inimigos) e por skill do aluno (Carisma vs CD). Dura até o fim da luta; depois a criatura foge. | Nicolas |
| 2026-11-28 | MUDANÇA | Encontros passam a ser aleatórios e escondidos no mato. Substitui os monstros visíveis de hoje. | Nicolas |
| 2026-11-28 | região | 1ª região: cidadezinha + arredores. 16 espécies por região: 4 de manhã, 4 de tarde, 4 de noite e 4 em qualquer horário. | Nicolas |
| 2026-11-28 | NPCs | Amizade de 1 a 7. Sobe conversando e escolhendo boas respostas. A passagem de nível exige uma missão de grau (presente, pegar algo, lutar, passar tempo). Cada nível libera itens, habilidades ou serviços. | Nicolas |
| 2026-11-28 | missões | Tipos: derrotar criaturas, entregar item, achar ninho, escoltar, questionário, encontrar lugar, falar com pessoas. Pagam mais que a mesada; podem pagar em itens. | Nicolas |
| 2026-11-28 | loja | Escola vende comida (Vida), líquidos (Vigor), poções (foco em Energia), mapas da cidade e itens básicos. | Nicolas |
| 2026-11-28 | equipamento | Aluno: 1 armadura, arma principal, arma secundária, 2 acessórios. Criatura: 1 armadura, 1 arma, 1 acessório. | Nicolas |
| 2026-11-28 | ovos | 4º ovo inicial: Tartaruga de Cristal, com foco em Defensor. Agora são 4 ovos, 1 por classe. Sinergia proposta: Mago +1 / Espadachim 0 / Curandeiro +2 / Defensor +3 [ASSUMPTION]. | Nicolas |
| 2026-11-28 | aulas | Aulas são atividades (quiz, minigame, luta de treino). Há aulas que dão XP e aulas específicas que dão skill se o aluno acertar/fizer tudo certo. Aluno vai do nível 1 ao 15. Semana de 7 dias com 4 aulas. As disciplinas são as 20 Áreas do Conhecimento do SoH. | Nicolas |
| 2026-11-28 | provação | Provação = combate contra o xamã de cada cidade, que usa uma criatura alfa (espécie local maior, reforçada, com ataques exclusivos). | Nicolas |
| 2026-11-28 | escopo | O designer recusou o faseamento proposto e escolheu a opção C: tudo na v1.0. Registrado como risco de escopo para projeto solo. | Nicolas |
| 2026-11-28 | provação | Maestria = derrotar todas as criaturas do xamã. Itens e ajudas externas ficam desabilitados durante a Provação. A criatura alfa tem ataques exclusivos e pode dropar um Pergaminho de Conhecimento, que ensina um desses ataques. | Nicolas |
| 2026-11-28 | aulas | A cota semanal é assistir às 4 aulas. Os dias das aulas são aleatórios a cada semana e partida, com eventos concorrentes. | Nicolas |
| 2026-11-28 | combate | O combate atual fica inteiro (arena, movimento, iniciativa, acerto, altura, críticos, fuga). | Nicolas |
| 2026-11-28 | CORREÇÃO | Fraqueza arcana = ×2, conforme o SoH. Substitui ×0,5 com reflexo. | Nicolas |
| 2026-11-28 | combate | A matriz de tipos de criatura passa a valer: ×1,5 em vantagem, ×0,5 em desvantagem. | Nicolas |
| 2026-11-28 | IA | A IA usa Técnicas e Magias. A criatura alfa usa ataques exclusivos. | Nicolas |
| 2026-11-28 | plataforma | Foco em PC, com teclado/mouse e controle. | Nicolas |
| 2026-11-28 | PvP | PvP online com matchmaking, usando o save próprio (aluno + 3 criaturas). Está na v1.0. Ligas: Ferro, Prata, Ouro, Esmeralda, Diamante, Infinito. Promoção: 100 pontos + 3 vitórias seguidas. Pontos por vitória = 1d10 + vitórias seguidas. | Nicolas |
| 2026-11-28 | arte/áudio | Pixel art clássica ("16x15", lido como 16×16), visão isométrica. Áudio em orquestra leve, com uma música por período. | Nicolas |
| 2026-11-28 | PvP | Derrota tira 1d20 pontos e zera a sequência. A pontuação pode passar de 10. | Nicolas |
| 2026-11-28 | provação | Maestria rende 1d20 pontos de Provação. Resgatar um monstro custa 10; desbloquear uma skill custa 15. | Nicolas |
| 2026-11-28 | arte | Personagens e criaturas em 16×16, tile isométrico em 32×16. Combate, Provação e PvP com trilha própria, composta futuramente. | Nicolas |
| 2026-11-28 | público | Fãs de RPG de monstros (Pokémon/Digimon) que gostam da profundidade de Persona/Metaphor/SMT. 12–18 anos, 3–4 h/dia, ~20 h/semana. | Nicolas |
| 2026-11-28 | USPs | (1) combate tático com o aluno dando suporte dinâmico; (2) exploração única por fase, com aleatoriedade e rejogabilidade em NG+; (3) criaturas criadas e treinadas pelo jogador, adaptadas ao estilo dele. | Nicolas |
| 2026-11-28 | dificuldade | Desafio: conseguir criaturas novas, Provações e aulas. Descanso: exploração, combate comum e diálogo. Sem seleção de dificuldade. NG+ até NG+7: cada ciclo dobra a vida e soma +0,25 ao dano das criaturas. | Nicolas |
| 2026-11-28 | técnico | 60 FPS. Requisitos mínimos de referência: Moonlighter (2018). Carregamento de no máximo 20 s. | Nicolas |
| 2026-11-28 | épicos | Aprovada a sequência de 10 épicos proposta. | Nicolas |
| 2026-11-28 | fora de escopo | Confirmado fora da v1.0: o resto do ano após o 1º mês, Android, troca de criaturas entre jogadores, coop contra monstros. | Nicolas |
| 2026-11-28 | métrica | Critério de sucesso do designer: "Quando eu sentir que estou construindo laços com meu monstro e avançando num dia a dia desgastante de estudo e me tornar o melhor domador de monstros." | Nicolas |
| 2026-11-28 | estado | Rascunho completo: todas as seções do gdd.md preenchidas, épicos detalhados em epics.md. Versão 0.9. Próximo passo: Finalize (auditoria do log, reconciliação de inputs, validação, itens abertos, polimento). | gds-gdd |
| 2026-11-28 | finalize-1 | Auditoria do decision-log aprovada como está. Inferências mantidas: o coop LAN é substituído pelo PvP online; a trilha autoral pode ficar fora da v1.0 (A7); os itens de combate do deferred-work vão para o E1. Deixados de fora: os cuidados de mascote e a sub-classe Domador do SoH. | Nicolas |
| 2026-11-28 | MUDANÇA | A matriz de tipos de criatura passa a entrar no cálculo do dano. Hoje não entra; o project-context.md precisa ser atualizado na arquitetura. | finalize-2 |
| 2026-11-28 | MUDANÇA | Na derrota total, o jogador volta para a escola e perde o resto do dia. Substitui "acordar perto do curandeiro com o time curado". | finalize-2 |
| 2026-11-28 | finalize-2 | Reconciliação de inputs: correções óbvias aplicadas (recuperação do aluno no campo, habilidade especial encerra o turno, troca obrigatória gratuita e por escolha do jogador, iluminação e tocha, ícones existentes, arena em rede, 5 histórias do deferred-work no E1 e 2 no E8). O despawn de monstro no cliente coop ficou obsoleto. Perguntas pendentes ao designer. | gds-gdd |
| 2026-11-28 | finalize-3 | Validação contra o checklist: 9 correções aplicadas (suposições aceitas removidas, acerto e dano do Ataque Rápido separados, esquivas padrão de 1, exploração de manhã em dia sem aula, termos padronizados como tipo de criatura/criatura/rankeada, tabela de épicos alinhada, detalhe de código retirado, história de rolagens visíveis no E1, suporte a controle no E4, faixas de áudio provisórias). 18 perguntas em triagem. | gds-gdd |
| 2026-11-28 | finalize-2 | Criada a subseção "Fantasia e Tom" com as palavras do designer (fantasia, critério de sucesso). | gds-gdd |
| 2026-11-28 | ADIADO | Itens que não bloqueiam a arquitetura e ficam para o balanceamento, o conteúdo ou a narrativa: piso/rebaixamento no PvP; Provação repetível; período da viagem vs da exploração; alcances, áreas, custo de subida e linha de visão; números faltantes (vida base, arredondamento, sinergia das 16 espécies, eventos aleatórios, mesada/preços, taxa de encontro, rivalidades/CD); IA do xamã e do PvP; % da métrica de playtest; limites de bolsa/pilha/raridade e atributos de equipamento; renovação de criaturas/magias por quadrimestre; atividade "treinar"; viagem rápida; NG+ composto ou linear; venda de itens; meta de memória. | gds-gdd |
| 2026-11-28 | combate | No máximo 4 inimigos selvagens na grade. A ninhada fica limitada a 4. | Nicolas |
| 2026-11-28 | aluno | Ação ativa a qualquer momento por um botão de intervir. Item usado pelo aluno também gasta a ação bônus da bolsa. Atributos: rola 1d4 e distribui livremente, com distribuição padrão por classe. | Nicolas |
| 2026-11-28 | save | O save guarda tudo (jogador, criaturas, vida atual etc.). Sem proteção contra trapaça na v1.0. | Nicolas |
| 2026-11-28 | missões | Missões expiram quando a região fecha. Algumas podem falhar: o jogador indeniza com dinheiro e pode ficar negativo. | Nicolas |
| 2026-11-28 | ESCOPO | Prova/reprovação e NG+ saem da v1.0. | Nicolas |
| 2026-11-28 | xp | Curva de XP da criatura crescente. Proposta registrada como suposição: 50·N·(N−1). | Nicolas/facilitador |
| 2026-11-28 | advertência | Falta = 1 advertência só, sem somar a cota. | Nicolas |
| 2026-11-28 | dano | Atributos e equipamento aumentam o dano. Imunidade existe (dano 0). Os demais modificadores do protótipo ficam. | Nicolas |
| 2026-11-28 | combate | Criatura que sai pelo Portal do Fim não volta na mesma luta. Os 11 bloqueantes estão resolvidos. | Nicolas |
| 2026-11-28 | finalize-5 | Polimento: doc_standards não está configurado, então só houve revisão de consistência (índice de suposições A1–A11, notas abertas consolidadas, frontmatter com status final e versão 1.0). | gds-gdd |
| 2026-11-28 | finalize-6 | needs_narrative = true. O designer escolheu rodar o gds-create-narrative agora, como próximo passo, antes do gds-game-architecture. Ele roda em contexto novo. | Nicolas |
| 2026-11-28 | finalize-7 | external_handoffs não está configurado; nada a executar. | gds-gdd |
| 2026-11-28 | FINAL | GDD v1.0 finalizado. Artefatos: gdd.md, epics.md, decision-log.md. Status: final. Itens abertos não bloqueantes adiados (ver entrada ADIADO). | gds-gdd |
| 2026-11-29 | estado | Update da v1.0 para a v1.1, sincronizando 6 decisões vindas do gds-create-narrative (narrative-design.md). | gds-gdd |
| 2026-11-29 | amizade | Cada conversa tem 3 respostas (−1/0/+1). Aversão ou afinidade do NPC à raça e à ambição ajusta: 1 aversão −2/−1/+1; 1 afinidade −1/+1/+2; 2 aversões −4/−2/+1; 2 afinidades −1/+2/+4. Suposição A12: 1 aversão + 1 afinidade se anulam. | Nicolas |
| 2026-11-29 | provação | Resolve o ADIADO 'Provação repetível': 1ª tentativa obrigatória, a história segue com derrota; nova tentativa de maestria 1 vez por semana enquanto a região estiver aberta. | Nicolas |
| 2026-11-29 | finais | Jogo completo com 3 finais (só cutscene e diálogos finais mudam): Perfeito (amizade 7 com os 12 NPCs principais + todas as Provações: passa de ano), Transferência (só um dos dois: perde a bolsa), Trágico (nenhum: o personagem morre). Fora da v1.0. | Nicolas |
| 2026-11-29 | v1.0 | Cena final da v1.0 = confronto com os rivais (beat 12). Se o jogador perder, vale a derrota na exploração e a cena se repete no dia seguinte. | Nicolas |
| 2026-11-29 | aluno | Criação do aluno ganha raça (8 raças do SoH, não as 24 sub-raças) com bônus de atributo como no SoH, adaptados ao ST, e ambição (domador, militar, estudante), sem efeito em combate. Assets do aluno: 8 raças × 4 classes. | Nicolas |
| 2026-11-29 | economia | Carta dos pais todo fim de mês: dinheiro + 1 item pedido grátis (comida da mãe ou adorno do pai), entregue na carta seguinte. | Nicolas |
| 2026-11-29 | mundo | Cada região tem 2 ecossistemas com 16 espécies, 1 cidadezinha e 1 xamã cada (32 espécies por região). Região 1: litoral (Allegria) + planície/cânion (Pazienza); Região 2: vulcão + savana; Região 3: deserto + ilhas voadoras. v1.0 só com o litoral (16 espécies, 1 Provação). Espécies ficam para o bestiário. | Nicolas |
| 2026-11-29 | ADIADO | Para o balanceamento: tabela de bônus por raça, pontos por nível de amizade e aversões de cada NPC, valor e itens da carta dos pais, bestiário. | gds-gdd |
| 2026-11-29 | finalize | v1.1 finalizada. Auditoria: as 6 decisões estão no gdd.md (M3 Amizade, M4 Provações, Win/Loss Finais, Character System, Economy, M3 Regiões/Level Types/Assets/Out of Scope) e no epics.md (E2, E4, E5, E6, E7, E10). Reconciliação feita contra narrative-design.md. Revisão de consistência inline nas seções alteradas (doc_standards não configurado). Nenhum bloqueante para a arquitetura. Próximo passo: gds-game-architecture. | gds-gdd |
| 2026-11-29 | raça | Tabela de bônus por raça criada (valores iniciais, A13): cada raça soma +3/−1 (saldo +2), condensando as sub-raças do SoH. Humano +1 em 3 à escolha/−1 à escolha; Elfo +1 Mag/+1 Con/+1 For/−1 à escolha; Anão +2 Res/+1 Per/−1 Mag; Orc +2 Res/+1 Com/−1 Car; Goblinoide +1 Per/+1 Sen/+1 Com/−1 Con; Semi-Criatura +1 Res/+1 Con/+1 Per/−1 For; Fada +2 Mag/+1 Car/−1 Com; Amaldiçoado +1 Com/+1 Mag/+1 Sen/−1 Car. Habilidades raciais do SoH ficam de fora. | Nicolas/facilitador |
| 2026-11-29 | amizade | Limiares por nível: 4/6/8/10/12/14 (54 por NPC, ~650 para os 12). Pontos travam no limiar até a missão de grau. Negativos baixam o saldo até 0, sem derrubar nível. 1 conversa pontuada por NPC por dia; até 3 NPCs no toque de recolher, 1 nos outros períodos (A14). Aversão de raça some no nível 5. Atitudes dos 12 NPCs estão no narrative-design.md. A amizade com Cássio só abre depois do beat 12. | Nicolas/facilitador |
| 2026-11-29 | economia | Carta dos pais = 25% da mesada (A15). Pedido de 1 item grátis nas cartas dos meses pares: Pão caseiro, Torta da mamãe, Chá de ervas da vó, Adorno entalhado ou Ninho de palha trançada. Pacote de partida no Dia 1 com 3 Pães caseiros (único item dos pais na v1.0). | Nicolas/facilitador |
| 2026-11-29 | ADIADO | O bestiário fica para a finalização do conteúdo. | Nicolas |
| 2026-11-29 | pvp | Desconexão no PvP: quem desconecta perde 20 pontos fixos e zera a sequência; o oponente não ganha pontos e mantém a sequência (suposição). Decidido durante o gds-game-architecture. | Nicolas |
