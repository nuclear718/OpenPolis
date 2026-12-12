extends Control
## The HUD only receives a snapshot. No game objects are mutated here.

signal change_language
signal change_graphics
signal submitted(id: String, text: String)
signal trade_requested(item_id: String, buying: bool)
signal music_requested
signal garage_command(action: String, index: int)
signal garage_orbit(delta: Vector2, steps: float)

const Language := preload("res://game/core/language.gd")
const DISPLAY := preload("res://assets/fonts/BarlowCondensed-BoldItalic.ttf")
const NAVY := Color("0b1821e8")
const GLASS := Color("0a1821da")
const SNOW := Color("f4f6f4")
const SEA := Color("72ecda")
const GOLD := Color("ffc272")
const RED := Color("ff8065")
const FAINT := Color("bfd1d7")
const EDGE := Color("b6d7e35c")
const SHOP := Color("ffcea1")
const INSET := 32.
const MAP_RADIUS := 98.
const MAP_CAP := 12.
const TRADE_WIDTH := 616.0
const ROW_HEIGHT := 60.0

var language: Language
var _font: Font
var state := {}
var axes: Array
var _road_width: float
var _lots: Array[Rect2] = []
var ramp: Vector2
var show_map := false
var help := false
var paused := false
var trading := false
var _selection := 0
var _garage := preload("res://game/ui/garage_panel.gd").new()
var chat := LineEdit.new()
var _talk_to := ""
var _line := ""
var _remaining := 0.0
var _tone := SEA

func setup(district: Dictionary, locale: Language) -> void:
	language = locale
	_garage.setup(self)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	axes = district.axes
	_road_width = district.road_width
	# A courtyard divides each block into four lots, in world metres.
	_lots.clear()
	for i in axes.size()-1:
		for j in axes.size()-1:
			var a := Vector2(axes[i],axes[j])
			var b := Vector2(axes[i+1],axes[j+1])
			var block := Rect2(a,b-a).grow(-_road_width*.5)
			var quarter := block.size*.5
			for at in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
				_lots.append(Rect2(block.position + quarter*at,quarter).grow(-4.))
	ramp = Vector2(district.ramp.x, district.ramp.z)
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(chat)
	chat.visible = false
	chat.max_length = 240
	chat.add_theme_font_size_override("font_size", 20)
	chat.add_theme_color_override("font_color", SNOW)
	chat.add_theme_color_override("font_placeholder_color", FAINT)
	var style := StyleBoxFlat.new()
	style.bg_color = NAVY
	style.set_corner_radius_all(4)
	style.content_margin_left = 20
	style.border_color = SEA
	style.border_width_bottom = 3
	chat.add_theme_stylebox_override("normal", style)
	chat.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	chat.text_submitted.connect(_send)

func set_language(face: Font) -> void:
	_font = face
	chat.add_theme_font_override("font", _font)
	_remaining = 0
	_line = ""
	queue_redraw()

func start_chat(person: Dictionary) -> void:
	visible = true
	_talk_to = person.id
	chat.placeholder_text = language.line("chat.placeholder") % language.localize(person.name)
	chat.text = ""
	chat.visible = true
	chat.grab_focus()

func _send(message: String) -> void:
	end_chat()
	submitted.emit(_talk_to, message.strip_edges())

func speaker() -> String:
	return _talk_to if chat.visible else ""

func end_chat() -> void:
	chat.release_focus()
	chat.visible = false

func set_trading(value: bool) -> void:
	trading = value
	visible = true
	if value:
		_selection = 0
		_garage.reset()
	queue_redraw()

func notify(line: String, tone := SEA, duration := 3.3) -> void:
	_line = line
	_remaining = duration
	_tone = tone

func present(snapshot: Dictionary, dt: float) -> void:
	state = snapshot
	_remaining -= dt
	if chat.visible:
		chat.position = Vector2(size.x / 2.0 - 345, size.y - 98)
		chat.size = Vector2(690, 62)
	queue_redraw()

