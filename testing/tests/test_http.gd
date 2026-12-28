extends GdUnitTestSuite

## Deterministic tests for http.gd using an overridden transport and temporary files.

const RESULT_SUCCESS = 0
const RESULT_ERROR = 1


class CallbackProbe extends RefCounted:
	var calls = []

	func record(value):
		calls.append(value)


class FakeHTTP extends "res://addons/openstreetmap/global/http.gd":
	var requested_urls = []
	var request_results = []
	var cancel_count = 0

	func _request(url: String) -> Error:
		requested_urls.append(url)
		if request_results.is_empty():
			return OK
		return request_results.pop_front()

	func _cancel_request() -> void:
		cancel_count += 1


var client
var probe
var temp_dir: String


func before_test() -> void:
	temp_dir = create_temp_dir("http_tests")
	probe = CallbackProbe.new()
	client = null


func after_test() -> void:
	if client != null and is_instance_valid(client):
		client.cancel()
		client.free()
	client = null
	probe = null


func _make_client():
	client = FakeHTTP.new()
	client.download_buffer_path = temp_dir + "/buffer.bin"
	add_child(client)
	await get_tree().process_frame
	return client


func _entry(url: String, file: String, actions = null) -> Dictionary:
	if actions == null:
		actions = []
	return {"url": url, "file": file, "object": probe, "actions": actions}


func _action(value) -> Dictionary:
	return {"object": probe, "method": "record", "args": [value]}


func _write_buffer(content: String) -> void:
	var file = FileAccess.open(client.download_buffer_path, FileAccess.WRITE)
	assert_bool(file != null).is_true()
	if file == null:
		return
	file.store_string(content)
	file.close()


func _read_file(path: String) -> String:
	var file = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var content = file.get_as_text()
	file.close()
	return content


func test_download_serializes_and_coalesces_requests() -> void:
	await _make_client()
	var first = temp_dir + "/first.bin"
	var second = temp_dir + "/second.bin"
	client.download("fake://one", first, probe, "record", ["a"])
	client.download("fake://one", first, probe, "record", ["b"])
	client.download("fake://two", second, probe, "record", ["c"])

	assert_int(client.requested_urls.size()).is_equal(1)
	assert_bool(client.requested_urls[0] == "fake://one").is_true()
	assert_int(client.queue.size()).is_equal(2)
	assert_int(client.queue[0].actions.size()).is_equal(2)
	assert_bool(client.downloading).is_true()

	_write_buffer("payload")
	client._on_HTTPRequest_completed(RESULT_SUCCESS, 200, {}, "")

	assert_int(probe.calls.size()).is_equal(2)
	assert_bool(probe.calls[0] == "a" and probe.calls[1] == "b").is_true()
	assert_bool(FileAccess.file_exists(first)).is_true()
	assert_bool(_read_file(first) == "payload").is_true()
	assert_int(client.requested_urls.size()).is_equal(2)
	assert_bool(client.requested_urls[1] == "fake://two").is_true()
	assert_int(client.queue.size()).is_equal(1)
	assert_bool(client.downloading).is_true()


func test_request_start_failure_discards_entry_and_continues() -> void:
	await _make_client()
	client.request_results = [RESULT_ERROR, RESULT_SUCCESS]
	client.queue = [
		_entry("fake://bad", temp_dir + "/bad.bin"),
		_entry("fake://good", temp_dir + "/good.bin"),
	]

	await assert_error(func(): client.process_queue()).is_push_error("Cannot download fake://bad")

	assert_int(client.requested_urls.size()).is_equal(2)
	assert_bool(client.requested_urls[0] == "fake://bad").is_true()
	assert_bool(client.requested_urls[1] == "fake://good").is_true()
	assert_int(client.queue.size()).is_equal(1)
	assert_bool(client.queue[0].url == "fake://good").is_true()
	assert_bool(client.downloading).is_true()


func test_http_failure_skips_callbacks_and_continues() -> void:
	await _make_client()
	client.queue = [
		_entry("fake://bad", temp_dir + "/bad.bin", [_action("bad")]),
		_entry("fake://good", temp_dir + "/good.bin"),
	]
	client.downloading = true

	await assert_error(
		func(): client._on_HTTPRequest_completed(RESULT_ERROR, 500, {}, "")
	).is_push_error("HTTP request for fake://bad failed")

	assert_int(probe.calls.size()).is_equal(0)
	assert_int(client.requested_urls.size()).is_equal(1)
	assert_bool(client.requested_urls[0] == "fake://good").is_true()
	assert_int(client.queue.size()).is_equal(1)
	assert_bool(client.queue[0].url == "fake://good").is_true()


