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
var jump_messages = ["I will touch the moon!", "Want Me to Jump?", "Olympic Jumper...", "With Full Energy !!", "Love To play With You <3"]



var last_mouse = Vector2()
var velocity = Vector2()
var gravity = 900.0
var gravity_on = false

var pet_count = 0

var usable = Rect2i()
var taskbar_y = 0


func _ready():
	usable = DisplayServer.screen_get_usable_rect()
	taskbar_y = usable.end.y
	screen_size = Vector2(usable.size)
	animated_sprite.play("walk")
	area.input_event.connect(_on_area_input)
	animated_sprite.frame_changed.connect(_on_frame_changed)
	animated_sprite.flip_h = direction.x > 0
	
	# add menu items
	add_child(menu)
	menu.add_item("Pet", 0)
	menu.add_item("Sit", 1)
	menu.add_item("Walk", 2)
	menu.add_item("Jump", 3)
	menu.add_separator()
	menu.add_item("Stats", 8)
	menu.add_item("Quit", 4)
	menu.id_pressed.connect(_on_menu_item)
	menu.add_item("Mute", 5)
	
	pet_size = animated_sprite.scale.x
	menu.add_item("Follow Me", 6)
	menu.add_item("Gravity: OFF", 7)
	menu.content_scale_factor = 0.3    # Menu scale Factor
	menu.add_theme_font_size_override("font_size", 11)
	menu.add_theme_constant_override("v_separation", 2)
	
	menu.reset_size()
	
	#Message Style!!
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
	
	load_pet()


func _physics_process(delta: float) -> void:
	
	if message_timer > 0:
		message_timer -= delta
		if message_timer <= 0:
			message.visible = false
	# Drag the Husky Over Your Desktop
	if is_dragging:
		var mouse = Vector2(DisplayServer.mouse_get_position())
		velocity = (mouse - last_mouse) / max(delta, 0.001)
		last_mouse = mouse
		var new_win_pos = mouse - drag_offset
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
	
	var floor_y = taskbar_y - window_size.y
	# Gravity and follow Settings!
	if gravity_on and not is_following and (window_position.y < floor_y or velocity.length() > 25):
		velocity.y += gravity * delta
		window_position += velocity * delta
		velocity = velocity.lerp(Vector2.ZERO, 2 * delta)
		
		if window_position.x <= 0 or window_position.x >= screen_size.x - window_size.x:
			window_position.x = clamp(window_position.x, 0, screen_size.x - window_size.x)
			velocity.x *= -0.6
			direction.x = 1 if velocity.x >= 0 else -1
			animated_sprite.flip_h = direction.x > 0
		if window_position.y >= floor_y:
			window_position.y = floor_y
			if abs(velocity.y) > 250:
				velocity.y *= -0.4
				play_sound(sit)
			else:
				velocity.y = 0
				direction.y = 0
				if direction.x == 0:
					direction.x = 1
				speed = 150
				animated_sprite.play("walk")
			velocity.x *= 0.85
		DisplayServer.window_set_position(Vector2i(window_position))
		return	
	else:
		velocity = Vector2.ZERO
				
	
	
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
	if not gravity_on and (window_position.y <= 0 or window_position.y >= screen_size.y - window_size.y):
		direction.y *= -1
		maybe_idle()

func maybe_idle():
	if randf() < 0.25:
		is_idling = true
		idle_timer = randf_range(1.5, 3.5)
		animated_sprite.play("ideal")