func _panel(x: float, y: float, w: float, h: float, tint := NAVY, radius := 4) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.set_corner_radius_all(radius)
	draw_style_box(style, Rect2(x, y, w, h))

# Opposing chamfers and a fine rim keep the silhouette visible over sun and shade.
func _plate(r: Rect2, tint := GLASS, cut := 10.) -> void:
	var a := r.position
	var b := r.end
	var perimeter := PackedVector2Array([
		a + Vector2(cut,0), Vector2(b.x,a.y), b - Vector2(0,cut),
		b - Vector2(cut,0), Vector2(a.x,b.y), a + Vector2(0,cut)
	])
	draw_colored_polygon(perimeter, tint)
	perimeter.append(perimeter[0])
	draw_polyline(perimeter, EDGE, 1., true)

func _keycap(r: Rect2, label: String, active: bool) -> void:
	draw_rect(r, SEA if active else Color("c3dfeb1a"))
	draw_rect(r, SEA if active else Color("d2e3ebaa"), false, 1.)
	_center(r.get_center()+Vector2(0,6), label, 16, NAVY if active else SNOW)

func _text(at: Vector2, message: String, px := 18, ink := SNOW, face: Font = null, width := -1.0) -> void:
	if not face:
		face = _font
	draw_string(face, at, message, HORIZONTAL_ALIGNMENT_LEFT, width, px, ink)

func _center(at: Vector2, message: String, px := 18, ink := SNOW, face: Font = null) -> void:
	if not face:
		face = _font
	var extent := face.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	_text(at - Vector2(extent.x * .5, 0), message, px, ink, face)

func _diamond(at: Vector2, r: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		at+Vector2(0,-r), at+Vector2(r,0), at+Vector2(0,r), at-Vector2(r,0)
	]), color)

func _draw() -> void:
	if state.is_empty() or chat.visible:
		return
	if trading and not state.shop.is_empty():
		if state.shop.has("garage"):
			_garage.draw(state.shop)
		else:
			_trade_panel(state.shop)
		_language_button()
		return
	var w := size.x
	var h := size.y
	_header()
	if help or paused:
		_guide()
		return
	if show_map:
		draw_rect(Rect2(Vector2.ZERO,size), Color("061322aa"))
		_map(size / 2.0, 326, true)
		_legend(Vector2(w/2,h/2+365))
		return
	if state.job != "":
		var brief_size := _font.get_multiline_string_size(state.brief, HORIZONTAL_ALIGNMENT_LEFT, 372, 16)
		var o := Vector2(INSET, INSET+56)
		_plate(Rect2(o, Vector2(408, 54 + brief_size.y)), NAVY)
		_diamond(o+Vector2(25,24), 8, GOLD)
		_text(o+Vector2(44,31), state.job, 20, GOLD, _font, 262)
		_center(o+Vector2(354,31), "%d m" % state.distance, 22, SNOW, DISPLAY)
		draw_multiline_string(_font, o+Vector2(18,60), state.brief, HORIZONTAL_ALIGNMENT_LEFT, 372, 16, -1, SNOW)
	_markers()
	if not state.get("shop", {}).is_empty():
		_shop_notice(state.shop)
	_map(Vector2(INSET+MAP_RADIUS, h-INSET-26-MAP_RADIUS), MAP_RADIUS, false)
	if state.driving:
		_speed(Vector2(w-INSET, h-INSET))
	else:
		_plate(Rect2(w-INSET-174, h-INSET-44, 174, 44))
		_center(Vector2(w-INSET-87,h-INSET-16), language.line("hud.sprint"), 17)
	_hints(w/2, h-INSET-44)
	if _remaining > 0:
		var length := clampf(_font.get_string_size(_line, 0, -1, 19).x + 60, 248, 660)
		var area := _font.get_multiline_string_size(_line, HORIZONTAL_ALIGNMENT_CENTER, length - 48, 19)
		var top := h - 151 - area.y
		_plate(Rect2((w-length)/2, top, length, area.y + 24), NAVY)
		draw_multiline_string(_font, Vector2((w-length)/2+24, top+12+_font.get_ascent(19)),
			_line, HORIZONTAL_ALIGNMENT_CENTER, length - 48, 19, -1, _tone)

