extends Node

const DB_URL := "https://merlinpds-e4a38-default-rtdb.europe-west1.firebasedatabase.app"
const VERSION_CODES := ["no_help", "its", "bottom_out", "all"]

const GENDER_CODES := ["woman", "man", "non_binary", "prefer_not"]

const AGE_CODES := ["under_18", "18_24", "25_34", "35_44", "over_45", "prefer_not"]

const GAMING_XP_CODES := ["0_5h", "6_10h", "11_15h", "16_20h", "21_25h", "over_25h", "prefer_not"]

var player_id := ""

func _ready() -> void:
	# New random ID every time the game is launched (16 hex characters)
	player_id = Crypto.new().generate_random_bytes(8).hex_encode()

func send_infos() -> void:
	_send("info", HTTPClient.METHOD_PUT, {"prototype": VERSION_CODES[Global.VERSION]})


## Call when a level ends.
## outcome: "completed" or "gave_up". hints_used: 0 to 3.
func send_level(level: int, duration: float, outcome: String, nb_attempts: int, hints_used: int, hint_times: Array[float], try_times: Array[float]) -> void:
	_send("levels/level_%d" % level, HTTPClient.METHOD_PUT, {
		"level": level,
		"duration": snappedf(duration, 0.1),
		"outcome": outcome,
		"attempts": nb_attempts,
		"hints_used": hints_used,
		"hint_times": hint_times.map(func(t: float) -> float: return snappedf(t, 0.1)),
		"try_times": try_times.map(func(t: float) -> float: return snappedf(t, 0.1)),
	})


## Call when the between-level questionnaire is submitted. Scales are 0-5.
## hint_helpfulness: pass -1 if no hint was taken.
## give_up_reason: pass "" if the level wasn't given up.
func send_survey(level: int, difficulty: int, frustration: int, boredom: int,
		hint_helpfulness: int = -1, give_up_reason: String = "") -> void:
	var data := {
		"level": level,
		"difficulty": difficulty,
		"frustration": frustration,
		"boredom": boredom,
	}
	if hint_helpfulness != -1:
		data["hint_helpfulness"] = hint_helpfulness
	if give_up_reason.strip_edges() != "":
		data["give_up_reason"] = give_up_reason.strip_edges().left(500)
	_send("surveys/level_%d" % level, HTTPClient.METHOD_PUT, data)


## Call once at the end of the game.
## enjoyment, improvement, knew_mechanics: scales 0-5.
## gender_index, age_index, gaming_xp_index: the OptionButton's `selected` value
##   (-1 means nothing selected, and the answer is left out).
## comments: free text, left out if empty.
func send_final(enjoyment: int, improvement: int, knew_mechanics: int,
		gender_index: int, age_index: int, gaming_xp_index: int,
		comments: String = "") -> void:
	var data := {
		"enjoyment": enjoyment,
		"improvement": improvement,
		"knew_mechanics": knew_mechanics,
	}
	if gender_index >= 0 and gender_index < GENDER_CODES.size():
		data["gender"] = GENDER_CODES[gender_index]
	if age_index >= 0 and age_index < AGE_CODES.size():
		data["age"] = AGE_CODES[age_index]
	if gaming_xp_index >= 0 and gaming_xp_index < GAMING_XP_CODES.size():
		data["gaming_xp"] = GAMING_XP_CODES[gaming_xp_index]
	if comments.strip_edges() != "":
		data["comments"] = comments.strip_edges().left(2000)
	_send("final", HTTPClient.METHOD_PUT, data)


func _send(node: String, method: int, data: Dictionary) -> void:
	data["time"] = {".sv": "timestamp"}  # Firebase fills in the server time
	# POST adds a new entry under the node, PUT writes the node itself (once)
	var url := "%s/players/%s/%s.json" % [DB_URL, player_id, node]

	var http := HTTPRequest.new()
	add_child(http)
	@warning_ignore("untyped_declaration")
	http.request_completed.connect(func(result, code, _headers, body):
		if result != HTTPRequest.RESULT_SUCCESS:
			push_warning("Analytics '%s' network failure (result %d)" % [node, result])
		elif code != 200:
			push_warning("Analytics '%s' failed (%d): %s" % [node, code, body.get_string_from_utf8()])
		http.queue_free())
	http.request(url, ["Content-Type: application/json"], method, JSON.stringify(data))

## Gets the shared counter, adds 1, and sets Global.VERSION = counter % 4.
## Keeps the random version from Global._ready if the network fails.
func assign_version() -> void:
	var url := "%s/counter.json" % DB_URL
	for attempt in 5:
		var res := await _request(url, ["X-Firebase-ETag: true"], HTTPClient.METHOD_GET)
		if res.result != HTTPRequest.RESULT_SUCCESS:
			# Network-level failure (2 = CANT_CONNECT, 13 = TIMEOUT...) -> wait and retry
			push_warning("assign_version: GET failed (result %d), attempt %d" % [res.result, attempt + 1])
			await get_tree().create_timer(0.5 * (attempt + 1)).timeout
			continue
		if res.code != 200:
			return
		var etag := _get_header(res.headers, "etag")
		var count: int = 0 if res.body == null else int(res.body)
		res = await _request(url, ["Content-Type: application/json", "if-match: " + etag],
			HTTPClient.METHOD_PUT, str(count + 1))
		if res.code == 200:
			Global.VERSION = count % 4 as Global.Version
			return
		# 412 = someone else incremented in between, or network failure -> try again


func _request(url: String, headers: PackedStringArray, method: int, body: String = "") -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = 10.0
	add_child(http)
	var err := http.request(url, headers, method, body)
	if err != OK:
		http.queue_free()
		return {"result": HTTPRequest.RESULT_REQUEST_FAILED, "code": 0, "headers": PackedStringArray(), "body": null}
	var r: Array = await http.request_completed  # [result, code, headers, body]
	http.queue_free()
	var text: String = r[3].get_string_from_utf8()
	var parsed: Variant = null
	if text != "":
		var json := JSON.new()
		if json.parse(text) == OK:
			parsed = json.data
	return {"result": r[0], "code": r[1], "headers": r[2], "body": parsed}


func _get_header(headers: PackedStringArray, header_name: String) -> String:
	for h in headers:
		if h.to_lower().begins_with(header_name + ":"):
			return h.substr(h.find(":") + 1).strip_edges()
	return ""
