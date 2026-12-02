extends "res://source/tile/tile_decor/tile_face.gd"


var og_face_text_line = TightTextLine.new()
var slashThing = ""
var oldie = Globals.tileThingEnabled

func _ready():
	if Engine.is_editor_hint():
		face_info = FaceInfo.new()
		update_visual(false)


func _process(_delta):
	if Engine.is_editor_hint():
		return

	if face_info.get_face_count() > 1 and displaying_permutation_face_index == -1 and not frozen:
		update_face(true)
	
	if oldie != Globals.tileThingEnabled:
		oldie = Globals.tileThingEnabled
		queue_redraw()


func get_layer() -> Layer:
	return Layer.FACE


func get_priority() -> int:
	return Callbacks.BASE_GAME_PRIORITY.FIRST


func set_tile_info(_tile_info: TileInfo) -> void :
	tile_info = _tile_info


func freeze():
	frozen = true


func unfreeze():
	frozen = false
	update_face()


func set_displaying_permutation_face_index(index):
	displaying_permutation_face_index = index
	update_visual()


func set_wildcard_faces(new_faces: Dictionary[int, String]) -> void :
	wildcard_faces = new_faces


func get_resolved_faces():
	return face_info.get_resolved_faces(wildcard_faces)


func set_color(color):
	face_color = color


func get_face_color() -> Color:
	var color: = Color.BLACK

	color = CallbackManager.call_accumulated_callbacks(
		Callbacks.TILE_GET_FACE_COLOR.values(), 
		tile_info, 
		color, 
		[tile_info, color]
	)

	return color


func get_alt_face_color() -> Color:
	var color: = Color.WHITE

	color = CallbackManager.call_accumulated_callbacks(
		Callbacks.TILE_GET_ALT_FACE_COLOR.values(), 
		tile_info, 
		color, 
		[tile_info, color]
	)

	return color


func get_value_color() -> Color:
	var color: = get_face_color()

	color = CallbackManager.call_accumulated_callbacks(
		Callbacks.TILE_GET_VALUE_COLOR.values(), 
		tile_info, 
		color, 
		[tile_info, color]
	)

	return color


func get_deboss_color() -> Color:
	var color: = Globals.TILE_DEBOSS_COLOR[TileStatus.DEFAULT][0]

	color = CallbackManager.call_accumulated_callbacks(
		Callbacks.TILE_GET_DEBOSS_COLOR.values(), 
		tile_info, 
		color, 
		[tile_info, color]
	)

	return color


func set_value(new_value):
	value = new_value


func update_face(call_visual = false):
	var prev_face_index: = face_index
	if displaying_permutation_face_index != -1:
		face_index = displaying_permutation_face_index
	elif face_info.faces.size() > 1:

		var game_time = Time.get_ticks_msec()
		var num_faces = face_info.faces.size()


		var divided_time = game_time % SHIMMERING_FACE_TIME_MS
		face_index = floor(divided_time / (SHIMMERING_FACE_TIME_MS / num_faces))
	elif face_info.faces.size() > 0:
		face_index = 0

	if face_index != prev_face_index and call_visual:
		update_visual(false)


func get_face_text(do_alteration: = true, do_punctuation: = true, get_face_index: int = face_index):
	return face_info.get_face_text(get_face_index, do_alteration, do_punctuation, wildcard_faces)


func update_visual(call_face = true):
	if not frozen and call_face:
		update_face()

	face_text = get_face_text()

	face_color = get_face_color()
	value_color = get_value_color()
	deboss_color = get_deboss_color()

	if force_no_value or is_faceless:
		value_text = ""
	else:
		value_text = str(value)


	if face_text in Letters.NUMPAD_CHARACTERS:
		value_text = ""
		keypad_text = "".join(Letters.NUMPAD_CHARACTERS[face_text])
		if tile_info != null and tile_info.has_status(TileStatus.CAPITAL):
			keypad_text = keypad_text.to_upper()
	else:
		keypad_text = ""
		if (face_info.contains_wildcard() and wildcard_faces.is_empty()) or value == 0:
			value_text = ""


	var face_length = len(face_text)
	if tile_info != null and tile_info.has_status(TileStatus.CAPITAL) and face_length > 0:
		if keypad_text != "":
			draw_underline = false
		else:
			var has_capital_letter: = false
			for i in face_length:
				var lower: String = face_text[i].to_lower()
				if lower != face_text[i] and lower in Letters.ALPHABET:
					has_capital_letter = true
					break

			draw_underline = not has_capital_letter
	else:
		draw_underline = false

	queue_redraw()


