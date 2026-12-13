## Einmalige Fahrtgrund-Gespräche mit Untertiteln oberhalb der Inventarleiste.
## Behält Gesprächsverbrauch pro Person innerhalb der Hauptspiel-Sitzung, auch bei Wiederkehr.

extends Node
const Texts = preload("res://game/dialogue/trip_dialogue_data.gd")
var scene: Node3D
var active := false
var completed: Dictionary = {}
var target: Node3D
var line_index := 0
var elapsed := 0.0
var duration := 0.0
var question_index := -1
var panel: PanelContainer
var speaker: Label
var subtitle: Label
var lines: Array[Dictionary] = []


## Erstellt eine zentrierte, nicht anklickbare Untertitelanzeige über der Hotbar.
func _ready() -> void:
	panel = PanelContainer.new()
	panel.name = "DialogueSubtitles"
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_top = -210
	panel.offset_bottom = -94
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(.015, .02, .025, .86)
	style.set_corner_radius_all(7)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style)
	scene.ui_layer.add_child(panel)
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(stack)
	speaker = Label.new()
	speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	speaker.add_theme_font_size_override("font_size", 16)
	speaker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(speaker)
	subtitle = Label.new()
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_font_size_override("font_size", 22)
	subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(subtitle)
	update_layout()
	panel.hide()


## Prüft Gesprächsbestand und Personenzustand ohne die einmalige Frage zu verbrauchen.
func can_start(car: Node3D) -> bool:
	return (
		not active
		and is_instance_valid(car)
		and Texts.REPLIES.has(car.driver_name)
		and not completed.has(car.driver_name)
		and car.state == car.State.PARKED
		and not car.pickup_reserved
		and not car.driver.is_injured()
		and car.driver.state in [car.driver.State.SEATED, car.driver.State.OUTSIDE]
	)


## Reserviert die einmalige Frage und zeigt die Polizeizeile; Variantenindex dient reproduzierbaren Tests.
func begin(car: Node3D, variant := -1) -> bool:
	if not can_start(car):
		return false
	target = car
	completed[car.driver_name] = true
	question_index = (
		variant
		if variant >= 0 and variant < Texts.QUESTIONS.size()
		else randi_range(0, Texts.QUESTIONS.size() - 1)
	)
	(
		lines
		. assign(
			[
				{"speaker": "OFFICER", "text": Texts.QUESTIONS[question_index]},
				{"speaker": car.driver_name, "text": Texts.REPLIES[car.driver_name]},
			]
		)
	)
	line_index = 0
	active = true
	scene.equipment.cancel()
	scene.close_interaction()
	show_line()
	return true


## Aktualisiert Sprecher, Text und eine aus der Textlänge abgeleitete Lesedauer.
func show_line() -> void:
	elapsed = 0
	speaker.text = lines[line_index].speaker
	speaker.add_theme_color_override(
		"font_color", Color("9dcbe3") if line_index == 0 else Color("efd58b")
	)
	update_layout()
	subtitle.text = lines[line_index].text
	duration = clampf(float(subtitle.text.length()) / 17.0 + 1.0, 2.4, 8.0)
	panel.show()
	update_layout()


## Zentriert die Anzeige bei Fenstergrößenwechsel und hält Abstand zur unteren Inventarleiste.
func update_layout() -> void:
	var margin := maxf(24, (scene.get_viewport().get_visible_rect().size.x - 920) / 2)
	panel.offset_left = margin
	panel.offset_right = -margin
	subtitle.custom_minimum_size.x = maxf(
		1, scene.get_viewport().get_visible_rect().size.x - 2 * margin - 36
	)


## Wechselt erst nach einer kurzen Mindestsichtzeit zur nächsten Zeile oder beendet das Gespräch.
func advance() -> void:
	if not active or elapsed < .35:
		return
	line_index += 1
	if line_index >= lines.size():
		finish()
	else:
		show_line()


## Blendet Untertitel aus, ohne Folgeaktion oder neue Gesprächsoption auszulösen.
func finish() -> void:
	active = false
	panel.hide()
	target = null


## Führt Lesedauer in Echtzeit weiter und unterbricht, falls die Person verletzt oder entfernt wird.
func _process(delta: float) -> void:
	if not active:
		return
	if not is_instance_valid(target) or target.driver.is_injured():
		finish()
		return
	elapsed += delta / maxf(Engine.time_scale, .001)
	update_layout()
	if elapsed >= duration:
		advance()
