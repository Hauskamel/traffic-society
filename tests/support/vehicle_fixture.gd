## Historischer Vier-Modell-Bestand ausschließlich für bestehende Fahrzeugprüfungen.
## Die echte Hauptszene verwendet weiterhin nur Bobby und Steve.

extends RefCounted
const VEHICLES := [
	{
		"driver": "Bobby Mayer",
		"plate": "TS BM 104",
		"model": "Limousine",
		"kind": "sedan",
		"color": "477e89",
		"length": 4.2,
		"height": 1.65
	},
	{
		"driver": "Nora Beck",
		"plate": "TS NB 217",
		"model": "Kleinwagen",
		"kind": "hatch",
		"color": "c9a452",
		"length": 3.5,
		"height": 1.65
	},
	{
		"driver": "Erik Sommer",
		"plate": "TS ES 308",
		"model": "Transporter",
		"kind": "van",
		"color": "d8d1bc",
		"length": 5.0,
		"height": 2.35
	},
	{
		"driver": "Mara Wolf",
		"plate": "TS MW 412",
		"model": "Pickup",
		"kind": "pickup",
		"color": "a55f51",
		"length": 4.8,
		"height": 1.9
	},
]


## Erzeugt eine Hauptszene mit explizitem Vier-Modell-Prüfbestand vor deren _ready.
static func create_scene() -> Node3D:
	var scene = load("res://game/world/main.tscn").instantiate()
	scene.traffic_roster.assign(VEHICLES)
	return scene
