extends RefCounted
## The overlay only reads the current snapshot and forwards explicit actions.
## The camera rail and the parts list use the same rectangles for draw and hit tests.

const Lens := preload("res://game/core/garage_camera.gd")
const WIDTH := Lens.PANEL_WIDTH
const HEIGHT := 636.
const INK := Color("0c1923f8")
const TILE := Color("1b2b36")
const WHITE := Color("f4f6f4")
const GRAY := Color("bfd1d7")
const LINE := Color("33444e")
const MINT := Color("72ecda")
const AMBER := Color("ffc272")

var _ui
var _part := 0
var _question := 0


func setup(hud: Control) -> void:
	_ui = hud


func reset() -> void:
	_part = 0
	_question = 0


func _line(key: String) -> String:
	return _ui.language.line(key)


func _origin() -> Vector2:
	return Vector2(_ui.size.x - WIDTH - Lens.MARGIN, (_ui.size.y - HEIGHT)*.5)


func _choice(i: int) -> Rect2:
	return Rect2(_origin() + Vector2(22, 160+83*i), Vector2(WIDTH-44, 75))


func _topic(i: int) -> Rect2:
	return Rect2(_origin() + Vector2(22,160+70*i), Vector2(WIDTH-44,60))


func _action(buy: bool) -> Rect2:
	return Rect2(_origin() + Vector2(22 if buy else 227, 471), Vector2(195, 53))


func _talk() -> Rect2:
	return Rect2(_origin() + Vector2(22, 555), Vector2(256, 56))


func _close() -> Rect2:
	return Rect2(_origin() + Vector2(288, 555), Vector2(134, 56))


func _tab(i: int) -> Rect2:
	var width := minf(122., floorf((_origin().x - 2.*Lens.MARGIN) / Lens.COUNT))
	var start := (_origin().x - 7.*width)*.5
	return Rect2(start + i*width, _ui.size.y-93, width-4, 58)


func _box(r: Rect2, color: Color, radius := 4) -> void:
	_ui._panel(r.position.x, r.position.y, r.size.x, r.size.y, color, radius)


func _hot(r: Rect2) -> bool:
	return r.has_point(_ui.get_local_mouse_position())


func _button(r: Rect2, text: String, bright := false, enabled := true) -> void:
	var ink := INK if bright else WHITE
	var fill := MINT if bright else TILE
	if not enabled:
		fill = Color("14222b")
		ink = GRAY.darkened(.16)
	elif _hot(r):
		fill = fill.lightened(.13)
	_ui._plate(r, fill, 7.)
	_ui._center(r.get_center() + Vector2(0,6), text, 17, ink)


func draw(shop: Dictionary) -> void:
	var o := _origin()
	var info: Dictionary = shop.garage
	var owner: bool = info.view == Lens.Shot.OWNER
	_ui._plate(Rect2(o,Vector2(WIDTH, HEIGHT)), INK, 16.)
	# Slanted racing stripes echo the paint scheme of the Sol.
	for i in 3:
		var stripe := o + Vector2(24 + i*11, 53)
		_ui.draw_colored_polygon(PackedVector2Array([stripe, stripe+Vector2(10,-27),
			stripe+Vector2(18,-27), stripe+Vector2(8,0)]), [WHITE,MINT,Color("24878c")][i])
	_ui._text(o+Vector2(75,54), "APEX", 42, WHITE, _ui.DISPLAY)
	_ui._text(o+Vector2(161,53), "TUNING", 25, MINT, _ui.DISPLAY)
	_ui._text(o+Vector2(25,83), shop.name, 16, GRAY)
	_ui._center(o+Vector2(WIDTH-80,53), "$ %04d" % _ui.state.money, 32, AMBER, _ui.DISPLAY)
	_ui._center(o+Vector2(WIDTH-80,83), _line("shop.stage%d" % shop.stage), 14, MINT if shop.stage==0 else AMBER)
	_ui.draw_line(o+Vector2(22,104), o+Vector2(WIDTH-22,104), LINE)
	if owner:
		_dialogue(o, info)
	else:
		_parts(o, shop)
	_ui.draw_line(o+Vector2(22,540), o+Vector2(WIDTH-22,540), LINE)
	_button(_talk(), "T     "+_line("garage.back" if owner else "garage.talk"), owner)
	_button(_close(), "Esc   "+_line("shop.close"))
	_views(info)


