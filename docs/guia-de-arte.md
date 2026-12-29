# Guia de arte

Como trocar ou acrescentar os desenhos do School Tamers. Você não precisa mexer
em código: o jogo procura os arquivos pelo **nome**.

## Onde ficam

| O quê | Pasta | Nome do arquivo |
|---|---|---|
| Criaturas | `assets/art/creatures/` | `<especie>_idle.png` e, se quiser, `<especie>_walk.png` |
| Criaturas evoluídas | `assets/art/creatures/` | `<especie>_1_idle.png`, `<especie>_2_idle.png` |
| Alunos (peças) | `assets/art/student_layers/` | veja "O aluno em camadas" |
| Aluno inteiro (opcional) | `assets/art/students/` | `<raca>_<classe>_idle.png` e `<raca>_<classe>_walk.png` |
| NPCs e moradores | `assets/art/npcs/` | `<id>_idle.png` e, se andar, `<id>_walk.png` |
| Chão | `assets/art/tiles/` | `<lugar>_<nome>.png` (exemplo: `litoral_areia.png`) |
| Itens (bolsa, loja, prêmios) | `assets/art/items/` | `<id_do_item>.png`; veja "Desenhos dos itens" |
| Objetos do cenário | `assets/art/props/` | `<lugar>_<nome>.png` (exemplo: `vila_casa_1.png`) |
| Interface | `assets/art/ui/` | `dado_d20.png`: o d20 do combate, quadros de 32 x 32 lado a lado (o primeiro é o dado parado) |

`idle` é parado; `walk` é andando. Sem o `walk`, o jogo usa o `idle` também para
andar. Quem não tem arquivo continua com o desenho simples de antes.

Os nomes são sempre minúsculos, sem acento e sem espaço. Use exatamente estes:

- **Espécies:** o nome do arquivo em `data/species/` sem o `.tres`. Exemplos:
  `dragao_do_fim_filhote`, `lobo_negro_do_mar`, `serpente_basilisco`,
  `tartaruga_de_cristal`, `lobo_sombrio`, `slime`, `fera_vermelha`,
  `tubarao_alfa`, `litoral_manha_1`.
- **Raças:** `humano`, `elfo`, `anao`, `fada`, `orc`, `goblinoide`,
  `amaldicoado`, `semi_criatura`.
- **Classes:** `espadachim`, `mago`, `curandeiro`, `defensor`.

- **Evolução:** o número é o estágio. `lobo_negro_do_mar` é o filhote,
  `lobo_negro_do_mar_1` o desenvolvido e `lobo_negro_do_mar_2` o alfa. O jogo
  troca o desenho sozinho quando a criatura evolui.
- **NPCs:** o nome do arquivo em `data/npcs/` (exemplo: `teo_malaquias`). Os
  moradores sem ficha são `fisher`, `resident` e `boy`. Quem é acompanhado numa
  escolta usa o id da missão (`moradora_passeio`, a Vó Nina). A barraca é um
  objeto (`vila_barraca`, em `props/`).

## O aluno em camadas

São 8 raças e 4 classes, com equipamento. Em vez de desenhar cada combinação, o
jogo empilha peças, nesta ordem:

| Arquivo | O que é |
|---|---|
| `corpo_<raca>` | o corpo, com a altura da raça e o que fica atrás (asas, rabo) |
| `roupa_<classe>` | a roupa |
| `equip_<id do item>` | armadura e acessório vestidos |
| `tracos_<raca>` | o que passa por cima da roupa: orelhas, chifres, barba, presas |
| `arma_<classe>` ou `equip_<arma>` | a arma; a arma equipada troca a da classe |
| `mao2_<classe>` ou `equip_<escudo>` | a outra mão (só o defensor tem de fábrica) |

Todos com `_idle` (2 quadros) e `_walk` (4 quadros), em 2 linhas (frente,
costas). Regras das camadas:

