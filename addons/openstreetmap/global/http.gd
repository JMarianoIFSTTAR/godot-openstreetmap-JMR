## Serializes HTTP downloads through one `HTTPRequest` and invokes callbacks.
##
## Queue entries group a URL and destination with one or more callback actions.
## Downloaded data is first written to `download_buffer_path` (by default
## `user://http_download`).
extends HTTPRequest

var queue := []
var downloading := false
var download_buffer_path := "user://http_download"

func _ready():
	max_redirects = 0
	request_completed.connect(_on_HTTPRequest_completed)


func _request(url: String) -> Error:
	return request(url)


func _cancel_request() -> void:
	cancel_request()


static func _is_https_url(url: String) -> bool:
	return url.to_lower().begins_with("https://")


## Starts the next queued request when no download is active.
##
## Requests that fail validation or fail to start are reported with `push_error`
## and discarded.
## A successfully started request remains at the front of the queue until its
## completion callback runs.
func process_queue():
	if !downloading:
		while !queue.is_empty():
			var request := queue.front()
			if not _is_https_url(request.url):
				push_error("Rejected non-HTTPS URL " + request.url)
				queue.pop_front()
				continue
			set_download_file(download_buffer_path)
			if _request(request.url) == RESULT_SUCCESS:
				downloading = true
				print("Downloading "+request.file+" from "+request.url)
				break
			else:
				push_error("Cannot download "+request.url)
				queue.pop_front()

## Queues a download and registers a callback action.
##
## Entries with the same URL and destination are coalesced; additional actions
## are appended to the existing entry. After a successful download, each action
## is invoked as `object.callv(method, args)`.
## [param url] HTTPS URL to request.
## [param file] Destination path for the downloaded data.
## [param object] Object on which to invoke the callback.
## [param method] Name of the callback method.
## [param args] Array of arguments passed with `callv`.
## Traceability: HTTP-QUEUE.
func download(url, file, object, method, args):
	if not _is_https_url(url):
		push_error("Rejected non-HTTPS URL " + url)
		return
	var found := false
	for e in queue:
		if e.url == url && e.file == file:
			e.actions.append( { object=object, method = method, args = args } )
			found = true
	if !found:
		queue.append({url=url, file=file, object=object, actions = [ { object=object, method = method, args = args } ] })
	process_queue()

## Clears the entire queue and cancels the active request, if any.
##
## Callback actions belonging to cleared queue entries are discarded. A late
## completion is ignored when cancellation has already emptied the queue.
func cancel():
	queue.clear()
	if downloading:
		downloading = false
		_cancel_request()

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
## HTTP, buffer and rename failures skip the actions. The completed entry is
## then removed, unless the queue was already empty.
## [param result] HTTPRequest result code.
## [param response_code] HTTP response code; non-2xx responses are rejected.
## [param headers] Response headers; Content-Length is used for validation.
## [param body] Response body; unused because output is written to a file.
func _on_HTTPRequest_completed(result, response_code, headers, body):
	downloading = false
	if queue.is_empty():
		return
	var request := queue.front()
	if result == RESULT_SUCCESS && (response_code < 200 || response_code >= 300):
		push_error("HTTP request for " + request.url + " returned status " + str(response_code))
	elif result == RESULT_SUCCESS:
		if not _buffer_is_complete(headers):
			push_error("Invalid download buffer for " + request.url)
		else:
			var rename_result := DirAccess.rename_absolute(download_buffer_path, request.file)
			if rename_result != OK:
				push_error("Cannot rename download buffer for " + request.url)
			else:
				print("Downloaded " + request.url)
				for a in request.actions:
					a.object.callv(a.method, a.args)
	else:
		push_error("HTTP request for " + request.url + " failed")
	queue.pop_front()
	process_queue()
