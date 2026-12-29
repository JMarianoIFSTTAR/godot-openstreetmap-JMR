## Location selection widget for the main menu.
## Loads cities from a JSON file, lets the user pick a country and city
## from dropdowns, and emits the selected geographic coordinates.
extends GridContainer

const DEMO_SWITCH = preload("res://openstreetmap_demos/demo_switch.gd")

## Identity used to consume a pending demo switch in the shared root controller.
@export var demo_scene_path: String = ""

const DEFAULT_COUNTRY = "France"
const DEFAULT_CITY = "Valenciennes"

## Parsed city data loaded from cities.json. Each entry has a country
## name and a list of cities with lat/lon coordinates.
var cities

## Index of the currently selected country in the cities array.
var country_index

## Emitted whenever a location is committed, including the automatic
## initial France / Valenciennes selection performed in _ready() and each
## subsequent dropdown change. Not only on explicit user commits.
## @param lat Latitude in degrees.
## @param lon Longitude in degrees.
signal new_location(lat, lon)

func _ready():
	var f : FileAccess = FileAccess.open("res://openstreetmap_demos/cities.json",FileAccess.READ)
	cities = JSON.parse_string(f.get_as_text())
	f.close()
	for c in cities:
		$Country.add_item(c.country)
	var pending := DEMO_SWITCH.pending(game_state, demo_scene_path)
	if not pending.is_empty():
		DEMO_SWITCH.restore_location(self, pending.get("location", {}))
		return
	var default_country_index := 0
	var default_city_index := 0
	for i in range(cities.size()):
		if cities[i].country == DEFAULT_COUNTRY:
			default_country_index = i
			for j in range(cities[i].cities.size()):
				if cities[i].cities[j].city == DEFAULT_CITY:
					default_city_index = j
			break
	select_country(default_country_index, default_city_index)

## Selects a country by index, repopulates the city dropdown,
## and auto-selects `city_index` (the first city by default), committing and
## emitting new_location. Connected to the Country dropdown's item_selected signal.
## @param i Index into the cities array.
## @param city_index Index into the selected country's cities array.
## @param emit_location Whether to emit new_location after updating the fields.
func select_country(i, city_index = 0, emit_location = true):
	country_index = i
	$Country.select(i)
	$City.clear()
	for c in cities[i].cities:
		$City.add_item(c.city)
	select_city(city_index, emit_location)

## Selects a city by index within the current country,
## updates the latitude/longitude fields, and commits the location
## (emitting new_location). Connected to the City dropdown's
## item_selected signal.
## @param i Index into the current country's cities array.
## @param emit_location Whether to emit new_location after updating the fields.
func select_city(i, emit_location = true):
	$City.select(i)
	$Latitude.text = str(cities[country_index].cities[i].lat)
	$Longitude.text = str(cities[country_index].cities[i].lon)
	if emit_location:
		commit_location("")

## Emits new_location with the coordinates currently in the
## latitude/longitude text fields. Called internally by select_city;
## no commit button is connected in locations.tscn, but the method can
## be connected to UI events (its parameter is ignored).
## @param _unused_param Ignored signal parameter.
func commit_location(_unused_param):
	emit_signal("new_location", float($Latitude.text), float($Longitude.text))