func _header() -> void:
	var title_width := _font.get_string_size(state.district, 0, -1, 16).x
	_plate(Rect2(INSET,INSET,205+title_width,46))
	var emblem := Vector2(INSET+30,INSET+23)
	for turn in [0., PI]:
		draw_arc(emblem, 12, turn-.55, turn+2.28, 30, SEA, 6., true)
	draw_colored_polygon(PackedVector2Array([
		emblem+Vector2(8,-9), emblem+Vector2(19,-16), emblem+Vector2(15,-4)
	]), GOLD)
	_text(emblem+Vector2(27,10), "OPENPOLIS", 27, SNOW, DISPLAY)
	draw_line(emblem+Vector2(147,-11), emblem+Vector2(140,11), EDGE, 1.5, true)
	_text(emblem+Vector2(158,6), state.district, 16, SEA)

	var bar := _language_rect()
	var p := bar.position
	var baseline := bar.get_center().y
	var extra := 123. if state.completed > 0 else 0.
	_plate(Rect2(p.x-extra, p.y, size.x-INSET-p.x+extra, bar.size.y))
	if state.completed > 0:
		_center(Vector2(p.x-extra*.5,baseline+6), language.line("hud.jobs") % [state.completed,state.total],16,SEA)
		draw_line(p+Vector2(0,12),p+Vector2(0,34), EDGE)
	_language_button(true)
	var x := bar.end.x
	for divider in [x,x+116.]:
		draw_line(Vector2(divider,baseline-11), Vector2(divider,baseline+11), EDGE)
	var mode: Color = SEA if state.online else FAINT
	var text_width := _font.get_string_size(state.ai, 0, -1, 15).x
	var dot := Vector2(x+50-text_width*.5,baseline)
	draw_circle(dot, 4., mode, state.online, 1.6, true)
	_text(dot+Vector2(14,6), state.ai, 15, mode)
	_center(Vector2(x+168,baseline+8), "$ %04d" % state.money, 24, GOLD, DISPLAY)
	var next_y := bar.end.y + 10
	if state.alert > 0:
		_plate(Rect2(x, next_y, 216, 40), Color("853229ee"))
		_center(Vector2(x+108, next_y+26), language.line("hud.alert") % ceili(state.alert), 17)
		next_y += 48
	if state.companion != "":
		_plate(Rect2(x, next_y, 216, 40))
		_center(Vector2(x+108, next_y+26), state.companion, 16, SEA)

func _language_rect() -> Rect2:
	var offset := 132. if trading else 348.
	return Rect2(size.x-INSET-offset, INSET, 132, 46)

func _language_button(in_bar := false) -> void:
	var r := _language_rect()
	if not in_bar:
		_plate(r)
	_keycap(Rect2(r.position+Vector2(16,11),Vector2(24,24)), "L", r.has_point(get_local_mouse_position()))
	_center(r.position+Vector2(83,29), Language.NAMES[language.code],16)

func _shop_color(id: String, open: bool) -> Color:
	if not open:
		return RED
	match id:
		"garage": return SEA
		"bar": return Color("ed9cff")
		_: return SHOP

func _shop_icon(at: Vector2, r: float, ink: Color, id := "") -> void:
	var base := at - Vector2.ONE * r
	_panel(base.x - 2, base.y - 2, 2*r + 4, 2*r + 4, NAVY, 4)
	if id == "garage":
		draw_circle(at, r, ink, false, .29*r, true)
		draw_circle(at, .29*r, ink, true, -1, true)
		for i in 3:
			draw_line(at, at + Vector2.DOWN.rotated(TAU*i/3.)*r, ink, .18*r, true)
		return
	if id == "bar":
		draw_colored_polygon(PackedVector2Array([at+Vector2(-1,-.85)*r, at+Vector2(1,-.85)*r, at+Vector2(0,.22)*r]), ink)
		draw_line(at, at+Vector2.DOWN*.85*r, ink, .23*r, true)
		draw_line(at+Vector2(-.58,.85)*r, at+Vector2(.58,.85)*r, ink, .23*r, true)
		return
	draw_rect(Rect2(base + Vector2(.2,.8)*r, Vector2(1.6,1.1)*r), ink)
	draw_rect(Rect2(base + Vector2(.55,1)*r, Vector2(.9,.9)*r), NAVY)
	for i in 3:
		draw_rect(Rect2(base + Vector2(i*.7,.1)*r, Vector2(.6,.6)*r), ink)