func get_face_line(line: TightTextLine, text: String) -> Dictionary:
	var font_size = BASE_FONT_SIZE
	var no_period = text.rstrip(".")
	var length_without_period = len(no_period)
	if length_without_period >= 3:
		font_size = THREE_CHARACTER_FONT_SIZE
	elif length_without_period >= 2:
		font_size = TWO_CHARACTER_FONT_SIZE

	if keypad_text != "":
		font_size = KEYPAD_FACE_FONT_SIZE

	var face_tight_rect = line.fit_space(text, FONT, font_size, MAX_WIDTH, MAX_HEIGHT)
	var face_draw_pos = - face_tight_rect.position - face_tight_rect.size / 2
	if value_text != "":
		face_draw_pos += FACE_WITH_VALUE_OFFSET

	if keypad_text != "":
		face_draw_pos += FACE_OFFSET_KEYPAD
	else:
		face_draw_pos += BASE_FACE_OFFSET

	return {line = line, position = face_draw_pos}


func _draw():
	var drawing_lines = []
	if dice_pips in DICE_PIP_POSITIONS and wildcard_faces.is_empty():
		dice_pip_line.clear()
		dice_pip_line.add_string("•", DICE_FONT, DICE_PIP_FONT_SIZE)
		var tight_rect: = dice_pip_line.get_tight_rect()
		for pos: Vector2 in DICE_PIP_POSITIONS[dice_pips]:
			var draw_pos: = pos - tight_rect.position - tight_rect.size / 2
			drawing_lines.append({line = dice_pip_line, position = draw_pos})
	else:
		if face_text != "":
			drawing_lines.append(get_face_line(face_text_line, face_text))
			if face_info.get_faces()[0] == "/" and face_text.contains("/"):
				slashThing = face_text
			if face_text != face_info.get_faces()[0] and face_text[0] != face_info.get_faces()[0] and not face_text.contains("?") and not (face_text.contains("$") or face_text.contains("¥") or face_text.contains("€") or face_text.contains("£") or face_text.contains("/") or  ( (face_text.contains(".") or face_text.contains("!")) and not (face_info.get_faces()[0].contains("*") or face_info.get_faces()[0].contains("1") or face_info.get_faces()[0].contains("2") or face_info.get_faces()[0].contains("3") or face_info.get_faces()[0].contains("4") or face_info.get_faces()[0].contains("5") or face_info.get_faces()[0].contains("0") or face_info.get_faces()[0].contains("6") or face_info.get_faces()[0].contains("7") or face_info.get_faces()[0].contains("8") or face_info.get_faces()[0].contains("9")) )or (face_text == face_info.get_faces()[0].to_pascal_case())):
				if dice_pips in DICE_PIP_POSITIONS:
					og_face_text_line.clear()
					var dice = 0
					if Globals.tileThingEnabled:
						for pos: Vector2 in DICE_PIP_POSITIONS[dice_pips]:
							dice += 1
					var value_tight_rect = og_face_text_line.get_tight_rect()
					var value_draw_pos = (Vector2(-3.6,4.2)+FACE_OFFSET_KEYPAD - value_tight_rect.size - value_tight_rect.position)
					if dice == 1:
						og_face_text_line.add_string("⚀", FONT, VALUE_FONT_SIZE+3)
					if dice == 2:
						og_face_text_line.add_string("⚁", FONT, VALUE_FONT_SIZE+3)
					if dice == 3:
						og_face_text_line.add_string("⚂", FONT, VALUE_FONT_SIZE+3)
					if dice == 4:
						og_face_text_line.add_string("⚃", FONT, VALUE_FONT_SIZE+3)
					if dice == 5:
						og_face_text_line.add_string("⚄", FONT, VALUE_FONT_SIZE+3)
					if dice == 6:
						og_face_text_line.add_string("⚅", FONT, VALUE_FONT_SIZE+3)
					if dice == 7:
						value_draw_pos = (Vector2(-5.9,3)+FACE_OFFSET_KEYPAD - value_tight_rect.size - value_tight_rect.position)
						og_face_text_line.add_string("🁜", FONT, VALUE_FONT_SIZE+5)
					if dice == 8:
						value_draw_pos = (Vector2(-5.9,3)+FACE_OFFSET_KEYPAD - value_tight_rect.size - value_tight_rect.position)
						og_face_text_line.add_string("🁝", FONT, VALUE_FONT_SIZE+5)
					if dice == 9:
						value_draw_pos = (Vector2(-5.9,3)+FACE_OFFSET_KEYPAD - value_tight_rect.size - value_tight_rect.position)
						og_face_text_line.add_string("🁞", FONT, VALUE_FONT_SIZE+5)
						
					drawing_lines.append({line = og_face_text_line, position = value_draw_pos, color = value_color})
				else:
					og_face_text_line.clear()
					if face_info.get_faces()[0] == "/":
						og_face_text_line.add_string(slashThing, FONT, VALUE_FONT_SIZE)
					else:
						og_face_text_line.add_string(face_info.get_faces()[0], FONT, VALUE_FONT_SIZE)
					var value_tight_rect = og_face_text_line.get_tight_rect()
					var value_draw_pos = (Vector2(3.1,12.9)+FACE_OFFSET_KEYPAD - value_tight_rect.size - value_tight_rect.position)
					if Globals.tileThingEnabled:
						drawing_lines.append({line = og_face_text_line, position = value_draw_pos, color = value_color})

		if keypad_text != "":
			keypad_text_line.clear()
			keypad_text_line.add_string(keypad_text, FONT, KEYPAD_HINT_FONT_SIZE)
			var keypad_tight_rect = keypad_text_line.get_tight_rect()
			var keypad_hint_draw_pos = KEYPAD_TEXT_OFFSET - keypad_tight_rect.position - Vector2(keypad_tight_rect.size.x / 2, 0.0)
			drawing_lines.append({line = keypad_text_line, position = keypad_hint_draw_pos})

		if value_text != "":
			value_text_line.clear()
			value_text_line.add_string(value_text, FONT, VALUE_FONT_SIZE)
			var value_tight_rect = value_text_line.get_tight_rect()
			var value_draw_pos = (VALUE_TEXT_BR - value_tight_rect.size - value_tight_rect.position)
			drawing_lines.append({line = value_text_line, position = value_draw_pos, color = value_color})

		if draw_underline:
			underline_text_line.clear()
			underline_text_line.add_string("_", FONT, BASE_FONT_SIZE)
			var underline_tight_rect = underline_text_line.get_tight_rect()
			var underline_draw_pos = UNDERLINE_POSITION - underline_tight_rect.position - underline_tight_rect.size / 2
			drawing_lines.append({line = underline_text_line, position = underline_draw_pos})

	var using_deboss_color: = deboss_color
	if deboss_override_amount > 0.0:
		using_deboss_color = deboss_color.lerp(deboss_override_color, deboss_override_amount)

	for line: Dictionary in drawing_lines:
		line.line.draw(get_canvas_item(), line.position + DEBOSS_HIGHLIGHT_OFFSET, line.get("deboss_color", using_deboss_color))

	for line: Dictionary in drawing_lines:
		line.line.draw(get_canvas_item(), line.position, line.get("color", face_color))
