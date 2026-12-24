# SpriteSheet From https://inmenus.itch.io/dog

extends Node2D
var speed = 150
var direction = Vector2(1, 0)
var screen_size = Vector2()
var window_size = Vector2(200, 200)

var idle_timer = 0.0
var is_idling = false

var is_dragging = false
var drag_offset = Vector2()

var is_sitting = false
var press_pos = Vector2.ZERO
var menu = PopupMenu.new()


@onready var animated_sprite = $AnimatedSprite2D
@onready var area = $Area2D

@onready var sit = $SitSound
@onready var bark = $BarkSound
@onready var jump = $JumpSound
var is_muted = false

var is_following = false
var pet_size = 1.0

var message = Label.new()
var message_timer = 0.0

var follow_messages = ["I am Here!", "Found You <3", "Hi There :) ", "Missed Me? :( "]
var sit_messages = ["Taking a Rest...", "ComFy!", "Zzz Soon..", "Chilling Here"]
var tame_messages = ["Dont Tickle Me! T-T", "Hush Hush Hush", "More Cuddles :) ", "Love You", "Dont You Have Any Work?"]

func _ready():
	screen_size = Vector2(DisplayServer.screen_get_size())
	animated_sprite.play("walk")
	area.input_event.connect(_on_area_input)
	animated_sprite.flip_h = direction.x > 0
	
	add_child(menu)
	menu.add_item("Pet", 0)
	menu.add_item("Sit", 1)
	menu.add_item("Walk", 2)
	menu.add_item("Jump", 3)
	menu.add_separator()
	menu.add_item("Quit", 4)
	menu.id_pressed.connect(_on_menu_item)
	menu.add_item("Mute", 5)
	
	pet_size = animated_sprite.scale.x
	menu.add_item("Follow Me", 6)
	
	menu.reset_size()
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color.WHITE
	style.set_corner_radius_all(7)
	style.set_content_margin_all(6)
	
	message.add_theme_stylebox_override('normal', style)
	message.add_theme_color_override("font_color", Color.BLACK)
	message.add_theme_font_size_override("font_size", 11)
	message.position = Vector2(10, 6)
	message.size = Vector2(180, 0)
	message.custom_minimum_size = Vector2(180, 0)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.autowrap_mode = TextServer.AUTOWRAP_WORD
	message.visible = false

	var ui = CanvasLayer.new()
	add_child(ui)
	ui.add_child(message)


func _physics_process(delta: float) -> void:
	
	if message_timer > 0:
		message_timer -= delta
		if message_timer <= 0:
			message.visible = false
	
	if is_dragging:
		var mouse_pos = Vector2(DisplayServer.mouse_get_position())
		var new_win_pos = mouse_pos - drag_offset
		DisplayServer.window_set_position(Vector2i(new_win_pos))
		return
		
		
	if is_idling:
		idle_timer -= delta
		if idle_timer <= 0:
			is_idling = false
			speed = 150
			animated_sprite.play("walk")
		return
	
	if is_sitting:
		return
	
	
	var window_position = Vector2(DisplayServer.window_get_position())
	
	if is_following:
		var target = Vector2(DisplayServer.mouse_get_position()) - window_size / 2
		var different = target - window_position
		if different.length() > 40:
			direction = different.normalized()
			animated_sprite.flip_h = direction.x > 0
			animated_sprite.play("walk")
		else:
			if animated_sprite.animation != "ideal":
				animated_sprite.play("ideal")
				play_sound(bark)
				say(follow_messages.pick_random())
			return
		
	
	window_position += direction * speed * delta
	print(window_position)
	window_position.x = clamp(window_position.x, 0, screen_size.x - window_size.x)
	window_position.y = clamp(window_position.y, 0, screen_size.y - window_size.y)
	DisplayServer.window_set_position(Vector2i(window_position))
	
	if window_position.x <= 0 or window_position.x >= screen_size.x - window_size.x:
		direction.x *= -1
		animated_sprite.flip_h = direction.x > 0
		maybe_idle()
	if window_position.y <= 0 or window_position.y >= screen_size.y - window_size.y:
		direction.y *= -1
		maybe_idle()

func maybe_idle():
	if randf() < 0.3:
		is_idling = true
		idle_timer = randf_range(1.5, 3.5)
		if randi() % 2 == 0:
			animated_sprite.play("ideal")
		else:
			animated_sprite.play("sit loop")



func _on_area_input(_viewport, event, _shape_idx):
	if not (event is InputEventMouseButton):
		return
		
	# Click Right and the Menu Opens, COOL!!!
	if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		menu.position = Vector2i(DisplayServer.mouse_get_position())
		menu.popup()
		return
		
		#scroll to change size of pet!
	if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
		pet_size = clamp(pet_size + 0.1, 0.5, 6.0)
		animated_sprite.scale = Vector2(pet_size, pet_size)
		return
		
	if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		pet_size = clamp(pet_size - 0.1, 0.5, 6.0)
		animated_sprite.scale = Vector2(pet_size, pet_size)
		return
		
	# Double Click and your pet jumps with joy <3
	if event.button_index == MOUSE_BUTTON_LEFT and event.double_click:
		is_dragging = false
		is_sitting = false
		is_idling = true
		idle_timer = 0.8
		animated_sprite.play("jump")
		play_sound(jump)
		return	
		
	# Left Press to drag your pet accross your screen!
	if event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			is_dragging = true
			press_pos = Vector2(DisplayServer.mouse_get_position())
			drag_offset = press_pos - Vector2(DisplayServer.window_get_position())
		else:
			is_dragging = false
			var release_pos = Vector2(DisplayServer.mouse_get_position())
			
			# if the mouse moved a vey little, He understands it as a click!!
			if press_pos.distance_to(release_pos) < 6:
				is_idling = true
				idle_timer = 1.0
				animated_sprite.play("tame")
				play_sound(bark)
				say(tame_messages.pick_random())


func _on_menu_item(id):
	if id == 0:
		is_idling = true
		idle_timer = 1.2
		animated_sprite.play("tame")
		play_sound(bark)
		say(tame_messages.pick_random())
		
	elif id == 1: #sit
		is_sitting = true
		is_idling = false
		animated_sprite.play("sit")
		play_sound(sit)
		say(sit_messages.pick_random())
		await animated_sprite.animation_finished
		if is_sitting:
			animated_sprite.play("sit loop")
			
	elif id == 2: #walk
		is_sitting = false
		is_idling = false
		animated_sprite.play("walk")
	
		
	elif id == 3: #JumP
		is_sitting = false
		is_idling = true
		idle_timer = 0.8
		animated_sprite.play("jump")
		play_sound(jump)
	elif  id == 4: #Quit
		get_tree().quit()
		
	elif id == 5: # Mute
		is_muted = !is_muted
		var idx  = menu.get_item_index(5)
		menu.set_item_text(idx, "Unmute" if is_muted else "Mute")
		
	elif id == 6:
		is_following = !is_following
		is_sitting = false
		is_idling = false
		var idx = menu.get_item_index(6)
		menu.set_item_text(idx, "Stop Following Me!" if is_following else "Follow Me")
		if is_following:
			animated_sprite.play("walk")
		



func play_sound(player):
	if is_muted or player.stream == null:
		return
	player.pitch_scale = randf_range(0.92, 1.12)
	player.play()

func say(text, duration = 2.0):
	message.text = text
	message.visible = true
	message_timer = duration