func _shop_title(at: Vector2, shop: Dictionary) -> void:
	var ink := SEA if shop.stage == 0 else (RED if shop.stage >= 4 else GOLD)
	_shop_icon(at + Vector2(15,21), 14, _shop_color(shop.id, shop.open), shop.id)
	_text(at + Vector2(44,17), shop.name, 21)
	var caption := language.line("shop.stage%d" % shop.stage)
	if shop.stage > 0:
		caption += "   %d / 5" % shop.stage
	_text(at + Vector2(44,41), caption, 15, ink)

func _shop_notice(shop: Dictionary) -> void:
	var hint := ""
	if shop.open:
		if state.driving and shop.id == "garage":
			hint = language.line("shop.stop" if shop.inside else "shop.bay")
		elif state.driving:
			hint = language.line("shop.park")
		elif not shop.inside:
			hint = language.line("shop.enter")
		elif shop.id == "bar":
			hint = language.line("shop.track%d" % shop.track)
	var height := 72 if hint.is_empty() else 101
	var top := size.y - INSET - 2*MAP_RADIUS - MAP_CAP - 36 - height
	_plate(Rect2(INSET, top, 291, height), NAVY)
	_shop_title(Vector2(INSET+18,top+15), shop)
	if not hint.is_empty():
		_text(Vector2(INSET+18,top+84), hint, 16, FAINT)

func _trade_origin() -> Vector2:
	# Leave the counter and the player's view of the room visible on the left.
	var height: float = 265 + state.shop.items.size() * ROW_HEIGHT
	return Vector2(size.x - TRADE_WIDTH - 34, (size.y - height) * .5)

func _trade_row(i: int) -> Rect2:
	return Rect2(_trade_origin() + Vector2(16,140+i*ROW_HEIGHT), Vector2(TRADE_WIDTH-32, ROW_HEIGHT-4))

func _price_rect(row: Rect2, buying: bool) -> Rect2:
	return Rect2(row.position + Vector2(358 if buying else 468, 6), Vector2(102,44))

func _close_rect() -> Rect2:
	return Rect2(_trade_row(state.shop.items.size()).position + Vector2(448,58), Vector2(132,44))

func _music_rect() -> Rect2:
	return Rect2(_close_rect().position - Vector2(184,0), Vector2(168,44))

