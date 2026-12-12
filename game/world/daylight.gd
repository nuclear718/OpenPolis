extends WorldEnvironment
## The coastal sky, direct light and reflected skylight share one lighting rig.

const SKY_PROGRAM := preload("res://game/world/afterglow.gdshader")
const CLOUDS := preload("res://assets/sky/evening_road_01_puresky_2k.hdr")
const SUN := Vector3(-0.55, 0.35, -0.82)
var sun := DirectionalLight3D.new()
var can_switch := false
var high_quality := false


func _ready() -> void:
	can_switch = RenderingServer.get_current_rendering_method() == "forward_plus"
	if can_switch and DisplayServer.get_name() != "headless":
		get_viewport().use_taa = true
	var sky_material := ShaderMaterial.new()
	sky_material.shader = SKY_PROGRAM
	sky_material.set_shader_parameter("clouds", CLOUDS)
	sky_material.set_shader_parameter("sun_direction", SUN.normalized())
	var sky := Sky.new()
	sky.sky_material = sky_material
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	sky.radiance_size = Sky.RADIANCE_SIZE_256

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.background_energy_multiplier = 1.0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.88
	env.ambient_light_color = Color("b2c7ec")
	env.ambient_light_energy = 0.94
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.8
	env.tonemap_white = 6.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.042
	env.adjustment_saturation = 1.045

	# The HDR sky and the car's local street rays fill gaps at screen edges.
	env.ssr_max_steps = 96
	env.ssr_fade_in = .14
	env.ssr_fade_out = 1.75
	env.ssr_depth_tolerance = .34
	env.ssao_enabled = can_switch
	env.ssao_radius = 1.5
	env.ssao_intensity = 2.5
	env.ssao_power = 1.55
	env.ssao_detail = .82
	env.ssao_light_affect = .27
	env.ssil_radius = 3.5
	env.ssil_intensity = .70
	env.ssil_normal_rejection = .95

	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_intensity = .17
	env.glow_strength = 1.0
	env.glow_hdr_threshold = 1.32
	env.glow_hdr_scale = 1.28
	env.glow_hdr_luminance_cap = 10.0
	env.fog_enabled = true
	env.fog_light_color = Color("afc6da")
	env.fog_density = .00132
	env.fog_sun_scatter = .095
	env.fog_aerial_perspective = .42
	env.fog_sky_affect = .04
	if can_switch:
		env.volumetric_fog_length = 106
		env.volumetric_fog_density = .00066
		env.volumetric_fog_anisotropy = .46
		env.volumetric_fog_albedo = Color("ffe4ca")
		env.volumetric_fog_ambient_inject = .21
		env.volumetric_fog_sky_affect = .06
	environment = env

	sun.name = "Afternoon"
	sun.basis = Basis.looking_at(-SUN.normalized(), Vector3.UP)
	sun.light_color = Color("ffcd9f")
	sun.light_energy = 3.62
	sun.light_volumetric_fog_energy = 1.0
	sun.shadow_enabled = true
	sun.directional_shadow_split_1 = .072
	sun.directional_shadow_split_2 = .2
	sun.directional_shadow_split_3 = .49
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = .032
	sun.shadow_normal_bias = .86
	sun.shadow_blur = 1.15
	add_child(sun)
	set_quality(not OS.get_cmdline_user_args().has("--graphics=performance"))


func set_quality(enabled: bool) -> void:
	high_quality = enabled and can_switch
	environment.ssr_enabled = high_quality
	environment.ssil_enabled = high_quality
	environment.volumetric_fog_enabled = high_quality
	sun.light_angular_distance = .64 if high_quality else 0.0
	sun.directional_shadow_max_distance = 165 if high_quality else 105