- **Sem contorno.** O jogo põe o contorno escuro em volta do conjunto.
- **Cor de aparência:** pinte de magenta `#ff00ff` (e a sombra de `#aa00aa`) o
  que deve ficar na cor escolhida na criação do aluno.
- **Raça baixa ou alta:** desenhe a roupa e o equipamento no corpo do humano. O
  jogo encurta (anão, goblinoide, fada) ou estica (orc) na hora. O corpo e os
  traços dessas raças já são gravados cortados.
- **Item novo para o aluno:** crie `equip_<id>_idle.png` e `equip_<id>_walk.png`.
- **Desenho inteiro:** se existir `students/<raca>_<classe>_idle.png`, ele vence
  as camadas (mas não mostra equipamento nem cor de aparência).

## A lanterna do aluno

No mapa, quem tem o item Lanterna (id `tocha`) a leva no cinto. Ela é uma camada
própria, desenhada **por cima** do aluno já montado, para nenhum escudo, asa ou
roupa a esconder:

| Arquivo (em `student_layers/`) | Quando aparece |
|---|---|
| `lanterna_apagada_idle` e `_walk` | de manhã |
| `lanterna_acesa_idle` e `_walk` | à tarde e à noite |

Mesmo formato das camadas (16 x 16 por quadro, frente em cima e costas embaixo,
2 quadros parada e 4 andando), com uma diferença: a lanterna **já leva o
contorno** no PNG. De frente ela fica à esquerda e de costas à direita (a mão
livre). O brilho da luz sai do meio do vidro (`LANTERN_GLASS` no
`scenes/player/player.gd`): se mudar o lugar do vidro, mude lá também. Ela não
aparece no retrato nem no combate. Saem de `tools/art/build_lantern.gd`.

## A luz do mapa

A cor de cada período (manhã, tarde, noite), a força da luz do aluno e o tom do
aluno ficam numa tabela só: `PROFILES`, em `scenes/common/map_light.gd`. Manhã é
branca, ou seja, os desenhos aparecem como foram pintados. Placas, balões e
marcas de missão não escurecem.

## Tamanhos e quadros

Cada desenho da animação (quadro) das criaturas, alunos e NPCs tem **16 x 16**
pixels.
Um arquivo é uma **folha** com os quadros lado a lado, em **2 linhas**:

| | Linha de cima | Linha de baixo |
|---|---|---|
| Criatura | macho (e a domada, sem sexo) | fêmea |
| Aluno | de frente | de costas |
| NPC | de frente | de costas (só quem anda) |

- A altura é **32**. NPC parado pode ter só a linha de cima (altura **16**).
- A largura é `16 x número de quadros`: 2 quadros = 32, 4 quadros = 64. O jogo
  conta os quadros pela largura.
- Desenhe tudo **olhando para a direita**. O jogo espelha para a esquerda.
- Os **pés** ficam na linha de baixo do quadro, no meio.
- Fundo **transparente**.

Para ficar parecido com o resto: contorno escuro, luz vindo de cima à esquerda,
poucas cores, e macho e fêmea diferentes pela **forma** (chifre, cauda, asa), não
só pela cor.

O chão usa tiles de **32 x 16** em forma de losango, com as variações lado a lado
(3 variações = 96 x 16). O losango precisa ter este encaixe: a primeira linha
tem 2 pixels no meio, a segunda 6, a terceira 10... até 30 na oitava, e depois
diminui do mesmo jeito. Fora do losango é transparente. Não desenhe contorno na
borda, senão aparece uma grade.

## Chão (tiles)

