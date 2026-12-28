extends GdUnitTestSuite

## Deterministic tests for http.gd using an overridden transport and temporary files.

const RESULT_SUCCESS = 0
const RESULT_ERROR = 1


class CallbackProbe extends RefCounted:
	var calls = []
	var failures = []

	func record(value):
		calls.append(value)

	func record_failure(value, message):
		failures.append({value=value, message=message})


class FakeHTTP extends "res://addons/openstreetmap/global/http.gd":
	var requested_urls = []
	var request_results = []
	var retry_delays = []
	var pending_retry_serial = -1
	var cancel_count = 0

	func _request(url: String) -> Error:
		requested_urls.append(url)
		if request_results.is_empty():
			return OK
		return request_results.pop_front()

	func _cancel_request() -> void:
		cancel_count += 1

	func _start_retry_timer(delay: float, serial: int) -> void:
		retry_delays.append(delay)
		pending_retry_serial = serial

	func fire_retry() -> void:
		var serial = pending_retry_serial
		pending_retry_serial = -1
		_on_retry_timeout(serial)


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


func _entry(
	url: String, file: String, actions = null, failure_actions = null,
	max_attempts = 1, retry_delay = 0.0
) -> Dictionary:
	if actions == null:
		actions = []
	if failure_actions == null:
		failure_actions = []
	return {
		"url": url,
		"file": file,
		"object": probe,
		"actions": actions,
		"failure_actions": failure_actions,
		"attempt": 1,
		"max_attempts": max_attempts,
		"retry_delay": retry_delay,
	}


func _action(value) -> Dictionary:
	return {"object": probe, "method": "record", "args": [value]}


func _failure_action(value) -> Dictionary:
	return {"object": probe, "method": "record_failure", "args": [value]}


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
	client.download("https://fake/one", first, probe, "record", ["a"])
	client.download("https://fake/one", first, probe, "record", ["b"])
	client.download("https://fake/two", second, probe, "record", ["c"])

	assert_int(client.requested_urls.size()).is_equal(1)
	assert_bool(client.requested_urls[0] == "https://fake/one").is_true()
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
	assert_bool(client.requested_urls[1] == "https://fake/two").is_true()
	assert_int(client.queue.size()).is_equal(1)
	assert_bool(client.downloading).is_true()


func test_request_start_failure_discards_entry_and_continues() -> void:
	await _make_client()
	client.request_results = [RESULT_ERROR, RESULT_SUCCESS]
	client.queue = [
		_entry("https://fake/bad", temp_dir + "/bad.bin"),
		_entry("https://fake/good", temp_dir + "/good.bin"),
	]

	await assert_error(func(): client.process_queue()).is_push_error("Cannot download https://fake/bad (start error 1)")

	assert_int(client.requested_urls.size()).is_equal(2)
	assert_bool(client.requested_urls[0] == "https://fake/bad").is_true()
	assert_bool(client.requested_urls[1] == "https://fake/good").is_true()
	assert_int(client.queue.size()).is_equal(1)
	assert_bool(client.queue[0].url == "https://fake/good").is_true()
	assert_bool(client.downloading).is_true()


func test_http_failure_skips_callbacks_and_continues() -> void:
	await _make_client()
	client.queue = [
		_entry("https://fake/bad", temp_dir + "/bad.bin", [_action("bad")]),
		_entry("https://fake/good", temp_dir + "/good.bin"),
	]
	client.downloading = true

	await assert_error(
		func(): client._on_HTTPRequest_completed(RESULT_ERROR, 500, {}, "")
	).is_push_error("HTTP request for https://fake/bad failed (result 1, response 500)")

	assert_int(probe.calls.size()).is_equal(0)
	assert_int(client.requested_urls.size()).is_equal(1)
	assert_bool(client.requested_urls[0] == "https://fake/good").is_true()
	assert_int(client.queue.size()).is_equal(1)
	assert_bool(client.queue[0].url == "https://fake/good").is_true()