func _trade_panel(shop: Dictionary) -> void:
	var o := _trade_origin()
	var end := _close_rect()
	var mouse := get_local_mouse_position()
	draw_rect(Rect2(Vector2.ZERO, size), Color("06132255"))
	_plate(Rect2(o.x,o.y,TRADE_WIDTH, end.end.y-o.y+23), Color("0c1923f8"), 16.)
	_shop_title(o+Vector2(30,25),shop)
	_panel(o.x+452,o.y+23,134,50, Color("183646"))
	_center(o+Vector2(519,58), "$ %04d" % state.money, 30, GOLD, DISPLAY)
	draw_line(o+Vector2(30,91), o+Vector2(586,91), Color("335362"))
	_text(o+Vector2(32,123), language.line("shop.goods"), 16, FAINT)
	_center(o+Vector2(255,123), language.line("shop.stock"), 16, FAINT)
	_center(o+Vector2(330,123), language.line("shop.bag"), 16, FAINT)
	for buying in [true,false]:
		var key := "A" if buying else "D"
		var x := _price_rect(_trade_row(0),buying).get_center().x
		_panel(x-40,o.y+104,25,25, SEA if buying else GOLD,5)
		_center(Vector2(x-28,o.y+123), key,16,NAVY)
		var label := "shop.buy" if buying else "shop.sell"
		_center(Vector2(x+15,o.y+123),language.line(label),16)
	for i in shop.items.size():
		var item: Dictionary = shop.items[i]
		var row := _trade_row(i)
		var y := row.get_center().y + 7
		var active: bool = i == _selection
		if active:
			_panel(row.position.x,row.position.y,row.size.x,row.size.y,Color("1a4250"))
			_panel(row.position.x,row.position.y+8,4,row.size.y-16, SEA,2)
		_text(Vector2(o.x+32,y),item.name,19, SEA if active else SNOW, _font, 184)
		_center(Vector2(o.x+255,y),"%d" % item.stock,19, SNOW if item.stock else FAINT)
		_center(Vector2(o.x+330,y),"%d" % item.owned,19, SEA if item.owned else FAINT)
		for buying in [true,false]:
			var button := _price_rect(row,buying)
			var price: int = item.buy if buying else item.sell
			var ready: bool = (item.stock > 0 and state.money >= price) if buying else item.owned > 0
			var ink := SEA if buying else GOLD
			var fill := Color(ink, .24) if ready else Color("233a45")
			if ready and (active or button.has_point(mouse)):
				fill = ink
				ink = NAVY
			_panel(button.position.x,button.position.y,button.size.x,button.size.y,fill)
			_center(button.get_center()+Vector2(0,8),"$ %d" % price,23,ink if ready else FAINT,DISPLAY)
	var selected: String = shop.items[_selection].id
	var note: String = shop.feedback if shop.feedback_item == selected else ""
	if note.is_empty() and selected == "vinyl":
		note = language.line("shop.vinyl")
	elif note.is_empty():
		var starter: bool = state.money == 0 and shop.items.any(func(item: Dictionary): return item.owned > 0)
		note = language.line("shop.start" if starter else "shop.tip")
	_text(Vector2(o.x+32,end.position.y-26), note, 17, FAINT if shop.feedback.is_empty() else SNOW)
	_text(Vector2(o.x+32,end.position.y+28), "W / S", 17, SEA)
	_text(Vector2(o.x+95,end.position.y+28), language.line("shop.select"),17)
	if shop.id == "bar":
		var music := _music_rect()
		var pink := _shop_color(shop.id, true)
		_text(o+Vector2(250,66), language.line("shop.track%d" % shop.track), 16, pink)
		_plate(music, Color(pink, .3 if music.has_point(mouse) else .15), 7.)
		_center(music.get_center()+Vector2(0,6), "J   " + language.line("shop.jukebox%d" % shop.track),16,pink)
	_plate(end, Color("305665") if end.has_point(mouse) else Color("193846"), 7.)
	_center(end.get_center()+Vector2(0,6), "Esc   " + language.line("shop.close"),16)

func _trade_input(event: InputEvent, clicked: bool) -> void:
	if state.shop.is_empty() or not state.shop.open or state.shop.items.is_empty():
		return
	var items: Array = state.shop.items
	if state.shop.id == "bar" and (event.is_action_pressed("jukebox") or (clicked and _music_rect().has_point(event.position))):
		music_requested.emit()
		return
	if clicked:
		if _close_rect().has_point(event.position):
			set_trading(false)
			return
		for i in items.size():
			var row := _trade_row(i)
			if row.has_point(event.position):
				_selection = i
				for buying in [true,false]:
					if _price_rect(row,buying).has_point(event.position):
						trade_requested.emit(items[i].id, buying)
				return
	elif event.is_action_pressed("forward") or event.is_action_pressed("back"):
		var step := -1 if event.is_action_pressed("forward") else 1
		_selection = wrapi(_selection+step, 0, items.size())
	elif event.is_action_pressed("left") or event.is_action_pressed("right"):
		trade_requested.emit(items[_selection].id, event.is_action_pressed("left"))

