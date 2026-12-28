## Serializes HTTP downloads through one `HTTPRequest` and invokes callbacks.
##
## Queue entries group a URL and destination with one or more callback actions.
## Downloaded data is first written to `download_buffer_path` (by default
## `user://http_download`). Transient failures can be retried with a bounded
## delay, and terminal failures invoke the registered failure actions.
extends HTTPRequest

var queue := []
var downloading := false
var retry_pending := false
var download_buffer_path := "user://http_download"
var _retry_serial := 0

func _ready():
	max_redirects = 0
	request_completed.connect(_on_HTTPRequest_completed)


func _request(url: String) -> Error:
	return request(url)


func _cancel_request() -> void:
	cancel_request()


static func _is_https_url(url: String) -> bool:
	return url.to_lower().begins_with("https://")


static func _is_retryable_status(response_code: int) -> bool:
	return response_code == 408 or response_code == 429 or response_code >= 500


## Starts the next queued request when no download or retry delay is active.
##
## Requests that fail validation or fail to start are reported with `push_error`
## and discarded after their retry policy is exhausted. A successfully started
## request remains at the front of the queue until its completion callback runs.
func process_queue() -> void:
	if downloading or retry_pending:
		return
	while !queue.is_empty():
		var request: Dictionary = queue.front()
		if not _is_https_url(request.url):
			var message: String = "Rejected non-HTTPS URL " + request.url
			queue.pop_front()
			push_error(message)
			_notify_failure(request, message)
			continue
		set_download_file(download_buffer_path)
		var start_result: Error = _request(request.url)
		if start_result == RESULT_SUCCESS:
			downloading = true
			print("Downloading "+request.file+" from "+request.url)
			break
		var message: String = "Cannot download " + request.url + " (start error " + str(start_result) + ")"
		if _retry_or_report(request, message, true):
			break
		queue.pop_front()
		_notify_failure(request, message)


func _make_entry(
	url, file, object, method, args, failure_method, failure_args, max_attempts, retry_delay
) -> Dictionary:
	var failure_actions := []
	if failure_method != "":
		failure_actions.append({object=object, method=failure_method, args=failure_args})
	return {
		url=url,
		file=file,
		object=object,
		actions=[{object=object, method=method, args=args}],
		failure_actions=failure_actions,
		attempt=1,
		max_attempts=maxi(1, int(max_attempts)),
		retry_delay=maxf(0.0, float(retry_delay)),
	}


## Queues a download and registers success and optional failure callback actions.
##
## Entries with the same URL and destination are coalesced; additional actions
## are appended to the existing entry, whose retry policy is retained. After a
## successful download, each action is invoked as `object.callv(method, args)`.
## Failure actions receive the error message as one final additional argument.
## [param url] HTTPS URL to request.
## [param file] Destination path for the downloaded data.
## [param object] Object on which to invoke the callbacks.
## [param method] Name of the success callback method.
## [param args] Array of arguments passed with `callv`.
## [param failure_method] Optional terminal failure callback method.
## [param failure_args] Arguments preceding the failure message.
## [param max_attempts] Maximum total number of request attempts, at least one.
## [param retry_delay] Delay in seconds between attempts.
## Traceability: HTTP-QUEUE.
func download(
	url, file, object, method, args, failure_method = "",
	failure_args = [], max_attempts = 1, retry_delay = 1.0
) -> void:
	var entry := _make_entry(url, file, object, method, args, failure_method, failure_args, max_attempts, retry_delay)
	if not _is_https_url(url):
		var message: String = "Rejected non-HTTPS URL " + url
		push_error(message)
		_notify_failure(entry, message)
		return
	var found := false
	for e in queue:
		if e.url == url && e.file == file:
			e.actions.append({object=object, method=method, args=args})
			if not e.has("failure_actions"):
				e.failure_actions = []
			if failure_method != "":
				e.failure_actions.append({object=object, method=failure_method, args=failure_args})
			found = true
	if !found:
		queue.append(entry)
	process_queue()


## Clears the entire queue, invalidates pending retries, and cancels the active
## request if any. Callback actions belonging to cleared entries are discarded.
func cancel() -> void:
	_retry_serial += 1
	retry_pending = false
	queue.clear()
	if downloading:
		downloading = false
		_cancel_request()


