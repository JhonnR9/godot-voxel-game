extends Node

const SETTINGS_PATH := "user://graphics_settings.cfg"
const AA_OFF := 0
const AA_FXAA := 1
const AA_MSAA_2X := 2
const AA_MSAA_4X := 3

const UPSCALE_NATIVE := 10
const UPSCALE_FSR2_NATIVE := 11
const UPSCALE_FSR2_QUALITY := 12
const UPSCALE_FSR2_BALANCED := 13
const UPSCALE_FSR2_PERFORMANCE := 14

var aa_mode := AA_OFF
var upscale_mode := UPSCALE_NATIVE
var ssao_enabled := false

var graphics_mode: int = AA_OFF:
	set = set_graphics_mode

func set_graphics_mode(value: int) -> void:
	if value >= AA_OFF and value <= AA_MSAA_4X:
		if value != AA_OFF and not supports_fxaa():
			return
		graphics_mode = value
		aa_mode = value
		upscale_mode = UPSCALE_NATIVE
	elif value >= UPSCALE_NATIVE and value <= UPSCALE_FSR2_PERFORMANCE:
		if value != UPSCALE_NATIVE and not supports_fsr2():
			return
		graphics_mode = value
		aa_mode = AA_OFF
		upscale_mode = value
	else:
		return

	_apply_viewport()
	_save_settings()
	
func _ready() -> void:
	_load_settings()
	_apply_viewport()
	get_tree().scene_changed.connect(_on_scene_changed)


func supports_fsr2() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"


func supports_fxaa() -> bool:
	return RenderingServer.get_current_rendering_method() != "gl_compatibility"


func supports_msaa() -> bool:
	return RenderingServer.get_current_rendering_method() != "gl_compatibility"


func get_aa_options() -> Array[Dictionary]:
	var options: Array[Dictionary] = [
		{"name": "Desativado", "value": AA_OFF}
	]

	if supports_fxaa():
		options.append({"name": "FXAA", "value": AA_FXAA})
		options.append({"name": "MSAA 2x", "value": AA_MSAA_2X})
		options.append({"name": "MSAA 4x", "value": AA_MSAA_4X})

	return options


func set_aa_mode(value: int) -> void:
	if value < AA_OFF or value > AA_MSAA_4X:
		return

	if value != AA_OFF and not supports_fxaa():
		return

	aa_mode = value
	_apply_antialiasing()
	_save_settings()


func get_aa_mode_name() -> String:
	match aa_mode:
		AA_FXAA:
			return "FXAA"
		AA_MSAA_2X:
			return "MSAA 2x"
		AA_MSAA_4X:
			return "MSAA 4x"
		_:
			return "Desativado"


func _apply_antialiasing() -> void:
	var viewport := get_tree().root
	if viewport == null:
		return

	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if aa_mode == AA_FXAA else Viewport.SCREEN_SPACE_AA_DISABLED

	match aa_mode:
		AA_MSAA_2X:
			viewport.msaa_3d = Viewport.MSAA_2X
		AA_MSAA_4X:
			viewport.msaa_3d = Viewport.MSAA_4X
		_:
			viewport.msaa_3d = Viewport.MSAA_DISABLED

func set_upscale_mode(value: int) -> void:
	if value < UPSCALE_NATIVE or value > UPSCALE_FSR2_PERFORMANCE:
		return
	upscale_mode = value
	_apply_viewport()
	_save_settings()

func set_ssao_enabled(value: bool) -> void:
	ssao_enabled = value
	_apply_environment_to_current_scene()
	_save_settings()

func apply_environment(environment: Environment) -> void:
	if environment == null:
		return
	environment.ssao_enabled = ssao_enabled and supports_ssao()
	if environment.ssao_enabled:
		environment.ssao_intensity = 0.6
		environment.ssao_radius = 1.5

func supports_ssao() -> bool:
	return RenderingServer.get_current_rendering_method() != "mobile"

func _on_scene_changed() -> void:
	_apply_environment_to_current_scene()

func _apply_environment_to_current_scene() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var world_environment := scene.find_child("WorldEnvironment", true, false) as WorldEnvironment
	if world_environment != null:
		apply_environment(world_environment.environment)

func _apply_viewport() -> void:
	var viewport := get_tree().root
	if viewport == null:
		return
		
	_apply_antialiasing()
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale = 1.0
	
	if upscale_mode >= UPSCALE_FSR2_NATIVE and supports_fsr2():
		viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2

		match upscale_mode:
			UPSCALE_FSR2_NATIVE:
				viewport.scaling_3d_scale = 1.0
			UPSCALE_FSR2_QUALITY:
				viewport.scaling_3d_scale = 0.77
			UPSCALE_FSR2_BALANCED:
				viewport.scaling_3d_scale = 0.59
			UPSCALE_FSR2_PERFORMANCE:
				viewport.scaling_3d_scale = 0.50



func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return

	var saved_mode := int(config.get_value("graphics", "graphics_mode", AA_OFF))
	if saved_mode >= AA_OFF and saved_mode <= AA_MSAA_4X:
		graphics_mode = saved_mode
		aa_mode = saved_mode
		upscale_mode = UPSCALE_NATIVE
	elif saved_mode >= UPSCALE_NATIVE and saved_mode <= UPSCALE_FSR2_PERFORMANCE:
		graphics_mode = saved_mode
		aa_mode = AA_OFF
		upscale_mode = saved_mode
	else:
		graphics_mode = AA_OFF
		aa_mode = AA_OFF
		upscale_mode = UPSCALE_NATIVE

	ssao_enabled = bool(config.get_value("graphics", "ssao_enabled", false))

func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("graphics", "graphics_mode", graphics_mode)
	config.set_value("graphics", "ssao_enabled", ssao_enabled)
	var error := config.save(SETTINGS_PATH)
	if error != OK:
		push_warning("Could not save graphics settings: %s" % error_string(error))
