extends Node
## Saved settings and graphics presets.
const FILE := "user://settings.cfg"
const QUALITY := ["Low", "Medium", "High", "Ultra"]
var quality := 1
var fullscreen := true
var sound := 0.8
var music := 0.5
var edge_scroll := true
var player_name := ""
var last_ip := ""
func _ready() -> void:
	var c := ConfigFile.new()
	var igpu := RenderingServer.get_video_adapter_type() in [RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU, RenderingDevice.DEVICE_TYPE_CPU]
	quality = 0 if igpu else 2
	if c.load(FILE) == OK:
		for k: String in ["quality", "fullscreen", "sound", "music", "edge_scroll", "player_name", "last_ip"]: set(k, c.get_value("s", k, get(k)))
	for a in OS.get_cmdline_user_args(): if a.begins_with("--quality="): quality = clampi(int(a.get_slice("=", 1)), 0, 3)
	if player_name == "": player_name = "Commander"
	Net.my_name = player_name; apply()
func save() -> void:
	var c := ConfigFile.new()
	for k: String in ["quality", "fullscreen", "sound", "music", "edge_scroll", "player_name", "last_ip"]: c.set_value("s", k, get(k))
	c.save(FILE); Net.my_name = player_name
func apply(v: Viewport = null) -> void:
	if v == null: v = get_viewport()
	if v == null: return
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if quality == 1 else Viewport.SCALING_3D_MODE_BILINEAR
	v.anisotropic_filtering_level = [Viewport.ANISOTROPY_2X, Viewport.ANISOTROPY_4X, Viewport.ANISOTROPY_8X, Viewport.ANISOTROPY_16X][quality]
	v.scaling_3d_scale = [0.6, 0.77, 1.0, 1.0][quality]; v.fsr_sharpness = 0.4
	v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][quality]
	RenderingServer.directional_shadow_atlas_set_size([1536, 2048, 4096, 4096][quality], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][quality])
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_LOW if quality < 2 else RenderingServer.ENV_SSAO_QUALITY_MEDIUM, true, 0.5, 2, 50, 300)