| Arquivo | O que é | Formato |
|---|---|---|
| `escola_pedra`, `escola_madeira`, `escola_gramado` | chão da escola | 3 variações (96 x 16) |
| `litoral_grama`, `litoral_areia`, `litoral_caminho`, `litoral_cais`, `litoral_ponte`, `litoral_mato`, `litoral_canion`, `vila_calcamento` | chão do litoral e da vila | 3 variações (96 x 16) |
| `litoral_mar` | mar | 3 variações por linha, 3 linhas = 3 quadros da animação (96 x 48) |
| `arena_terra`, `arena_provacao` | chão da arena comum e da Provação | 3 variações (96 x 16) |
| `arena_grade`, `arena_abismo` | grade do tabuleiro e buraco | 1 losango (32 x 16) |
| `*_borda*`, `escola_beira`, `litoral_espuma` | beiradas e transições | 16 colunas (512 x 16) |
| `litoral_mato_alto`, `escola_penhasco` | tufos e a rocha sob a ilha | peças de 32 x 32 (96 x 32) |
| `litoral_nevoa` | névoa do litoral | 2 losangos (64 x 16) |
| `escola_ceu` | céu em volta da escola | 3 variações (96 x 16) |

As folhas de beirada têm 16 colunas porque cada lado do losango vale um número:
cima-direita 1, baixo-direita 2, baixo-esquerda 4, cima-esquerda 8. A coluna é a
soma dos lados que precisam de beirada.

## Objetos do cenário (props)

Cada objeto é um PNG só, sem quadros, com o **pé na última linha e no meio**. O
nome começa pelo lugar: `escola_`, `litoral_`, `vila_`, `arena_` ou `comum_`.
Largura e altura são números pares. O jogo mostra cada pixel em dobro.

- Fachadas: `escola_salas`, `escola_loja`, `escola_cantina`,
  `escola_dormitorio`, `escola_observatorio`, `escola_biblioteca`,
  `escola_patio`, `escola_arenas`, `escola_direcao`, `escola_cais`,
  `escola_incubadora`, `escola_estabulo`, `escola_nuvem`.
- Litoral e vila: `litoral_arvore`, `litoral_pedra`, `litoral_barco`,
  `litoral_ninho_cheio`, `litoral_ninho_vazio`, `vila_casa_1`, `vila_casa_2`,
  `vila_casa_3`, `vila_barraca`, `vila_barreira`.
- Arena: `arena_pedra` (bloco que dá altura), `arena_arvore_caida`,
  `arena_tronco`. A árvore em pé é a `litoral_arvore`.
- Missões: `comum_embrulho`.
- Documentos de lore: `comum_documento` (a folha que brilha sobre o lugar; sai de
  `tools/art/build_document_glint.gd`).

No que muda a regra do combate, mude o desenho à vontade, mas mantenha a
**forma** diferente: bloco, árvore em pé, tronco deitado e buraco não podem se
distinguir só pela cor.

A paleta do cenário fica em `tools/art/art_canvas.gd`: poucas cores, luz de cima
à esquerda e contorno escuro.

## Desenhos dos itens

Cada item, adorno e ovo tem um PNG só, de **24 x 24**, em `assets/art/items/`.
O mesmo desenho aparece na bolsa, na loja, no equipamento, nos prêmios, na
incubadora e no combate.

- **Item ou adorno:** o nome do arquivo em `data/items/` ou `data/adornments/`
  sem o `.tres` (exemplo: `pocao_pequena.png`).
- **Ovo:** `ovo_<especie>.png` (exemplo: `ovo_lobo_negro_do_mar.png`). Espécie
  sem casca própria usa o `ovo.png`.
- **Outros:** `moedas.png`, `incubadora.png` e `reserva.png`.

Item novo sem PNG aparece com a `reserva.png` (a trouxa com "?"), sem erro, mas
os testes reprovam até ele ganhar o desenho. Eles também reprovam tamanho errado
e dois itens com o desenho igual.

Cada item tem de ser reconhecido **pela forma**, sem ler o nome. Não mude só a
cor: as três poções, por exemplo, têm frascos diferentes (redondo, em cone e
comprido). Deixe 1 pixel livre em volta para o contorno.

Os de hoje saem de `tools/art/build_items.gd` (desenhos em `item_drawings.gd`).
**Rodar o script grava por cima** do PNG editado à mão.

