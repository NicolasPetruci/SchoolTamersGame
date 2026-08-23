extends Control

## Fase 0 (conexao) + Fase 1 (overworld sincronizado): hospedar/entrar em LAN
## por IP e, assim que os dois estao conectados, os dois vao direto pro
## overworld sincronizado (main.tscn) — cada um anda com o proprio avatar,
## ve o avatar do outro e o monstro selvagem se movendo (ver main.gd/
## player.gd/wild_monster.gd: _is_multiplayer_active()). Esbarrar no monstro
## la' dispara uma luta coop (host + cliente vs monstro), montada inteiramente
## dentro de main.gd — esta tela so' cuida da conexao em si.
##
## Antes desta etapa, "Multiplayer" levava direto a um duelo isolado 1v1 (a
## prova de conceito da Fase 0); isso foi substituido por essa transicao pro
## overworld de verdade, que e' o fluxo real do jogo.
func _ready() -> void:
	anchor_right = 1.0
	anchor_bottom = 1.0
	_build_ui()
	NetworkManager.player_connected.connect(_on_player_connected)
	NetworkManager.connection_succeeded.connect(_on_connection_succeeded)
	NetworkManager.connection_failed.connect(_on_connection_failed)

var _title_label: Label
var _status_label: Label
var _ip_list_label: Label
var _ip_input: LineEdit

func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color(0.08, 0.1, 0.14, 1.0)
	background.anchor_right = 1.0
	background.anchor_bottom = 1.0
	add_child(background)

	var panel := VBoxContainer.new()
	panel.position = Vector2(60, 60)
	panel.custom_minimum_size = Vector2(420, 0)
	add_child(panel)

	_title_label = Label.new()
	_title_label.text = "Multiplayer (LAN)"
	panel.add_child(_title_label)
	panel.add_child(Label.new())

	var host_btn := Button.new()
	host_btn.text = "Hospedar"
	host_btn.pressed.connect(_on_host_pressed)
	panel.add_child(host_btn)

	_ip_list_label = Label.new()
	_ip_list_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	panel.add_child(_ip_list_label)

	panel.add_child(Label.new())

	_ip_input = LineEdit.new()
	_ip_input.placeholder_text = "IP do host (ex: 192.168.0.10)"
	panel.add_child(_ip_input)

	var join_btn := Button.new()
	join_btn.text = "Entrar"
	join_btn.pressed.connect(_on_join_pressed)
	panel.add_child(join_btn)

	panel.add_child(Label.new())

	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	panel.add_child(_status_label)

	panel.add_child(Label.new())

	var back_btn := Button.new()
	back_btn.text = "Voltar"
	back_btn.pressed.connect(_on_back_pressed)
	panel.add_child(back_btn)

func _on_host_pressed() -> void:
	if not NetworkManager.host_game():
		_status_label.text = "Falha ao criar o servidor (porta em uso?)."
		return
	var ips := NetworkManager.get_lan_ip_candidates()
	_ip_list_label.text = "Seu IP: %s" % ", ".join(ips) if not ips.is_empty() else "Nao achei nenhum IP de LAN — confira sua rede."
	_status_label.text = "Aguardando o outro jogador entrar..."

func _on_join_pressed() -> void:
	var ip := _ip_input.text.strip_edges()
	if ip.is_empty():
		_status_label.text = "Digite o IP do host."
		return
	if not NetworkManager.join_game(ip):
		_status_label.text = "Falha ao tentar conectar."
		return
	_status_label.text = "Conectando..."

## So' dispara no lado do HOST (quem aceita a conexao) — assim que o outro
## jogador entra, os dois vao pro overworld sincronizado.
func _on_player_connected(_peer_id: int) -> void:
	if not NetworkManager.is_host:
		return
	_status_label.text = "Jogador conectado! Entrando no mundo..."
	get_tree().change_scene_to_file("res://scenes/main/main.tscn")

## So' dispara no lado do CLIENTE (confirmacao de que a conexao deu certo).
func _on_connection_succeeded() -> void:
	_status_label.text = "Conectado! Entrando no mundo..."
	get_tree().change_scene_to_file("res://scenes/main/main.tscn")

func _on_connection_failed() -> void:
	_status_label.text = "Nao foi possivel conectar. Confira o IP e tente de novo."

func _on_back_pressed() -> void:
	NetworkManager.disconnect_game()
	get_tree().change_scene_to_file("res://scenes/main_menu/main_menu.tscn")
