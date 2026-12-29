# Guia de áudio

Como trocar as músicas e os sons do School Tamers. Você não precisa mexer em
código: o jogo procura os arquivos pelo **nome**. Se um arquivo faltar, o jogo
fica em silêncio naquele ponto e não dá erro.

As músicas e os sons de hoje são **provisórios**, feitos por script.

## Onde ficam

| O quê | Pasta | Nome do arquivo |
|---|---|---|
| Músicas | `assets/audio/music/` | `mus_<contexto>.ogg` |
| Efeitos e vozes | `assets/audio/sfx/` | `sfx_<evento>.wav` |
| Sons de menu | `assets/audio/ui/` | `sfx_menu.wav`, `sfx_amostra.wav` |

A tabela com todos os nomes está em `common/sound_catalog.gd`. Um arquivo com
nome que não está nela reprova os testes.

## Músicas

| Arquivo | Quando toca |
|---|---|
| `mus_manha.ogg` | manhã (e o menu principal) |
| `mus_tarde.ogg` | tarde |
| `mus_noite.ogg` | noite |
| `mus_combate.ogg` | qualquer luta comum |
| `mus_provacao.ogg` | luta da Provação |
| `mus_pvp.ogg` | partida contra outro jogador |

A troca é suave (1,5 segundo). Depois da luta, a música do período continua de
onde parou.

## Sons

| Arquivo | Quando toca |
|---|---|
| `sfx_menu` | mudar de botão e apertar um botão |
| `sfx_amostra` | exemplo ao mudar um volume |
| `sfx_dado` | o dado começa a girar |
| `sfx_acerto`, `sfx_erro` | o dado para: acertou ou errou |
| `sfx_critico`, `sfx_falha_critica` | o dado para em 20 ou em 1 |
| `sfx_cura` | uma criatura recupera Vida |
| `sfx_vida_baixa` | a Vida passa para menos de 25% (uma vez) |
| `sfx_criatura_caida` | uma criatura cai |
| `sfx_nascimento` | o ovo choca |
| `sfx_evolucao`, `sfx_nivel` | banner de fim de luta: evoluiu, ou só subiu de nível |
| `sfx_vitoria`, `sfx_derrota` | a luta se decide |
| `sfx_compra` | compra na loja ou na tenda da Provação |
| `sfx_periodo` | o período do dia muda |
| `sfx_voz_1` a `sfx_voz_5` | uma por fala no diálogo; cada personagem tem sempre a mesma |

## Formato

- **Música:** OGG Vorbis, estéreo, de 40 a 90 segundos. Os de hoje são 32.000 Hz.
- **Efeito:** WAV de 16 bits, mono, curto (quase todos com menos de 2 segundos).
- A pasta de áudio inteira não passa de 12 MB (há um teste para isso).

## Volume

- Músicas: todas em **-20 LUFS**, com o pico abaixo de -1,5 dB. Para medir:
  `ffmpeg -i arquivo.ogg -af ebur128=peak=true -f null -`
- Efeitos: todos com pico em **-6 dB**. O quanto cada um soa no jogo é ajustado
  em `common/sound_catalog.gd` (`volume_db`).

## Laço

A música repete sem parar, então o fim precisa emendar no começo: sem silêncio
nas pontas e sem corte seco. Se houver reverberação, a cauda do fim deve ser
somada ao começo. O jogo já liga a repetição sozinho.

## Como trocar uma música

1. Exporte a sua música como `.ogg`.
2. Dê o nome da tabela (por exemplo `mus_noite.ogg`).
3. Copie por cima do arquivo em `assets/audio/music/`.
4. Abra o projeto no Godot uma vez, para ele importar.

Para um efeito é igual, com `.wav`.

## Gerar de novo os provisórios

Precisa do Python e do ffmpeg instalados. Na raiz do projeto:

```
python tools/audio/build_audio.py
```

Isso **apaga por cima** as músicas e os sons da pasta `assets/audio/`. Se você já
trocou algum arquivo pelo seu, não rode (ou rode só `music` ou só `sfx` no fim do
comando). As melodias estão em `tools/audio/songs.py` e os efeitos em
`tools/audio/sounds.py`.
