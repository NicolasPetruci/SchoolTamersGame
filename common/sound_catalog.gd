extends RefCounted
## A tabela dos sons do jogo (Story 9.7): todo nome de arquivo de áudio sai
## daqui, e a varredura dos testes compara a tabela com as pastas. Só dado; entra
## por preload.

const BASE_DIR := "res://assets/audio"
const BUS_MUSIC := &"Music"
const BUS_SFX := &"SFX"
const BUS_UI := &"UI"

## Contextos de música: mus_<contexto>.ogg. A prioridade maior vence (PvP e
## Provação sobre o combate, combate sobre o período); `resume`: a faixa volta
## de onde parou em vez de recomeçar.
const MUSIC := {
	&"manha": {"priority": 0, "resume": true},
	&"tarde": {"priority": 0, "resume": true},
	&"noite": {"priority": 0, "resume": true},
	&"combate": {"priority": 1, "resume": false},
	&"provacao": {"priority": 2, "resume": false},
	&"pvp": {"priority": 3, "resume": false},
}
## Na ordem de CalendarState.Period.
const PERIOD_MUSIC: Array[StringName] = [&"manha", &"tarde", &"noite"]

## Vozes do diálogo: um resmungo por fala (NFR10), sfx_voz_<n>.wav.
const VOICES: Array[StringName] = [&"voz_1", &"voz_2", &"voz_3", &"voz_4", &"voz_5"]

## Efeitos: sfx_<evento>.wav em <base>/<folder>/. `volume_db` acerta o volume no
## jogo (os arquivos têm todos o mesmo pico); `min_ms` é o intervalo mínimo
## entre dois toques do mesmo evento; `caption` marca o som importante e é a
## chave do texto das legendas (Story 9.9).
const EVENTS := {
	&"menu": {"folder": "ui", "bus": BUS_UI, "volume_db": -16.0, "min_ms": 70},
	&"amostra": {"folder": "ui", "bus": BUS_SFX, "volume_db": -4.0, "min_ms": 150},
	&"dado": {"folder": "sfx", "bus": BUS_SFX, "volume_db": -6.0, "min_ms": 120},
	&"acerto": {"folder": "sfx", "bus": BUS_SFX, "volume_db": -3.0, "min_ms": 100},
	&"erro": {"folder": "sfx", "bus": BUS_SFX, "volume_db": -8.0, "min_ms": 100},
	&"critico": {"folder": "sfx", "bus": BUS_SFX, "volume_db": -2.0, "min_ms": 200, "caption": "SOUND.CAPTION.CRITICAL"},
	&"falha_critica": {"folder": "sfx", "bus": BUS_SFX, "volume_db": -2.0, "min_ms": 200, "caption": "SOUND.CAPTION.FUMBLE"},
	&"cura": {"folder": "sfx", "bus": BUS_SFX, "volume_db": -5.0, "min_ms": 200, "caption": "SOUND.CAPTION.HEAL"},
	&"vida_baixa": {"folder": "sfx", "bus": BUS_SFX, "volume_db": -2.0, "min_ms": 400, "caption": "SOUND.CAPTION.LOW_HEALTH"},
	&"criatura_caida": {"folder": "sfx", "bus": BUS_SFX, "volume_db": -3.0, "min_ms": 250, "caption": "SOUND.CAPTION.FALLEN"},
	&"nascimento": {"folder": "sfx", "bus": BUS_SFX, "volume_db": -3.0, "min_ms": 400, "caption": "SOUND.CAPTION.HATCH"},
	&"evolucao": {"folder": "sfx", "bus": BUS_SFX, "volume_db": -3.0, "min_ms": 400, "caption": "SOUND.CAPTION.EVOLUTION"},
	&"nivel": {"folder": "sfx", "bus": BUS_SFX, "volume_db": -5.0, "min_ms": 400, "caption": "SOUND.CAPTION.LEVEL_UP"},
	&"vitoria": {"folder": "sfx", "bus": BUS_SFX, "volume_db": -3.0, "min_ms": 500, "caption": "SOUND.CAPTION.VICTORY"},
	&"derrota": {"folder": "sfx", "bus": BUS_SFX, "volume_db": -3.0, "min_ms": 500, "caption": "SOUND.CAPTION.DEFEAT"},
	&"compra": {"folder": "sfx", "bus": BUS_SFX, "volume_db": -6.0, "min_ms": 100},
	&"periodo": {"folder": "sfx", "bus": BUS_SFX, "volume_db": -8.0, "min_ms": 500, "caption": "SOUND.CAPTION.PERIOD"},
	&"voz_1": {"folder": "sfx", "bus": BUS_SFX, "volume_db": -8.0, "min_ms": 120},
	&"voz_2": {"folder": "sfx", "bus": BUS_SFX, "volume_db": -8.0, "min_ms": 120},
	&"voz_3": {"folder": "sfx", "bus": BUS_SFX, "volume_db": -8.0, "min_ms": 120},
	&"voz_4": {"folder": "sfx", "bus": BUS_SFX, "volume_db": -8.0, "min_ms": 120},
	&"voz_5": {"folder": "sfx", "bus": BUS_SFX, "volume_db": -8.0, "min_ms": 120},
}


static func music_path(context: StringName, base_dir: String = BASE_DIR) -> String:
	return "%s/music/mus_%s.ogg" % [base_dir, context]


static func sfx_path(event: StringName, base_dir: String = BASE_DIR) -> String:
	return "%s/%s/sfx_%s.wav" % [base_dir, EVENTS[event]["folder"], event]


## Sempre o mesmo timbre para o mesmo personagem, em qualquer execução.
static func voice_of(npc_id: StringName) -> StringName:
	return VOICES[posmod(String(npc_id).hash(), VOICES.size())]


## O arquivo, ou null sem erro quando ele falta (NFR: o jogo segue em silêncio).
static func load_stream(path: String) -> AudioStream:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as AudioStream