func _start_retry_timer(delay: float, serial: int) -> void:
	get_tree().create_timer(delay).timeout.connect(_on_retry_timeout.bind(serial))


func _schedule_retry(request: Dictionary, message: String) -> void:
	retry_pending = true
	_retry_serial += 1
	var serial := _retry_serial
	var next_attempt := int(request.get("attempt", 1)) + 1
	var delay := float(request.get("retry_delay", 1.0))
	push_warning(
		message + "; retrying attempt " + str(next_attempt) + "/"
		+ str(request.get("max_attempts", 1)) + " in " + str(delay) + " s"
	)
	_start_retry_timer(delay, serial)


func _on_retry_timeout(serial: int) -> void:
	if serial != _retry_serial or not retry_pending or queue.is_empty():
		return
	retry_pending = false
	var request: Dictionary = queue.front()
	request.attempt = int(request.get("attempt", 1)) + 1
	process_queue()


func _retry_or_report(request: Dictionary, message: String, retryable: bool) -> bool:
	if retryable and int(request.get("attempt", 1)) < int(request.get("max_attempts", 1)):
		_schedule_retry(request, message)
		return true
	push_error(message)
	return false


func _notify_failure(request: Dictionary, message: String) -> void:
	for action in request.get("failure_actions", []):
		var callback_args: Array = action.args.duplicate()
		callback_args.append(message)
		action.object.callv(action.method, callback_args)


## Returns whether the temporary buffer exists and matches Content-Length when
## that header is supplied. This detects missing and truncated downloads before
## they can replace a destination file. Headers may be a Dictionary or the
## PackedStringArray supplied by HTTPRequest.request_completed.
func _buffer_is_complete(headers) -> bool:
	if !FileAccess.file_exists(download_buffer_path):
		return false
	var normalized_headers: Dictionary = {}
	if typeof(headers) == TYPE_DICTIONARY:
		normalized_headers = headers
	else:
		for header in headers:
			var parts := str(header).split(":", true, 1)
			if parts.size() == 2:
				normalized_headers[parts[0].strip_edges()] = parts[1].strip_edges()
	for key in normalized_headers:
		if str(key).to_lower() == "content-length":
			var file := FileAccess.open(download_buffer_path, FileAccess.READ)
			if file == null:
				return false
			var actual_size := file.get_length()
			file.close()
			return actual_size == int(normalized_headers[key])
	return true


## Completes the active queue entry and starts the next request.
##
## Completions received with an empty queue are ignored. On a successful 2xx HTTP
## result, the buffer is validated and renamed before any callback is invoked.
## Transient HTTP, transport, and buffer failures retain the entry for retry.
## Terminal failures skip success actions, invoke failure actions, and remove
## the completed entry before the next request starts.
## [param result] HTTPRequest result code.
## [param response_code] HTTP response code; non-2xx responses are rejected.
## [param headers] Response headers; Content-Length is used for validation.
## [param body] Response body; unused because output is written to a file.
func _on_HTTPRequest_completed(result, response_code, headers, body):
	downloading = false
	if queue.is_empty():
		return
	var request: Dictionary = queue.front()
	var failure_message := ""
	var retryable := false
	if result == RESULT_SUCCESS && (response_code < 200 || response_code >= 300):
		failure_message = "HTTP request for " + request.url + " returned status " + str(response_code)
		retryable = _is_retryable_status(response_code)
	elif result == RESULT_SUCCESS:
		if not _buffer_is_complete(headers):
			failure_message = "Invalid download buffer for " + request.url + " (missing, truncated, or unreadable)"
			retryable = true
		else:
			var rename_result := DirAccess.rename_absolute(download_buffer_path, request.file)
			if rename_result != OK:
				failure_message = (
					"Cannot rename download buffer for " + request.url + " to " + request.file
					+ " (error " + str(rename_result) + ")"
				)
			else:
				print("Downloaded " + request.url)
				for a in request.actions:
					a.object.callv(a.method, a.args)
				queue.pop_front()
				process_queue()
				return
	else:
		failure_message = (
			"HTTP request for " + request.url + " failed (result " + str(result)
			+ ", response " + str(response_code) + ")"
		)
		retryable = true
	if _retry_or_report(request, failure_message, retryable):
		return
	queue.pop_front()
	_notify_failure(request, failure_message)
	process_queue()
