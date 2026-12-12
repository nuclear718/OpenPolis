extends "res://game/actors/portrait.gd"
## The shopkeeper uses the courier's fitted head base with his own jaw,
## facial movement and greying swept-back hair.

const KAI := preload("res://game/actors/garage_skin.gdshader")


class Groom extends Hair:
	# Silver at the temples, with individual pale strands through the part.
	func _push(at: Vector3, n: Vector3, axis: Vector3, tint: Color, uv: Vector2, fabric := false) -> void:
		var temple := smoothstep(46.,75.,absf(at.x)) * (1.-smoothstep(115.,200.,at.y))
		var silver := .42 + .46 * sin(uv.x*5.83) + .12*cos(uv.x*17.)
		var weight := temple * (.31+.41*silver) + .19*smoothstep(.83,1.,silver)
		super(at,n,axis,tint.lerp(Color("b3b8b7"),weight),uv,fabric)

	func _headphones() -> void:
		# Kai keeps his tinted shop glasses pushed up onto the crown.
		var dark := Color("252831")
		var alloy := Color("dfb474")
		for s: float in [-1.,1.]:
			var lens := Vector3(.039*s,.189,-.102)
			var slope := Basis(Vector3.UP, -.307*s)*Basis(Vector3.RIGHT,.32)
			_tools.tab(lens,Vector3(.035,.024,.0055),dark,Cut.LEATHER,slope)
			_tools.tab(lens-slope.z*.003,Vector3(.031,.020,.004),Color("3a494c"),Cut.GLASS,slope)
			var hinge := lens+slope.x*.033*s
			_tools.piping([hinge, Vector3(.084*s,.181,-.054),Vector3(.092*s,.136,.008),
				Vector3(.087*s,.118,.019)], .0045,dark,Cut.LEATHER)
			_tools.oval(hinge-slope.z*.005,Vector3.ONE*.0023,alloy,Cut.BRASS)
			var rim := []
			for i in 12:
				var t := i/11.
				rim.append(lens+slope*Vector3((t-.5)*.065,.023+.002*sin(t*PI),-.005))
			_tools.piping(rim,.0017,alloy,Cut.BRASS)
		_tools.piping([Vector3(-.014,.197,-.112),Vector3(0,.201,-.111),
			Vector3(.014,.197,-.112)],.0033,dark,Cut.LEATHER)


func fit(parent: Node3D, neck: Color) -> void:
	var model: Node3D = SHAPES[0].instantiate()
	parent.add_child(model)
	var face: MeshInstance3D = model.get_child(0)
	_skin.shader = KAI
	_skin.set_shader_parameter("complexion", COMPLEXIONS[0])
	_skin.set_shader_parameter("neck_tone", neck)
	_skin.set_shader_parameter("eye", EYE[0])
	face.material_override = _skin
	_eye.shader = Cornea
	_eye.set_shader_parameter("iris",Color("633d25"))
	var globe := SphereMesh.new()
	globe.radius = .015
	globe.height = .03
	globe.radial_segments = 32
	globe.rings = 16
	for s: float in [-1.,1.]:
		var lens := MeshInstance3D.new()
		lens.mesh = globe
		lens.material_override = _eye
		lens.position = EYE[0] * Vector3(s,1.,1.) + Vector3.BACK*.00135
		lens.scale = Vector3(1.045,.95,1.)
		lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(lens)
	Groom.new().build(parent,Hair.HOST,Color("184753"))
	# Behind the moving lips the upper teeth sit just ahead of the mouth cavity.
	var cut := Cut.new()
	cut.oval(Vector3(0.,.043,-.087),Vector3(.026,.014,.0054),Color("291318"),Cut.SKIN)
	for i in 6:
		var x := (i-2.5)*.006
		var angle := Basis(Vector3.UP,-atan(20.*x))
		cut.tab(Vector3(x,.0478,-.093+10.*x*x),Vector3(.003,.004,.0015),
			Color("c2ac92"),Cut.SKIN,angle)
	cut.bind(parent,"Mouth")


func express(clock: float, look: Vector2, speaking: float, attention: float, damage: int) -> void:
	var t := fposmod(clock+2.8,4.37)
	var blink := smoothstep(0.,.076,t) - smoothstep(.084,.214,t)
	var emphasis := .5 + .5*sin(clock*4.3+sin(clock*1.32))
	var phrase := smoothstep(.12,.53,.5+.5*sin(clock*3.4))
	var syllable := .5 + .5*sin(clock*23.7 + sin(clock*8.) + .5*sin(clock*14.))
	var opening := speaking * phrase * (.08+.92*syllable)
	var smile := attention * (.41 + .21*emphasis) * (1. - .24*damage)
	_skin.set_shader_parameter("speech",opening)
	_skin.set_shader_parameter("smile",smile)
	_skin.set_shader_parameter("brow_lift",speaking*emphasis)
	_skin.set_shader_parameter("blink",blink)
	_eye.set_shader_parameter("blink",blink)
	_eye.set_shader_parameter("focus",look + Vector2(.00046*sin(clock*1.5),-.00037))
