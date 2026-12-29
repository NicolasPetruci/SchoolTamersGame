extends Node
## Autoload Settings (arquitetura: Configuration): as preferências do jogador em
## user://settings.cfg. A Story 9.7 cria a seção de áudio; a 9.8 e a 9.9
## acrescentam as suas com get_value/set_value, e o que já está no arquivo é
## mantido. Arquivo ausente ou estragado cai no padrão, sem erro para o jogador.

## Um volume mudou; `key` é uma das chaves de AUDIO_KEYS e `value` vai de 0 a 100.
signal volume_changed(key: StringName, value: int)
## O arquivo foi (re)lido: quem guarda preferência aplica de novo.
signal loaded

const PATH := "user://settings.cfg"
const AUDIO_SECTION := "audio"
const AUDIO_KEYS: Array[StringName] = [&"master", &"music", &"sfx", &"ui"]
const BUSES := {&"master": &"Master", &"music": &"Music", &"sfx": &"SFX", &"ui": &"UI"}
## Moderados, com a música abaixo dos efeitos.
const VOLUME_DEFAULTS := {&"master": 80, &"music": 60, &"sfx": 80, &"ui": 60}

## Os testes trocam para não tocar no arquivo do usuário.
var path := PATH
var _config := ConfigFile.new()


func _ready() -> void:
	load_file()


## Lê o arquivo e aplica os volumes.
func load_file() -> void:
	_config = ConfigFile.new()
	if FileAccess.file_exists(path):
		var error := _config.load(path)
		if error != OK:
			Log.warn("audio", "settings.cfg ilegível (%s): valem os padrões" % error_string(error))
			## Um arquivo pela metade não deixa valor solto.
			_config = ConfigFile.new()
	for key in AUDIO_KEYS:
		_apply(key)
	loaded.emit()


func save() -> Error:
	var error := _config.save(path)
	if error != OK:
		Log.warn("audio", "settings.cfg não foi gravado (%s)" % error_string(error))
	return error


func get_value(section: String, key: String, default: Variant) -> Variant:
	return _config.get_value(section, key, default)


func set_value(section: String, key: String, value: Variant) -> void:
	_config.set_value(section, key, value)
	save()


## Tira a chave (volta ao padrão) e grava.
func erase_value(section: String, key: String) -> void:
	if _config.has_section_key(section, key):
		_config.erase_section_key(section, key)
		save()


## O volume do barramento, de 0 a 100. Valor que não é número vale o padrão.
func volume(key: StringName) -> int:
	var raw: Variant = _config.get_value(AUDIO_SECTION, String(key), VOLUME_DEFAULTS[key])
	if not (raw is int or raw is float) or not is_finite(float(raw)):
		return VOLUME_DEFAULTS[key]
	return clampi(roundi(float(raw)), 0, 100)


## Aplica na hora e grava.
func set_volume(key: StringName, value: int) -> void:
	value = clampi(value, 0, 100)
	if value == volume(key) and _config.has_section_key(AUDIO_SECTION, String(key)):
		return
	_config.set_value(AUDIO_SECTION, String(key), value)
	_apply(key)
	save()
	volume_changed.emit(key, value)


## Curva perceptiva: a amplitude é o quadrado da posição, então o meio do
## controle soa como "metade" (-12 dB) e não como quase cheio.
static func volume_to_db(value: int) -> float:
	var part := clampf(value / 100.0, 0.0, 1.0)
	return linear_to_db(maxf(part * part, 0.00001))


func _apply(key: StringName) -> void:
	var bus := AudioServer.get_bus_index(BUSES[key])
	if bus < 0:
		return
	var value := volume(key)
	AudioServer.set_bus_volume_db(bus, volume_to_db(value))
	AudioServer.set_bus_mute(bus, value == 0)
