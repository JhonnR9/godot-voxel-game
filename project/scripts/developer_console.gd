extends CanvasLayer

var player: CharacterBody3D
var panel: PanelContainer
var output: RichTextLabel
var command_line: LineEdit
var was_mouse_unlocked := false

func _ready() -> void:
	layer = 20
	_build_ui()

func _build_ui() -> void:
	var background := ColorRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.color = Color(0.0, 0.0, 0.0, 0.55)
	background.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(background)
	panel = PanelContainer.new()
	panel.anchor_left = 0.12
	panel.anchor_right = 0.88
	panel.anchor_top = 0.08
	panel.anchor_bottom = 0.62
	add_child(panel)
	var layout := VBoxContainer.new()
	panel.add_child(layout)
	var title := Label.new()
	title.text = "Console de comandos  |  F3 fecha  |  help lista comandos"
	layout.add_child(title)
	output = RichTextLabel.new()
	output.size_flags_vertical = Control.SIZE_EXPAND_FILL
	output.scroll_following = true
	output.bbcode_enabled = true
	layout.add_child(output)
	command_line = LineEdit.new()
	command_line.placeholder_text = "Digite um comando..."
	command_line.text_submitted.connect(_submit)
	layout.add_child(command_line)
	visible = false

func toggle() -> void:
	visible = not visible
	if visible:
		was_mouse_unlocked = InventoryManager.is_mouse_unlocked()
		InventoryManager.set_mouse_unlocked(true)
		command_line.grab_focus()
		command_line.caret_column = command_line.text.length()
	else:
		InventoryManager.set_mouse_unlocked(was_mouse_unlocked)
		if not was_mouse_unlocked:
			command_line.release_focus()

func _submit(raw_command: String) -> void:
	var parts := raw_command.strip_edges().split(" ", false)
	command_line.clear()
	if parts.is_empty():
		return
	var command := str(parts[0]).to_lower()
	match command:
		"help":
			_print_line("Comandos: help, time <0-24>, timescale <0-20>, daylength <60-7200>, give <bloco> [quantidade], tp <x> <y> <z>, fly, noclip")
		"time":
			if parts.size() != 2 or not str(parts[1]).is_valid_float():
				_print_line("Uso: time <hora entre 0 e 24>")
				return
			var light := _get_day_light()
			if light == null:
				_print_line("Luz do ciclo dia/noite não encontrada.")
			else:
				light.set_hour(float(parts[1]))
				_print_line("Hora ajustada para %.2f." % light.hora)
		"timescale":
			if parts.size() != 2 or not str(parts[1]).is_valid_float():
				_print_line("Uso: timescale <0-20>; 0 pausa o ciclo.")
				return
			var light := _get_day_light()
			if light:
				light.set_time_scale(float(parts[1]))
				_print_line("Velocidade do ciclo: %.2fx." % light.time_scale)
		"daylength":
			if parts.size() != 2 or not str(parts[1]).is_valid_float():
				_print_line("Uso: daylength <60-7200 segundos>")
				return
			var light := _get_day_light()
			if light:
				light.duracao_dia = clampf(float(parts[1]), 60.0, 7200.0)
				light.set_hour(light.hora)
				_print_line("Ciclo completo agora dura %.0f segundos." % light.duracao_dia)
		"give":
			_give_item(parts)
		"tp":
			if parts.size() != 4 or not str(parts[1]).is_valid_float() or not str(parts[2]).is_valid_float() or not str(parts[3]).is_valid_float():
				_print_line("Uso: tp <x> <y> <z>")
				return
			player.global_position = Vector3(float(parts[1]), float(parts[2]), float(parts[3]))
			player.velocity = Vector3.ZERO
			_print_line("Teleportado para %s." % str(player.global_position))
		"fly":
			player.current_mode = 1 if player.current_mode == 0 else 0
			_print_line("Voo " + ("ativado." if player.current_mode == 1 else "desativado."))
		"noclip":
			player.current_mode = 2 if player.current_mode != 2 else 0
			_print_line("Noclip " + ("ativado." if player.current_mode == 2 else "desativado."))
		_:
			_print_line("Comando desconhecido: %s. Use help." % command)

func _give_item(parts: PackedStringArray) -> void:
	if parts.size() < 2 or parts.size() > 3:
		_print_line("Uso: give <nome/id do bloco> [quantidade]")
		return
	var amount := 1
	if parts.size() == 3:
		if not str(parts[2]).is_valid_int():
			_print_line("Quantidade precisa ser um inteiro entre 1 e 999.")
			return
		amount = clampi(int(parts[2]), 1, 999)
	var item_id := -1
	if str(parts[1]).is_valid_int():
		item_id = int(parts[1])
	else:
		var query := str(parts[1]).to_lower().replace("_", " ")
		for id in InventorySession.definitions:
			var definition: Dictionary = InventorySession.definitions[id]
			if str(definition.name).to_lower() == query:
				item_id = int(id)
				break
	if not InventorySession.definitions.has(item_id):
		_print_line("Bloco não encontrado. Use o nome exibido ou o ID.")
		return
	var ids: Dictionary = InventorySession.get_player_ids()
	if InventoryService.add_items(ids.hotbar, item_id, amount) or InventoryService.add_items(ids.storage, item_id, amount):
		_print_line("Adicionado %d x %s." % [amount, InventorySession.definitions[item_id].name])
	else:
		_print_line("Inventário sem espaço suficiente para todos os itens.")

func _get_day_light() -> Node:
	return player.get_tree().current_scene.get_node_or_null("DirectionalLight3D")

func _print_line(message: String) -> void:
	output.append_text(message + "\n")