func test_cancel_then_late_completion_is_safe() -> void:
	await _make_client()
	client.download("https://fake/active", temp_dir + "/active.bin", probe, "record", ["x"])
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
	client.queue = [_entry("https://fake/missing", destination, [_action("x")])]
	client.downloading = true

	await assert_error(
		func(): client._on_HTTPRequest_completed(RESULT_SUCCESS, 200, {}, "")
	).is_push_error("Invalid download buffer for https://fake/missing (missing, truncated, or unreadable)")

	assert_int(probe.calls.size()).is_equal(0)
	assert_bool(not FileAccess.file_exists(destination)).is_true()
	assert_int(client.queue.size()).is_equal(0)


func test_truncated_buffer_is_not_renamed_or_callback() -> void:
	await _make_client()
	_write_buffer("abc")
	var destination = temp_dir + "/truncated.bin"
	client.queue = [_entry("https://fake/truncated", destination, [_action("x")])]
	client.downloading = true
	var headers = {"Content-Length": "10"}

	await assert_error(
		func(): client._on_HTTPRequest_completed(RESULT_SUCCESS, 200, headers, "")
	).is_push_error("Invalid download buffer for https://fake/truncated (missing, truncated, or unreadable)")

	assert_int(probe.calls.size()).is_equal(0)
	assert_bool(not FileAccess.file_exists(destination)).is_true()
	assert_int(client.queue.size()).is_equal(0)


func test_native_headers_allow_complete_buffer() -> void:
	await _make_client()
	_write_buffer("payload")
	var destination = temp_dir + "/native.bin"
	client.queue = [_entry("https://fake/native", destination, [_action("x")])]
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
	client.queue = [_entry("https://fake/native-truncated", destination, [_action("x")])]
	client.downloading = true
	var headers = PackedStringArray(["content-length: 10"])

	await assert_error(
		func(): client._on_HTTPRequest_completed(RESULT_SUCCESS, 200, headers, "")
	).is_push_error("Invalid download buffer for https://fake/native-truncated (missing, truncated, or unreadable)")

	assert_int(probe.calls.size()).is_equal(0)
	assert_bool(not FileAccess.file_exists(destination)).is_true()
	assert_int(client.queue.size()).is_equal(0)


func test_rename_failure_skips_callbacks() -> void:
	await _make_client()
	_write_buffer("payload")
	var destination = temp_dir + "/missing-directory/output.bin"
	client.queue = [_entry("https://fake/rename", destination, [_action("x")], null, 3)]
	client.downloading = true

	await assert_error(
		func(): client._on_HTTPRequest_completed(RESULT_SUCCESS, 200, {}, "")
	).is_push_error("Cannot rename download buffer for https://fake/rename to " + destination + " (error 1)")

	assert_int(probe.calls.size()).is_equal(0)
	assert_bool(not FileAccess.file_exists(destination)).is_true()
	assert_bool(FileAccess.file_exists(client.download_buffer_path)).is_true()
	assert_int(client.retry_delays.size()).is_equal(0)


func test_non_https_download_is_rejected_before_queueing() -> void:
	await _make_client()
	var destination = temp_dir + "/insecure.bin"

	await assert_error(
		func(): client.download("http://example.com/osm", destination, probe, "record", ["x"])
	).is_push_error("Rejected non-HTTPS URL http://example.com/osm")

	assert_int(client.queue.size()).is_equal(0)
	assert_int(client.requested_urls.size()).is_equal(0)
	assert_int(probe.calls.size()).is_equal(0)
	assert_bool(client.downloading).is_false()
	assert_bool(not FileAccess.file_exists(destination)).is_true()


func test_non_https_queued_url_is_discarded_without_request() -> void:
	await _make_client()
	client.queue = [
		_entry("http://example.com/insecure", temp_dir + "/insecure.bin"),
		_entry("https://fake/good", temp_dir + "/good.bin"),
	]

	await assert_error(
		func(): client.process_queue()
	).is_push_error("Rejected non-HTTPS URL http://example.com/insecure")

	assert_int(client.requested_urls.size()).is_equal(1)
	assert_bool(client.requested_urls[0] == "https://fake/good").is_true()
	assert_int(client.queue.size()).is_equal(1)
	assert_bool(client.queue[0].url == "https://fake/good").is_true()
	assert_bool(client.downloading).is_true()