func test_cancel_then_late_completion_is_safe() -> void:
	await _make_client()
	client.download("fake://active", temp_dir + "/active.bin", probe, "record", ["x"])
	client.cancel()

	assert_int(client.cancel_count).is_equal(1)
	assert_int(client.queue.size()).is_equal(0)
	await assert_error(
		func(): client._on_HTTPRequest_completed(RESULT_ERROR, 0, {}, "")
	).is_success()
	assert_int(probe.calls.size()).is_equal(0)
	assert_bool(not client.downloading).is_true()


func test_missing_buffer_is_not_renamed_or_callback() -> void:
	await _make_client()
	var destination = temp_dir + "/missing.bin"
	client.queue = [_entry("fake://missing", destination, [_action("x")])]
	client.downloading = true

	await assert_error(
		func(): client._on_HTTPRequest_completed(RESULT_SUCCESS, 200, {}, "")
	).is_push_error("Invalid download buffer for fake://missing")

	assert_int(probe.calls.size()).is_equal(0)
	assert_bool(not FileAccess.file_exists(destination)).is_true()
	assert_int(client.queue.size()).is_equal(0)


func test_truncated_buffer_is_not_renamed_or_callback() -> void:
	await _make_client()
	_write_buffer("abc")
	var destination = temp_dir + "/truncated.bin"
	client.queue = [_entry("fake://truncated", destination, [_action("x")])]
	client.downloading = true
	var headers = {"Content-Length": "10"}

	await assert_error(
		func(): client._on_HTTPRequest_completed(RESULT_SUCCESS, 200, headers, "")
	).is_push_error("Invalid download buffer for fake://truncated")

	assert_int(probe.calls.size()).is_equal(0)
	assert_bool(not FileAccess.file_exists(destination)).is_true()
	assert_int(client.queue.size()).is_equal(0)


func test_native_headers_allow_complete_buffer() -> void:
	await _make_client()
	_write_buffer("payload")
	var destination = temp_dir + "/native.bin"
	client.queue = [_entry("fake://native", destination, [_action("x")])]
	client.downloading = true
	var headers = PackedStringArray(["Content-Length: 7", "Content-Type: application/octet-stream"])

	client._on_HTTPRequest_completed(RESULT_SUCCESS, 200, headers, "")

	assert_int(probe.calls.size()).is_equal(1)
	assert_bool(probe.calls[0] == "x").is_true()
	assert_bool(FileAccess.file_exists(destination)).is_true()
	assert_bool(_read_file(destination) == "payload").is_true()
	assert_int(client.queue.size()).is_equal(0)


func test_native_truncated_buffer_is_not_renamed_or_callback() -> void:
	await _make_client()
	_write_buffer("abc")
	var destination = temp_dir + "/native-truncated.bin"
	client.queue = [_entry("fake://native-truncated", destination, [_action("x")])]
	client.downloading = true
	var headers = PackedStringArray(["content-length: 10"])

	await assert_error(
		func(): client._on_HTTPRequest_completed(RESULT_SUCCESS, 200, headers, "")
	).is_push_error("Invalid download buffer for fake://native-truncated")

	assert_int(probe.calls.size()).is_equal(0)
	assert_bool(not FileAccess.file_exists(destination)).is_true()
	assert_int(client.queue.size()).is_equal(0)


func test_rename_failure_skips_callbacks() -> void:
	await _make_client()
	_write_buffer("payload")
	var destination = temp_dir + "/missing-directory/output.bin"
	client.queue = [_entry("fake://rename", destination, [_action("x")])]
	client.downloading = true

	await assert_error(
		func(): client._on_HTTPRequest_completed(RESULT_SUCCESS, 200, {}, "")
	).is_push_error("Cannot rename download buffer for fake://rename")

	assert_int(probe.calls.size()).is_equal(0)
	assert_bool(not FileAccess.file_exists(destination)).is_true()
	assert_bool(FileAccess.file_exists(client.download_buffer_path)).is_true()