func _legend(c: Vector2) -> void:
	var keys := ["map.player", "map.locals", "map.goal", "map.ramp", "map.car", "shop.map"]
	_plate(Rect2(c.x-381, c.y-28, 762, 48), NAVY)
	var origin := c - Vector2(354,5)
	for i in keys.size():
		var point := origin + Vector2([0, 107, 224, 385, 534, 641][i], 0)
		match i:
			0:
				draw_colored_polygon(PackedVector2Array([point+Vector2(0,-9),point+Vector2(7,7),point+Vector2(0,4),point+Vector2(-7,7)]), SEA)
			1:
				draw_circle(point, 6, Color("e476ab"))
			2:
				_diamond(point, 9, GOLD)
			3:
				draw_polyline(PackedVector2Array([point+Vector2(-6,4),point+Vector2(0,-4),point+Vector2(6,4)]),RED,3,true)
			4:
				_diamond(point, 8, RED)
			5:
				_shop_icon(point, 9, SHOP)
		_text(point+Vector2(16,6),language.line(keys[i]),17)

func _markers() -> void:
	for pin in state.markers:
		var p: Vector2 = pin.screen
		if pin.job:
			p = p.clamp(Vector2(45,214), size - Vector2(45,260))
			_diamond(p, 17, NAVY)
			_diamond(p, 12, GOLD)
			_diamond(p, 5, NAVY)
		elif p.x > 47 and p.x < size.x-47 and p.y > 116:
			var width := _font.get_string_size(pin.label, 0, -1, 16).x+28
			_plate(Rect2(p.x-width*.5,p.y-29,width,28), NAVY, 6.)
			_center(p+Vector2(0,-9), pin.label, 16)
			_diamond(p+Vector2(0,5),7,NAVY)
			_diamond(p+Vector2(0,5),5,pin.color)

func _streets(c: Vector2, scale_map: float, full: bool) -> void:
	var road := _road_width*scale_map
	var edge := float(axes.back())*scale_map + road*.5
	draw_rect(Rect2(c-Vector2.ONE*edge, Vector2.ONE*edge*2.), Color("24414d"))
	for lot in _lots:
		var block := Rect2(c + lot.position*scale_map,lot.size*scale_map)
		draw_rect(block, Color("142932"))
		if full:
			draw_rect(block, Color("39515c"), false, 1.)
	for axis: float in axes:
		var v := axis*scale_map
		for dir in [Vector2.RIGHT,Vector2.DOWN]:
			var street: Vector2 = c + dir*v
			var half: Vector2 = Vector2(dir.y,dir.x)*edge
			draw_line(street-half,street+half, Color("516873"), road)
			if full:
				draw_dashed_line(street-half,street+half, Color("91adb8aa"), 1., 7.)

# Move shop symbols from the doorway into the lot on the small map, leaving
# room on the streets for the car and residents. The large map stays exact.
func _lot_center(value: float) -> float:
	var i := clampi(axes.bsearch(value), 1, axes.size()-1)
	var low: float = axes[i-1] + _road_width*.5
	var high: float = axes[i] - _road_width*.5
	return lerpf(low,high,.25 if value < (low+high)*.5 else .75)

