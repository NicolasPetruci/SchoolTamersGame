# School Tamers — Development Epics (v1.0: primeiro mês)

Detalhamento dos épicos resumidos no [gdd.md](gdd.md). As histórias aqui são de alto nível; o `gds-create-epics-and-stories` é quem as quebra em detalhe.

---

## E1 — Base de regras
- **Meta:** alinhar o combate que já existe às regras do GDD.
- **Inclui:**
  - Fraqueza arcana passa a ser ×2.
  - Matriz de tipos de criatura entra no cálculo do dano (×1,5 / ×0,5).
  - IA passa a usar Técnicas e Magias.
  - Renomear "Usos" para "Usarias".
  - Unificar as duas pipelines de efeitos.
  - Rolagens visíveis na tela: d20, dado de dano e testes opostos (pilar 4).
  - Itens do deferred-work ligados ao combate.
- **Não inclui:** o aluno no combate (fica para o E2).
- **Depende de:** nada.
- **Entrega jogável:** combate solo contra criaturas que usam o kit completo, com o dano correto.
- **Histórias:**
  1. Fraqueza ×2.
  2. Multiplicador da matriz de tipos.
  3. IA com Técnicas e Magias.
  4. Renomear Usarias.
  5. Unificar os efeitos.
  6. Criatura caída recebe XP e, se subir de nível, volta com 1 de Vida.
  7. Unidade atordoada passa a contar a duração de guardas e efeitos negativos.
  8. Purificação passa a limpar o atordoamento e o veneno, e não só o marcador.
  9. Guarda consumida remove a defesa temporária que ela dava.
  10. A bolsa deixa de abrir com Espaço durante o combate.
  11. A criatura que saiu pelo Portal do Fim não pode voltar por troca voluntária e fica fora até o fim da luta.
  12. Mostrar na tela as rolagens de d20, de dano e de testes opostos. Se o protótipo já faz isso, a história vira só conferência.

## E2 — Aluno no combate
- **Meta:** o pilar 3, aluno e criatura lutando juntos.
- **Inclui:**
  - Escolha de classe: Mago, Espadachim, Curandeiro ou Defensor.
  - Criação do aluno: nome, aparência, raça (8 raças do SoH, com bônus de atributo) e ambição.
  - Recursos e atributos do aluno.
  - 1 ação por rodada, usada a qualquer momento pelo botão de intervir ou disparada por reação.
  - Repertório de 10 skills conhecidas e 4 ativas.
  - As 4 skills iniciais: Cura Rápida, Ataque Rápido, Defesa Rápida e Atrapalhar.
  - Sinergia de espécie × classe.
  - Jogável no controle.
- **Não inclui:** o aprendizado de skills nas aulas (fica para o E4).
- **Depende de:** E1.
- **Entrega jogável:** combate com a dupla, com o aluno reagindo fora do turno.
- **Histórias:**
  1. Modelo de dados do aluno.
  2. Seleção de classe.
  3. Criação do aluno: raça com bônus de atributo e ambição.
  4. Ação ativa.
  5. Sistema de gatilhos e reações.
  6. As 4 skills.
  7. Bônus de sinergia.
  8. UI de reação no teclado, no mouse e no controle.

## E3 — Ovos e chocagem
- **Meta:** o pilar 2, toda criatura nasce com você.
- **Inclui:**
  - Escolha entre 4 ovos (Dragão do Fim, Lobo Negro do Mar, Serpente Basilisco de Duas Cabeças, Tartaruga de Cristal), com nome dado pelo jogador.
  - Chocagem de 1 a 10 dias.
  - Requisito de clima ou incubadora: 11 tipos de incubadora, com aluguel ou acesso por amizade.
  - Adornos.
  - Time de 3 criaturas e estábulo.
  - O ovo inicial substitui a Fagulha como criatura de partida.
- **Não inclui:** drop de ovo e ninhos (ficam para o E5).
- **Depende de:** E1 e E2.
- **Entrega jogável:** novo jogo → escolher o ovo → chocar → lutar com a criatura.
- **Histórias:**
  1. Dados de ovo e espécie.
  2. Tela de escolha.
  3. Incubadoras e clima.
  4. Adornos.
  5. Estábulo.
  6. Criar as espécies novas: Lobo Negro do Mar, Basilisco e Tartaruga de Cristal.

## E4 — Escola e calendário
- **Meta:** o pilar 1, a escola faz o aluno.
- **Inclui:**
  - Ilha-escola como hub.
  - Períodos do dia: manhã, tarde e noite.
  - 1 exploração por dia; a volta em dia sem aula consome o período seguinte.
  - 4 aulas por semana com horário sorteado.
  - Aulas de XP e aulas de skill (atividades curtas).
  - 20 disciplinas.
  - Nível do aluno de 1 a 15.
  - Advertências: falta = 1, cota não cumprida = 2. Com 10 advertências, confisco e 10 dias de aula obrigatória.
  - Eventos aleatórios.
  - Loja da escola e mesada.
  - Carta dos pais no fim do mês: dinheiro e 1 item pedido grátis, entregue na carta seguinte.
  - Beats de história em dias fixos do calendário (ver documento de narrativa).
  - Cura e save só na escola.
