## Location selection widget for the main menu.
## Loads cities from a JSON file, lets the user pick a country and city
## from dropdowns, and emits the selected geographic coordinates.
extends GridContainer

## Parsed city data loaded from cities.json. Each entry has a country
## name and a list of cities with lat/lon coordinates.
var cities

## Index of the currently selected country in the cities array.
var country_index

## Emitted whenever a location is committed, including the automatic
## initial selection performed in _ready() (select_country(0) ->
## select_city(0) -> commit_location) and each subsequent dropdown change.
## Not only on explicit user commits.
## @param lat Latitude in degrees.
## @param lon Longitude in degrees.
signal new_location(lat, lon)

func _ready():
	var f : FileAccess = FileAccess.open("res://openstreetmap_demos/cities.json",FileAccess.READ)
	cities = JSON.parse_string(f.get_as_text())
	f.close()
	for c in cities:
		$Country.add_item(c.country)
	select_country(0)

## Selects a country by index, repopulates the city dropdown,
## and auto-selects the first city (which commits and emits new_location).
## Connected to the Country dropdown's item_selected signal.
## @param i Index into the cities array.
func select_country(i):
	country_index = i
	$City.clear()
	for c in cities[i].cities:
		$City.add_item(c.city)
	select_city(0)

## Selects a city by index within the current country,
## updates the latitude/longitude fields, and commits the location
## (emitting new_location). Connected to the City dropdown's
## item_selected signal.
## @param i Index into the current country's cities array.
func select_city(i):
	$Latitude.text = str(cities[country_index].cities[i].lat)
	$Longitude.text = str(cities[country_index].cities[i].lon)
	commit_location("")

## Emits new_location with the coordinates currently in the
## latitude/longitude text fields. Called internally by select_city;
## no commit button is connected in locations.tscn, but the method can
## be connected to UI events (its parameter is ignored).
## @param _unused_param Ignored signal parameter.
func commit_location(_unused_param):
	emit_signal("new_location", float($Latitude.text), float($Longitude.text))