func _map(c: Vector2, r: float, full: bool) -> void:
	var corner := c - Vector2(r,r)
	_plate(Rect2(corner-Vector2(0,MAP_CAP),Vector2(r*2,r*2 + MAP_CAP + (0 if full else 26))), NAVY)
	var north := c-Vector2(0,r)
	_center(north+Vector2(0,5),"N",15,SNOW,DISPLAY)
	for side in [-1.,1.]:
		draw_line(north+Vector2(side*14,0),north+Vector2(side*(r-13),0), EDGE)
	var limit := float(axes.back())
	var scale_map := (r-13)/(limit+_road_width*.5)
	_streets(c,scale_map,full)
	var labels := []
	for person in state.dots:
		var p: Vector2 = c + person.position*scale_map
		draw_circle(p, 7 if full else 5, NAVY)
		draw_circle(p, 5 if full else 3.6, person.color)
		if full:
			labels.append([p, person.label, SNOW])
	for shop in state.get("shops", []):
		var point: Vector2 = shop.position
		if not full:
			point = Vector2(_lot_center(point.x),_lot_center(point.y))
		var p: Vector2 = c + point * scale_map
		var ink := _shop_color(shop.id, shop.stage < 5)
		_shop_icon(p, 10 if full else 5, ink, shop.id)
		if full:
			labels.push_front([p, shop.label, ink])
	var jump := c + ramp*scale_map
	draw_line(jump+Vector2(-4,3),jump+Vector2(0,-3),RED,3,true)
	draw_line(jump+Vector2(0,-3),jump+Vector2(4,3),RED,3,true)
	if not state.driving:
		_diamond(c + state.car_pos * scale_map, 7, RED)
	if state.job != "":
		_diamond(c + state.target * scale_map, 10 if full else 7, GOLD)
	var focus: Vector2 = c + state.pos * scale_map
	var points := PackedVector2Array()
	var radius := 12. if full else 9.
	for point in [Vector2(0,-12),Vector2(8,8),Vector2(0,5),Vector2(-8,8)]:
		points.append(focus+point.rotated(-state.yaw)*(radius/12.))
	draw_circle(focus, radius, Color("0c1722e8"), true, -1, true)
	draw_circle(focus, radius+1, Color(SEA,.6), false, 1., true)
	draw_colored_polygon(points, SEA)
	if full:
		var occupied := [_pin_bounds(focus), _pin_bounds(jump)]
		if not state.driving:
			occupied.append(_pin_bounds(c + state.car_pos * scale_map))
		if state.job != "":
			occupied.append(_pin_bounds(c + state.target * scale_map))
		for pin in labels:
			occupied.append(_pin_bounds(pin[0]))
		for pin in labels:
			_map_label(pin[0], pin[1], pin[2], Rect2(corner, Vector2.ONE*r*2.).grow(-5.), occupied)
	if not full:
		draw_line(c+Vector2(-r+12,r-2), c+Vector2(r-12,r-2), EDGE)
		_center(c+Vector2(0,r+17), language.line("hud.shortcuts"), 14, FAINT)

func _pin_bounds(point: Vector2) -> Rect2:
	return Rect2(point - Vector2(12,12), Vector2(24,24))

# On the same corner the resident, storefront and car can all share a map tile.
func _map_label(point: Vector2, caption: String, ink: Color, bounds: Rect2, occupied: Array) -> void:
	var c := bounds.get_center()
	var width := _font.get_string_size(caption, 0, -1, 16).x + 12
	var side := 1 if point.x >= c.x else -1
	var step := 25 if point.y >= c.y else -25
	for dy: float in [0, step, -step, 2*step, -2*step, 3*step, -3*step]:
		for direction in [side, -side]:
			var x := point.x + 13 if direction > 0 else point.x - 13 - width
			var rect := Rect2(x, point.y + dy - 12, width, 24)
			if not bounds.encloses(rect) or occupied.any(func(other: Rect2): return rect.intersects(other)):
				continue
			occupied.append(rect)
			if dy != 0:
				draw_line(point, rect.get_center(), Color(ink,.5), 1, true)
			_panel(x, rect.position.y, width, 24, NAVY, 5)
			_text(rect.position + Vector2(6,18), caption, 16, ink)
			return

func _speed(bottom_right: Vector2) -> void:
	var footprint := Vector2(220,119)
	var o := bottom_right-footprint
	_plate(Rect2(o,footprint), GLASS, 16.)
	_text(o+Vector2(23,28), state.model.to_upper(), 18, SEA, DISPLAY)
	_text(o+Vector2(157,28), "KM/H", 17, FAINT, DISPLAY)
	# Fixed digit columns prevent the speed readout moving as the car accelerates.
	var speed := roundi(state.speed)
	var digits := "%03d" % speed
	for i in 3:
		var padding := (i == 0 and speed < 100) or (i == 1 and speed < 10)
		_center(o+Vector2(36+33*i,85), digits[i], 72, Color(FAINT,.54) if padding else SNOW, DISPLAY)
	draw_line(o+Vector2(139,39), o+Vector2(132,85), EDGE, 1.4, true)
	var gear := o+Vector2(175,62)
	if state.gear.length() > 1:
		_center(gear+Vector2(0,6), state.gear, 16, GOLD)
	else:
		_center(gear+Vector2(0,13), state.gear, 37, GOLD, DISPLAY)

	var pace := clampf(speed / float(state.limit), 0.0, 1.0)
	for i in 30:
		var tick := o+Vector2(20+i*6.1,104)
		var ink := RED if i >= 26 else SEA
		if i >= pace*30:
			ink = Color(RED,.54) if i >= 26 else EDGE
		draw_line(tick, tick+Vector2(2.5,-9), ink, 4., true)