func _views(info: Dictionary) -> void:
	var o := _tab(0).position
	var help := _line("garage.controls")
	var width: float = _ui._font.get_string_size(help, 0, -1, 16).x+36.
	var center := Vector2(_origin().x*.5, o.y-26)
	_ui._plate(Rect2(center-Vector2(width*.5, 18), Vector2(width,36)))
	_ui._center(center+Vector2(0,6), help, 16, WHITE)
	for i in Lens.COUNT:
		var r := _tab(i)
		var active: bool = info.view == i
		var enabled: bool = info.parked or i >= Lens.Shot.BAY
		_ui._plate(r, MINT if active else (TILE if enabled and _hot(r) else INK), 7.)
		var ink := INK if active else (WHITE if enabled else Color("6b7c83"))
		var p := r.get_center()
		_ui._center(p+Vector2(0,-5), "0%d" % (i+1), 19, ink if active or not enabled else MINT, _ui.DISPLAY)
		_ui._center(p+Vector2(0,17), _line("garage.shot%d" % i), 16, ink)
	if not info.parked:
		_box(Rect2(o-Vector2(0,92), Vector2(3.*_tab(0).size.x+8,34)), INK)
		_ui._center(o+Vector2(1.5*_tab(0).size.x+4,-69), _line("garage.no_car"), 15, AMBER)


func _parts(o: Vector2, shop: Dictionary) -> void:
	_ui._text(o+Vector2(24,141), _line("shop.parts"), 22, WHITE)
	_ui._text(o+Vector2(284,139), "W / S   "+_line("garage.select"), 15, GRAY)
	for i in shop.items.size():
		var row := _choice(i)
		var selected: bool = _part == i
		var item: Dictionary = shop.items[i]
		_box(row, Color("204449") if selected else (LINE if _hot(row) else TILE))
		var p := row.position
		if selected:
			_box(Rect2(p+Vector2(0,12), Vector2(4,51)), MINT, 2)
		_item_icon(p+Vector2(39,37), item.id, MINT if selected else GRAY)
		_ui._text(p+Vector2(74,33), item.name, 20, WHITE)
		_ui._text(p+Vector2(74,59), _line("garage."+item.id), 15, MINT if selected else GRAY)
		if item.owned:
			_box(Rect2(p+Vector2(304,20),Vector2(81,35)), Color("34726d"))
			_ui._center(p+Vector2(345,43), _line("shop.fitted"), 16, WHITE)
		else:
			_ui._center(p+Vector2(347,47), "$ %d" % item.buy, 25, WHITE, _ui.DISPLAY)
	var choice: Dictionary = shop.items[_part]
	var message: String = _line("shop."+choice.id)
	var color := GRAY
	if shop.feedback_item == choice.id and not shop.feedback.is_empty():
		message = shop.feedback
		color = AMBER
	_ui.draw_multiline_string(_ui._font, o+Vector2(24,429), message, HORIZONTAL_ALIGNMENT_LEFT, WIDTH-48, 16, 2, color)
	_button(_action(true), "A    %s   $%d" % [_line("shop.install"),choice.buy],
		choice.stock > 0 and _ui.state.money >= choice.buy, choice.stock > 0)
	_button(_action(false), "D    %s   $%d" % [_line("shop.remove"),choice.sell], choice.owned > 0, choice.owned > 0)


