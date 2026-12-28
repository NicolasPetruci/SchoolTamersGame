# Guia de arte

Como trocar ou acrescentar os desenhos do School Tamers. Você não precisa mexer
em código: o jogo procura os arquivos pelo **nome**.

## Onde ficam

| O quê | Pasta | Nome do arquivo |
|---|---|---|
| Criaturas | `assets/art/creatures/` | `<especie>_idle.png` e, se quiser, `<especie>_walk.png` |
| Alunos | `assets/art/students/` | `<raca>_<classe>_idle.png` e `<raca>_<classe>_walk.png` |
| Chão | `assets/art/tiles/` | `<lugar>_<nome>.png` (exemplo: `litoral_areia.png`) |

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

Exemplo de aluno: `elfo_mago_walk.png`.

## Tamanhos e quadros

Cada desenho da animação (quadro) das criaturas e alunos tem **16 x 16** pixels.
Um arquivo é uma **folha** com os quadros lado a lado, em **2 linhas**:

| | Linha de cima | Linha de baixo |
|---|---|---|
| Criatura | macho (e a domada, sem sexo) | fêmea |
| Aluno | de frente | de costas |

- A altura é sempre **32**.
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

## Como trocar um desenho

1. Abra o PNG em um editor de pixel art (Aseprite, LibreSprite, Piskel...).
2. Mude o desenho **sem mudar o tamanho** (ou acrescente quadros para o lado, em
   passos de 16).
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

O dragão (`dragao_do_fim_filhote`), o aluno `humano_espadachim` e a areia são
desenhos de exemplo, feitos por `tools/art/build_art.gd`. **Se você editar um
deles à mão, não rode esse script de novo:** ele grava por cima.

## Erros comuns

| O que acontece | Causa provável |
|---|---|
| Continua o desenho simples | nome errado (maiúscula, acento, `parado` em vez de `idle`) ou pasta errada |
| O aluno aparece simples | a raça ou a classe do seu personagem ainda não tem arquivo |
| Aparece pedaço de outro quadro | largura que não é múltiplo de 16, ou altura diferente de 32 |
| Fêmea igual ao macho | a linha de baixo está igual à de cima |
| A criatura "anda de costas" | o desenho está olhando para a esquerda |
| Imagem borrada | foi salva ampliada; salve no tamanho real (16 px por quadro) |
| Fundo quadrado em volta | o fundo não está transparente |
| Frestas ou grade no chão | o losango não segue o encaixe acima |
| Mudou a quantidade de variações do chão | rode `godot --headless --path . -s tools/art/build_tileset.gd` |

Os testes automáticos conferem nome, tamanho e importação de tudo que estiver em
`assets/art/`.