func _hint_key_width(key: String) -> float:
	return 64. if key == "Space" else 24.

func _hints(x: float, y: float) -> void:
	if state.hints.is_empty():
		return
	var span := 10.
	var widths: Array[float] = []
	for pair in state.hints:
		var width := _hint_key_width(pair[0]) + 30. + _font.get_string_size(pair[1], 0, -1, 16).x
		widths.append(width)
		span += width
	x -= span/2
	_plate(Rect2(x, y, span, 44))
	x += 16
	for i in state.hints.size():
		var pair: Array = state.hints[i]
		var key_width := _hint_key_width(pair[0])
		_keycap(Rect2(x,y+10,key_width,24), pair[0], pair[0] == "Q")
		_text(Vector2(x+key_width+8,y+28),pair[1],16)
		x += widths[i]

func _guide() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("06142199"))
	var o := size/2 - Vector2(365,323)
	_plate(Rect2(o,Vector2(730,646)), Color("0c1923fa"), 16.)
	_text(o+Vector2(41,63),"OPENPOLIS    /",40,SEA,DISPLAY)
	var title := language.line("guide.paused" if paused else "guide.controls")
	_text(o+Vector2(267,63),title,32,SEA)
	var controls := [
		[language.line("guide.arrows"),"guide.move"],
		["Space  /  Shift","guide.drift"],
		[language.line("guide.mouse"),"guide.view"],
		["E  /  R","guide.car"],
		["B","guide.horn"],
		["F  /  Q","guide.chat"],
		["F  /  J","shop.guide"],
		["G","guide.ride"],
		["Tab  /  F2","guide.map"],
		["H  /  Esc","guide.menu"],
		["L","guide.language"]
	]
	if state.can_switch:
		controls.append(["F3", "guide.graphics"])
	for i in controls.size():
		var pos := o+Vector2(43, 105+i*38)
		_text(pos, controls[i][0], 19, GOLD)
		_text(pos+Vector2(247,0), language.line(controls[i][1]), 19)
	_center(o+Vector2(611,485),Language.NAMES[language.code],18,SEA)
	if state.can_switch:
		_center(o+Vector2(611,523),state.graphics,18,SEA)
	draw_line(o+Vector2(42,559),o+Vector2(688,559),Color("335362"),1)
	_text(o+Vector2(42,594),"OpenPolis  0.1     /     © 2026 LiberaNt LLC     /     Godot Engine",16,FAINT)
	_text(o+Vector2(42,619),"godotengine.org/license    ·    Barlow Condensed  +  Noto Sans TC / JP  (OFL)",14,FAINT)

func set_paused(value: bool) -> void:
	paused = value
	get_tree().paused = value
	visible = true
	queue_redraw()

func _input(event: InputEvent) -> void:
	if chat.visible:
		return
	var clicked: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if event.is_action_pressed("language") or (visible and clicked and _language_rect().has_point(event.position)):
		get_viewport().set_input_as_handled()
		change_language.emit()
	elif trading:
		# The simulation handles F / Esc, including a shop closing due to damage.
		if not event.is_action_pressed("pause") and not event.is_action_pressed("talk"):
			if state.shop.has("garage"):
				_garage.input(event, clicked)
			else:
				_trade_input(event, clicked)
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("graphics"):
		get_viewport().set_input_as_handled()
		change_graphics.emit()
	elif paused and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		set_paused(false)