- **Não inclui:** o resgate de monstros com pontos de Provação (fica para o E7).
- **Depende de:** E2 e E3.
- **Entrega jogável:** uma semana letiva completa.
- **Histórias:**
  1. Relógio e calendário.
  2. Gerador de horário.
  3. Atividades de aula.
  4. XP e níveis do aluno.
  5. Advertências e confisco.
  6. Loja.
  7. Restringir save e cura à escola, e tirar o save da bolsa.
  8. Suporte a controle no overworld, nos menus e nas atividades de aula.
  9. Carta dos pais.
  10. Agendador de beats de história por dia e período.

## E5 — Primeira região
- **Meta:** o pilar 5 e a exploração.
- **Inclui:**
  - O ecossistema do litoral: Vila Allegria e arredores de praia. A planície de Pazienza fica fora da v1.0.
  - Encontros aleatórios no mato (substituem os monstros visíveis).
  - 16 espécies do litoral divididas por período (definidas no bestiário).
  - Ninhos.
  - Drop de ovo de fêmeas (10–25%), com o sexo visível no sprite.
  - "Ser auxiliado" por rivalidade ou por skill de Carisma.
  - Comércio local.
  - Mapa da cidade.
- **Não inclui:** as Regiões 2 e 3 nem o 2º ecossistema da Região 1.
- **Depende de:** E3 e E4.
- **Entrega jogável:** explorar a região em diferentes períodos e voltar com ovos.
- **Histórias:**
  1. Mapa da região.
  2. Tabela de encontros por período.
  3. 16 espécies.
  4. Ninhos.
  5. Drop de ovo.
  6. Ser auxiliado.
  7. Comércio local.
  8. Equipamento do aluno e da criatura.

## E6 — NPCs e missões
- **Meta:** a vida social, dentro do pilar 1.
- **Inclui:**
  - Diálogo com escolhas que agradam ou não.
  - Amizade de 1 a 7 e missões de grau.
  - Pontos por resposta (−1/0/+1) ajustados pela aversão ou afinidade do NPC à raça e à ambição do aluno.
  - Variantes de fala por ambição e por raça.
  - 7 tipos de missão: derrotar, entregar, ninho, escolta, questionário, local, falar com pessoas.
  - Recompensa em moedas ou itens.
  - Toque de recolher.
  - NPC de incubação.
- **Depende de:** E4 e E5.
- **Entrega jogável:** subir a amizade com um NPC e liberar um serviço dele.
- **Histórias:**
  1. Sistema de diálogo.
  2. Amizade.
  3. Missões de grau.
  4. Os 7 tipos de missão.
  5. NPCs base.

## E7 — Provação e xamã
- **Meta:** o pico de desafio do mês.
- **Inclui:**
  - Xamã da cidade com uma criatura alfa reforçada e ataques exclusivos.
  - Itens desabilitados na Provação.
  - Primeira tentativa obrigatória; nova tentativa de maestria 1 vez por semana.
  - Maestria rende 1d20 pontos de Provação.
  - Gasto dos pontos: 10 resgatam um monstro, 15 desbloqueiam uma skill.
  - Pergaminho de Conhecimento.
- **Depende de:** E5 e E6.
- **Entrega jogável:** vencer o xamã e ensinar um ataque alfa à própria criatura.
- **Histórias:**
  1. Arena de Provação.
  2. Criatura alfa.
  3. Pontos de Provação.
  4. Pergaminho.

## E8 — PvP online rankeado
- **Meta:** competição 1v1 com o save do jogador.
- **Inclui:**
  - Matchmaking online.
  - Uso do save próprio (aluno e 3 criaturas).
  - Ligas: Ferro, Prata, Ouro, Esmeralda, Diamante, Infinito.
  - Vitória dá 1d10 + sequência de vitórias; derrota tira 1d20 e zera a sequência.
  - Promoção com 100 pontos e 3 vitórias seguidas.
- **Não inclui:** troca de criaturas e coop. O coop LAN atual é substituído.
- **Depende de:** E2 e E3.
- **Entrega jogável:** duas pessoas em PCs diferentes jogam uma partida rankeada.
- **Histórias:**
  1. Modelo online (decidido na arquitetura).
  2. Matchmaking.
  3. Sincronizar o combate completo, incluindo efeitos, reações e guardas (hoje o cliente calcula o movimento sem as guardas do host).
  4. Levar para o modo em rede a arena procedural com terreno, a bolsa e a troca obrigatória, que hoje só existem no solo.
  5. Ligas e pontuação.

## E9 — Arte e áudio
- **Meta:** a identidade visual e sonora.
- **Inclui:**
  - Sprites 16×16 (macho e fêmea).
  - Tiles isométricos 32×16.
  - UI.
  - 6 faixas no mínimo: manhã, tarde, noite, combate, Provação e PvP. Podem ser provisórias se a trilha autoral não estiver pronta (A7).
- **Depende de:** pode começar em paralelo a partir do E3.
- **Entrega jogável:** o jogo inteiro sem nenhuma arte procedural de placeholder.

## E10 — Fim do 1º mês e polimento
- **Meta:** fechar a v1.0.
- **Inclui:**
  - Cena final específica da história: o confronto com os rivais (beat 12), que se repete no dia seguinte se o jogador perder.
- **Não inclui:** os 3 finais do jogo completo.
  - 60 FPS e carregamento de no máximo 20 s.
  - Playtest do mês completo.
- **Depende de:** todos os épicos anteriores.
- **Entrega jogável:** v1.0 jogável de ponta a ponta.