## Como trocar um desenho

1. Abra o PNG em um editor de pixel art (Aseprite, LibreSprite, Piskel...).
2. Mude o desenho **sem mudar o tamanho** (ou acrescente quadros para o lado, em
   passos de 16). Os itens são sempre 24 x 24.
3. Salve por cima, com o mesmo nome.
4. Abra o projeto no Godot (ele reimporta sozinho) e rode o jogo.

## Como acrescentar um desenho novo

1. Crie o PNG com o nome e o tamanho da tabela.
2. Ponha na pasta certa.
3. Abra o Godot: ele cria um arquivo `.import` ao lado. **Guarde os dois juntos**
   no Git.

Não mude as opções de importação: o padrão do Godot (sem perda, sem mipmap) é o
que o jogo espera, e o filtro "nearest" (pixel sem borrão) já é do projeto.

## Como ver no jogo

- **Cena de prova:** no Godot, abra `tools/art/preview_art.tscn` e aperte **F6**.
  Mostra o chão, a criatura (macho e fêmea, para os dois lados) e o aluno. A tecla
  **N** escurece, como de noite.
- **No jogo:** a criatura aparece no combate, na Bolsa, no Caderno, no estábulo e
  nas escolhas; o aluno aparece andando no mapa e no painel do combate.

Os desenhos de hoje são provisórios e saem de scripts em `tools/art/`:

| Script | O que grava | Onde mexer |
|---|---|---|
| `build_creatures.gd` | criaturas | `creature_starters.gd`, `creature_common.gd`, `creature_coast.gd` |
| `build_students.gd` | camadas do aluno | `student_races.gd`, `student_gear.gd` |
| `build_lantern.gd` | a lanterna do aluno | o próprio |
| `build_npcs.gd` | NPCs e moradores | `npc_drawings.gd` |
| `build_art.gd` | areia | o próprio |
| `build_ui_art.gd` | o d20 da HUD | o próprio |
| `build_items.gd` | itens, ovos, moedas | `item_drawings.gd` |

**Se você editar um PNG à mão, não rode o script dele de novo:** ele grava por
cima. Para uma criatura nova, faça cada espécie com uma forma própria: pintada
de preto, ela tem de se distinguir das outras (os testes conferem isso).

## Erros comuns

| O que acontece | Causa provável |
|---|---|
| Continua o desenho simples | nome errado (maiúscula, acento, `parado` em vez de `idle`) ou pasta errada |
| O aluno aparece simples | falta o `corpo_<raca>` ou a `roupa_<classe>` |
| Peça equipada não aparece | falta o `equip_<id>` ou o id está diferente do item |
| Aparece pedaço de outro quadro | largura que não é múltiplo de 16, ou altura diferente de 32 |
| Fêmea igual ao macho | a linha de baixo está igual à de cima |
| A criatura "anda de costas" | o desenho está olhando para a esquerda |
| Imagem borrada | foi salva ampliada; salve no tamanho real (16 px por quadro) |
| Fundo quadrado em volta | o fundo não está transparente |
| O objeto flutua ou afunda | o pé do desenho não está na última linha do PNG |
| Frestas ou grade no chão | o losango não segue o encaixe acima |
| Mudou a quantidade de variações do chão | rode `godot --headless --path . -s tools/art/build_tileset.gd` |

Os testes automáticos conferem nome, tamanho e importação de tudo que estiver em
`assets/art/`, e reprovam se uma espécie, estágio, raça, classe, peça de aluno ou
NPC dos dados não tiver desenho.

O chão, os objetos e a arena foram desenhados por `tools/art/build_scenery.gd`
(um arquivo por lugar: `scenery_school.gd`, `scenery_coast.gd` e
`scenery_arena.gd`). O mesmo aviso do `build_art.gd` vale: rodar o script grava
por cima do que foi editado à mão. A areia continua no `build_art.gd`.
