extends WorldEnvironment

func _ready() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("177cd1")
	sky_material.sky_horizon_color = Color("b3e4eb")
	sky_material.sky_curve = .31
	sky_material.ground_horizon_color = Color("b3e4eb")
	sky_material.ground_bottom_color = Color("af9286")
	var sky := Sky.new()
	sky.sky_material = sky_material
	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("c6e3ff")
	environment.ambient_light_energy = .66
	environment.fog_enabled = true
	environment.fog_light_color = Color("b4ddea")
	environment.fog_density = .0012
	environment.fog_sky_affect = .22
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48,-40,0)
	sun.light_color = Color("fff1da")
	sun.light_energy = 1.23
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 148
	sun.shadow_bias = .045
	sun.shadow_normal_bias = 1.2
	add_child(sun)