func _item_icon(p: Vector2, item: String, ink: Color) -> void:
	match item:
		"turbo":
			_ui.draw_arc(p, 17, -.1, TAU-1.45, 40, ink, 3., true)
			_ui.draw_polyline(PackedVector2Array([p+Vector2(1,-17),p+Vector2(20,-17),
				p+Vector2(20,-8),p+Vector2(9,-8)]),ink,3.,true)
			for i in 7:
				var axis := Vector2.UP.rotated(TAU*i/7.)
				_ui.draw_line(p+axis*4,p+axis.rotated(.37)*11,ink,2.4,true)
		"grip":
			_ui.draw_circle(p, 17., ink, false, 4., true)
			_ui.draw_circle(p, 4., ink, false, 2., true)
			for i in 5:
				var axis := Vector2.UP.rotated(TAU*i/5.)
				_ui.draw_line(p+axis*4,p+axis*13,ink,2.5,true)
		"lagoon":
			_ui.draw_circle(p, 18., Color("118c88"), true, -1, true)
			for d: float in [0., 5.]:
				_ui.draw_line(p+Vector2(-8+d,15),p+Vector2(3+d,-15),WHITE,3.,true)
			_ui.draw_circle(p, 18., ink, false, 2., true)


func _dialogue(o: Vector2, info: Dictionary) -> void:
	_ui._text(o+Vector2(24,142), _line("garage.owner"), 22, WHITE)
	_ui._text(o+Vector2(289,139), "W / S    Enter", 16, GRAY)
	for i in 3:
		var r := _topic(i)
		var active := _question == i
		_box(r, Color("204449") if active else (LINE if _hot(r) else TILE))
		_ui._text(r.position+Vector2(18,38), "0%d" % (i+1), 21, MINT if active else GRAY, _ui.DISPLAY)
		_ui._text(r.position+Vector2(58,37), _line("garage.ask%d" % i), 17, WHITE)
	_ui._text(o+Vector2(24,404), _line("garage.name"), 18, MINT)
	_ui.draw_multiline_string(_ui._font, o+Vector2(24,439), info.reply, HORIZONTAL_ALIGNMENT_LEFT, WIDTH-48, 18, 4, WHITE)


func input(event: InputEvent, clicked: bool) -> void:
	var shop: Dictionary = _ui.state.shop
	var info: Dictionary = shop.garage
	var owner: bool = info.view == Lens.Shot.OWNER
	if event.is_action_pressed("hide_ui"):
		_ui.visible = not _ui.visible
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_RIGHT):
		_ui.garage_orbit.emit(event.relative, 0.)
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_ui.garage_orbit.emit(Vector2.ZERO, event.factor if event.button_index == MOUSE_BUTTON_WHEEL_UP else -event.factor)
	elif event.is_action_pressed("inspect"):
		_ui.garage_command.emit("next", 0)
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_7:
		_jump(event.physical_keycode - KEY_1, info)
	elif _ui.visible:
		if event.is_action_pressed("mechanic") or (clicked and _talk().has_point(event.position)):
			_ui.garage_command.emit("mechanic", 0)
		elif clicked:
			_click(event.position, shop, owner)
		elif event.is_action_pressed("forward") or event.is_action_pressed("back"):
			var step := -1 if event.is_action_pressed("forward") else 1
			if owner:
				_question = wrapi(_question+step, 0, 3)
			else:
				_part = wrapi(_part+step, 0, shop.items.size())
		elif owner:
			if event.is_action_pressed("ask_owner"):
				_ui.garage_command.emit("ask", _question)
		elif event.is_action_pressed("left") or event.is_action_pressed("right"):
			_ui.trade_requested.emit(shop.items[_part].id, event.is_action_pressed("left"))


func _jump(i: int, info: Dictionary) -> void:
	if info.parked or i >= Lens.Shot.BAY:
		_ui.garage_command.emit("view", i)


func _click(at: Vector2, shop: Dictionary, owner: bool) -> void:
	if _close().has_point(at):
		_ui.set_trading(false)
		return
	for i in Lens.COUNT:
		if _tab(i).has_point(at):
			_jump(i, shop.garage)
			return
	if owner:
		for i in 3:
			if _topic(i).has_point(at):
				_question = i
				_ui.garage_command.emit("ask", i)
				return
	else:
		for i in shop.items.size():
			if _choice(i).has_point(at):
				_part = i
		for buy in [true,false]:
			if _action(buy).has_point(at):
				_ui.trade_requested.emit(shop.items[_part].id, buy)
				return