func _on_area_input(_viewport, event, _shape_idx):
	if not (event is InputEventMouseButton):
		return
		
	# Click Right and the Menu Opens, COOL!!!
	if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		menu.popup(Rect2i(DisplayServer.mouse_get_position(), Vector2i.ZERO))
		return
		
		#scroll to change size of pet!
	if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
		pet_size = clamp(pet_size + 0.1, 0.5, 1.3)
		animated_sprite.scale = Vector2(pet_size, pet_size)
		save_pet()
		return
		
	if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		pet_size = clamp(pet_size - 0.1, 0.5, 1.3)
		animated_sprite.scale = Vector2(pet_size, pet_size)
		save_pet()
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
			last_mouse = press_pos
			velocity = Vector2.ZERO
			drag_offset = press_pos - Vector2(DisplayServer.window_get_position())
		else:
			is_dragging = false
			var release_pos = Vector2(DisplayServer.mouse_get_position())
			
			# if the mouse moved a vey little, He understands it as a click!!
			if press_pos.distance_to(release_pos) < 6:
				is_idling = true
				idle_timer = 1.0
				animated_sprite.play("tame")
				pet_count += 1
				save_pet()
				play_sound(bark)
				say(tame_messages.pick_random())


func _on_menu_item(id):
	if id == 0: #Tame or Pet husky
		is_idling = true
		idle_timer = 1.2
		animated_sprite.play("tame")
		pet_count += 1
		save_pet()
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
		is_following = false
		speed = 150
		if direction.x == 0:
			direction.x = 1
		var idx = menu.get_item_index(6)
		menu.set_item_text(idx, "Follow Me")
		animated_sprite.play("walk")
	
		
	elif id == 3: #JumP
		is_sitting = false
		is_idling = true
		idle_timer = 0.8
		animated_sprite.play("jump")
		play_sound(jump)
		say(jump_messages.pick_random())
	elif  id == 4: #Quit
		save_pet()
		get_tree().quit()
		
	elif id == 5: # Mute
		is_muted = !is_muted
		var idx  = menu.get_item_index(5)
		menu.set_item_text(idx, "Unmute" if is_muted else "Mute")
		save_pet()
		
	elif id == 6: # Folow The Mouse
		is_following = !is_following
		is_sitting = false
		is_idling = false
		var idx = menu.get_item_index(6)
		menu.set_item_text(idx, "Stop Following Me!" if is_following else "Follow Me")
		if is_following:
			animated_sprite.play("walk")
	
	elif id == 7: #gravity (ON/OFF)
		gravity_on = !gravity_on
		velocity = Vector2.ZERO
		if gravity_on:
			is_sitting = false
			is_idling = false
			animated_sprite.play("walk")
		var idx = menu.get_item_index(7)
		menu.set_item_text(idx, "Gravity: On" if gravity_on else "Gravity: Off")
		save_pet()
		
	elif id == 8: # Stats
		say("Pets: " + str(pet_count) + " | Size: " + str(snapped(pet_size, 0.1)))



# Play SFX
func play_sound(player):
	if is_muted or player.stream == null:
		return
	player.pitch_scale = randf_range(0.92, 1.12)
	player.play()

#Display The Message Over Pet
func say(text, duration = 2.0):
	message.text = text
	message.visible = true
	message_timer = duration

# Make my husky bark in ideal position, like play the sound!!
func _on_frame_changed():
	if animated_sprite.animation == "ideal" and animated_sprite.frame == 0:
		play_sound(bark)

# To save and Load !!
func save_pet():
	var config = ConfigFile.new()
	config.set_value("pet", "pet_count", pet_count)
	config.set_value("pet", "pet_size", pet_size)
	config.set_value("pet", "is_muted", is_muted)
	config.set_value("pet", "gravity_on", gravity_on)
	config.save("user://pet.cfg")
	

func load_pet():
	var config = ConfigFile.new()
	if config.load("user://pet.cfg") == OK:
		pet_count = config.get_value("pet", "pet_count", 0)
		pet_size = config.get_value("pet", "pet_size", pet_size)
		is_muted = config.get_value("pet", "is_muted", is_muted)
		gravity_on = config.get_value("pet", "gravity_on", false)
		
		
		pet_size = clamp(pet_size, 0.5, 1.3)
		animated_sprite.scale = Vector2(pet_size, pet_size)
		var mute_idx = menu.get_item_index(5)
		menu.set_item_text(mute_idx, "Unmute" if is_muted else "Mute")
		var grav_idx = menu.get_item_index(7)
		menu.set_item_text(grav_idx, "Gravity: On" if gravity_on else "Gravity: Off")
