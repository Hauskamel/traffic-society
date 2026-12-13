## Prüft den echten Zwei-Personen-Bestand und englische einmalige Fahrtgrund-Gespräche.
extends SceneTree
const Texts = preload("res://game/dialogue/trip_dialogue_data.gd")
var errors: Array[String] = []
var scene: Node


## Startet die Prüfung nach Aufbau des SceneTree.
func _initialize() -> void:
	call_deferred("run")


## Sammelt fehlgeschlagene Anforderungen für den abschließenden Exitcode.
func check(ok: bool, message: String) -> void:
	if not ok:
		errors.append(message)
		push_error(message)


## Wartet reale Physikschritte ab.
func frames(count: int) -> void:
	for i in range(count):
		await physics_frame


## Speichert im grafischen Modus die tatsächliche Untertitelposition als Prüfspur.
func capture(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await process_frame
	await process_frame
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png("user://dialogue-" + name + ".png")


## Prüft Bestand, Sprachdaten, Einmaligkeit, Menüweg und automatische Beendigung.
func run() -> void:
	scene = load("res://game/world/main.tscn").instantiate()
	root.add_child(scene)
	scene.set_physics_process(false)
	scene.set_process(false)
	scene.traffic.set_physics_process(false)
	check(scene.traffic.cars.size() == 2, "Main traffic contains exactly two authored NPCs")
	var names: Array[String] = []
	for car in scene.traffic.cars:
		names.append(car.driver_name)
		car.set_physics_process(false)
	check(names == ["Bobby Mayer", "Steve Queen"], "Only Bobby and Steve appear in default roster")
	var car = scene.traffic.cars[0]
	var steve = scene.traffic.cars[1]
	check(not scene.traffic.spawn_next(90), "No retired NPC or duplicate identity can spawn")
	car.position = Vector3(7.1, .08, 5)
	steve.position = Vector3(50, .08, 50)
	car.state = car.State.PARKED
	car.speed = 0
	car.driver.reset()
	scene.traffic.controlled_car = car
	scene.aerial = false
	scene.update_camera()
	scene.equipment.tick(0)
	scene.player.position = car.window_point.global_position + Vector3(-1.3, 0, 0)
	scene.player.position.y = .05
	scene.eyes.look_at(car.window_point.global_position)
	await frames(2)
	var dialogue = scene.dialogue
	dialogue.set_process(false)
	check(
		(
			Texts.QUESTIONS.size() == 3
			and Texts.QUESTIONS[0] != Texts.QUESTIONS[1]
			and Texts.QUESTIONS[1] != Texts.QUESTIONS[2]
			and Texts.QUESTIONS[0] != Texts.QUESTIONS[2]
		),
		"Three distinct English officer greetings exist"
	)
	check(
		(
			Texts.REPLIES.size() == 2
			and "grandma" in Texts.REPLIES["Bobby Mayer"]
			and "pharmacy" in Texts.REPLIES["Bobby Mayer"]
		),
		"Bobby has one nervous pharmacy/grandmother excuse"
	)
	check(
		"giving a lecture" in Texts.REPLIES["Steve Queen"],
		"Steve is giving rather than attending the lecture"
	)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		scene.open_interaction()
		check(
			scene.interaction_actions.has("Grund für Fahrt fragen"),
			"Control menu exposes requested action"
		)
		scene.interaction_index = scene.interaction_actions.find("Grund für Fahrt fragen")
		scene.confirm_interaction()
	else:
		check(dialogue.begin(car, 0), "Seated NPC can begin conversation")
	check(
		(
			dialogue.active
			and dialogue.speaker.text == "OFFICER"
			and Texts.QUESTIONS.has(dialogue.subtitle.text)
		),
		"Officer speaks first"
	)
	check(
		not scene.equipment.allowed() and not dialogue.can_start(steve),
		"No weapon use or overlapping conversations"
	)
	dialogue.advance()
	check(dialogue.line_index == 0, "Starting E press cannot skip first line immediately")
	await capture("officer")
	dialogue._process(dialogue.duration + .1)
	check(
		(
			dialogue.active
			and dialogue.speaker.text == "Bobby Mayer"
			and dialogue.subtitle.text == Texts.REPLIES["Bobby Mayer"]
		),
		"Bobby answers with his single fixed English reply"
	)
	await capture("bobby")
	check(
		dialogue.panel.get_global_rect().end.y < scene.equipment.bar.get_global_rect().position.y,
		"Subtitles stay above inventory hotbar"
	)
	check(
		(
			absf(
				(
					dialogue.panel.get_global_rect().get_center().x
					- scene.get_viewport().get_visible_rect().get_center().x
				)
			)
			< 1
		),
		"Subtitles are horizontally centered"
	)
	dialogue._process(dialogue.duration + .1)
	check(
		not dialogue.active and not dialogue.panel.visible,
		"Conversation ends without a follow-up screen"
	)
	check(not dialogue.begin(car), "Same NPC cannot be questioned again")
	if DisplayServer.get_name() != "headless":
		scene.open_interaction()
		check(
			(
				not scene.interaction_actions.has("Grund für Fahrt fragen")
				and scene.interaction_actions.has("Aussteigen lassen")
			),
			"Trip question disappears; control actions remain"
		)
		scene.close_interaction()
	car.driver.reset()
	check(
		not dialogue.can_start(car),
		"Reset/reappearance of driver does not reset dialogue consumption"
	)
	car.position = Vector3(50, .08, 50)
	steve.position = Vector3(7.1, .08, 5)
	steve.state = steve.State.PARKED
	steve.speed = 0
	steve.driver.reset()
	check(
		not preload("res://game/documents/document_data.gd").for_car(steve).is_empty(),
		"Steve has matching document data"
	)
	check(
		dialogue.begin(steve, 2) and dialogue.question_index == 2,
		"Another NPC has independent conversation and variant"
	)
	dialogue._process(dialogue.duration + .1)
	check(
		(
			dialogue.speaker.text == "Steve Queen"
			and dialogue.subtitle.text == Texts.REPLIES["Steve Queen"]
		),
		"Steve gives his authored reply"
	)
	await capture("steve")
	dialogue._process(dialogue.duration + .1)
	check(
		not dialogue.active and dialogue.completed.size() == 2,
		"Both first conversations finish without mission or follow-up"
	)
	# A second fresh scene verifies the remaining greeting and injury interruption.
	var fresh = load("res://game/world/main.tscn").instantiate()
	root.add_child(fresh)
	fresh.set_physics_process(false)
	fresh.set_process(false)
	fresh.traffic.set_physics_process(false)
	var target = fresh.traffic.cars[0]
	target.set_physics_process(false)
	target.state = target.State.PARKED
	check(
		fresh.dialogue.begin(target, 1) and fresh.dialogue.subtitle.text == Texts.QUESTIONS[1],
		"Third authored question is usable"
	)
	target.driver.receive_hit("head", target.driver.head.global_position, Vector3.ZERO)
	fresh.dialogue._process(.1)
	check(
		not fresh.dialogue.active and not fresh.dialogue.can_start(target),
		"Injured NPC cannot continue speaking"
	)
	fresh.queue_free()
	scene.queue_free()
	await process_frame
	if errors.is_empty():
		print(
			"PASS: two authored drivers, three English questions, fixed replies, menu path, subtitle placement, once-per-person state, no follow-up and injury interruption"
		)
	quit(0 if errors.is_empty() else 1)