func test_tls_certificate_bundle_is_configured() -> void:
	var bundle_path := str(ProjectSettings.get_setting("network/tls/certificate_bundle_override", ""))
	assert_str(bundle_path).is_equal("res://ca-certificates.crt")
	assert_bool(FileAccess.file_exists(bundle_path)).is_true()
	var bundle := FileAccess.open(bundle_path, FileAccess.READ)
	assert_bool(bundle != null).is_true()
	if bundle != null:
		assert_int(bundle.get_length()).is_greater(0)
		bundle.close()


func test_redirects_are_disabled_to_prevent_insecure_downgrades() -> void:
	await _make_client()
	assert_int(client.max_redirects).is_equal(0)


func test_redirect_response_is_not_saved_or_callback() -> void:
	await _make_client()
	_write_buffer("redirect")
	var destination = temp_dir + "/redirect.bin"
	client.queue = [_entry("https://fake/redirect", destination, [_action("x")], null, 3)]
	client.downloading = true
	var headers = {"Location": "http://example.com/insecure"}

	await assert_error(
		func(): client._on_HTTPRequest_completed(RESULT_SUCCESS, 302, headers, "")
	).is_push_error("HTTP request for https://fake/redirect returned status 302")

	assert_int(probe.calls.size()).is_equal(0)
	assert_bool(not FileAccess.file_exists(destination)).is_true()
	assert_bool(FileAccess.file_exists(client.download_buffer_path)).is_true()
	assert_int(client.queue.size()).is_equal(0)
	assert_int(client.retry_delays.size()).is_equal(0)


func test_transient_start_and_http_failures_retry_then_succeed() -> void:
	await _make_client()
	var destination = temp_dir + "/retry.bin"
	client.request_results = [RESULT_ERROR, OK]
	client.download(
		"https://fake/retry", destination, probe, "record", ["ok"],
		"record_failure", ["failed"], 3, 0.25
	)

	assert_int(client.requested_urls.size()).is_equal(1)
	assert_bool(client.retry_pending).is_true()
	assert_bool(client.downloading).is_false()
	assert_int(client.queue.size()).is_equal(1)
	assert_int(client.retry_delays.size()).is_equal(1)
	assert_int(probe.failures.size()).is_equal(0)

	client.fire_retry()
	assert_int(client.requested_urls.size()).is_equal(2)
	assert_bool(client.downloading).is_true()
	assert_bool(client.retry_pending).is_false()
	assert_int(client.queue[0].attempt).is_equal(2)

	client._on_HTTPRequest_completed(RESULT_SUCCESS, 503, {}, "")
	assert_bool(client.retry_pending).is_true()
	assert_int(client.retry_delays.size()).is_equal(2)
	assert_int(probe.failures.size()).is_equal(0)

	client.fire_retry()
	assert_int(client.requested_urls.size()).is_equal(3)
	assert_int(client.queue[0].attempt).is_equal(3)
	_write_buffer("payload")
	client._on_HTTPRequest_completed(RESULT_SUCCESS, 200, {}, "")

	assert_int(probe.calls.size()).is_equal(1)
	assert_bool(probe.calls[0] == "ok").is_true()
	assert_int(probe.failures.size()).is_equal(0)
	assert_int(client.queue.size()).is_equal(0)
	assert_bool(_read_file(destination) == "payload").is_true()
	assert_float(client.retry_delays[0]).is_equal(0.25)
	assert_float(client.retry_delays[1]).is_equal(0.25)


func test_retry_exhaustion_notifies_failure_and_continues() -> void:
	await _make_client()
	var bad_destination = temp_dir + "/exhausted.bin"
	var good_destination = temp_dir + "/next.bin"
	client.download(
		"https://fake/exhausted", bad_destination, probe, "record", ["bad"],
		"record_failure", ["failed"], 2, 0.5
	)
	client.download("https://fake/next", good_destination, probe, "record", ["next"])
	client._on_HTTPRequest_completed(RESULT_ERROR, 0, {}, "")
	client.fire_retry()

	await assert_error(
		func(): client._on_HTTPRequest_completed(RESULT_ERROR, 0, {}, "")
	).is_push_error("HTTP request for https://fake/exhausted failed (result 1, response 0)")

	assert_int(probe.failures.size()).is_equal(1)
	assert_bool(probe.failures[0].value == "failed").is_true()
	assert_bool(probe.failures[0].message.contains("https://fake/exhausted")).is_true()
	assert_int(probe.calls.size()).is_equal(0)
	assert_int(client.requested_urls.size()).is_equal(3)
	assert_bool(client.requested_urls[2] == "https://fake/next").is_true()
	assert_int(client.queue.size()).is_equal(1)
	assert_bool(client.queue[0].url == "https://fake/next").is_true()
	assert_bool(client.retry_pending).is_false()


func test_permanent_http_status_does_not_retry() -> void:
	await _make_client()
	var destination = temp_dir + "/missing.bin"
	client.download(
		"https://fake/missing", destination, probe, "record", ["bad"],
		"record_failure", ["failed"], 3, 0.25
	)

	await assert_error(
		func(): client._on_HTTPRequest_completed(RESULT_SUCCESS, 404, {}, "")
	).is_push_error("HTTP request for https://fake/missing returned status 404")

	assert_int(client.requested_urls.size()).is_equal(1)
	assert_int(client.retry_delays.size()).is_equal(0)
	assert_int(probe.failures.size()).is_equal(1)
	assert_int(probe.calls.size()).is_equal(0)
	assert_int(client.queue.size()).is_equal(0)


func test_cancel_invalidates_pending_retry() -> void:
	await _make_client()
	client.download(
		"https://fake/cancel-retry", temp_dir + "/cancel-retry.bin",
		probe, "record", ["bad"], "record_failure", ["failed"], 3, 0.25
	)
	client._on_HTTPRequest_completed(RESULT_ERROR, 0, {}, "")
	var serial = client.pending_retry_serial
	client.cancel()
	client._on_retry_timeout(serial)

	assert_int(client.requested_urls.size()).is_equal(1)
	assert_int(client.queue.size()).is_equal(0)
	assert_int(probe.failures.size()).is_equal(0)
	assert_bool(client.retry_pending).is_false()
	assert_bool(client.downloading).is_false()


func test_truncated_buffer_is_retried_before_success_callback() -> void:
	await _make_client()
	var destination = temp_dir + "/retry-buffer.bin"
	client.download(
		"https://fake/retry-buffer", destination, probe, "record", ["ok"],
		"record_failure", ["failed"], 2, 0.25
	)
	_write_buffer("abc")
	client._on_HTTPRequest_completed(RESULT_SUCCESS, 200, {"Content-Length": "10"}, "")

	assert_bool(client.retry_pending).is_true()
	assert_int(probe.calls.size()).is_equal(0)
	assert_int(probe.failures.size()).is_equal(0)
	assert_bool(not FileAccess.file_exists(destination)).is_true()

	client.fire_retry()
	_write_buffer("payload")
	client._on_HTTPRequest_completed(RESULT_SUCCESS, 200, {"Content-Length": "7"}, "")

	assert_int(probe.calls.size()).is_equal(1)
	assert_bool(probe.calls[0] == "ok").is_true()
	assert_int(probe.failures.size()).is_equal(0)
	assert_bool(_read_file(destination) == "payload").is_true()
	assert_int(client.queue.size()).is_equal(0)


func test_non_https_failure_callback_is_not_queued_or_retried() -> void:
	await _make_client()
	var destination = temp_dir + "/insecure-failure.bin"

	await assert_error(
		func(): client.download(
			"http://example.com/osm", destination, probe, "record", ["bad"],
			"record_failure", ["failed"], 3, 0.25
		)
	).is_push_error("Rejected non-HTTPS URL http://example.com/osm")

	assert_int(probe.failures.size()).is_equal(1)
	assert_bool(probe.failures[0].value == "failed").is_true()
	assert_int(probe.calls.size()).is_equal(0)
	assert_int(client.queue.size()).is_equal(0)
	assert_int(client.requested_urls.size()).is_equal(0)
	assert_int(client.retry_delays.size()).is_equal(0)
