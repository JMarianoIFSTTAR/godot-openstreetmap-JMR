## Serializes HTTP downloads through one `HTTPRequest` and invokes callbacks.
##
## Queue entries group a URL and destination with one or more callback actions.
## Downloaded data is first written to `user://http_download`.
extends HTTPRequest

var queue = []
var downloading = false

func _ready():
	request_completed.connect(_on_HTTPRequest_completed)

## Starts the next queued request when no download is active.
##
## Requests that fail to start are reported with `push_error` and discarded.
## A successfully started request remains at the front of the queue until its
## completion callback runs.
func process_queue():
	if !downloading:
		while !queue.is_empty():
			var request = queue.front()
			set_download_file("user://http_download")
			if request(request.url) == RESULT_SUCCESS:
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
## [param url] HTTP URL to request.
## [param file] Destination path for the downloaded data.
## [param object] Object on which to invoke the callback.
## [param method] Name of the callback method.
## [param args] Array of arguments passed with `callv`.
func download(url, file, object, method, args):
	var found = false
	for e in queue:
		if e.url == url && e.file == file:
			e.actions.append( { object=object, method = method, args = args } )
			found = true
	if !found:
		queue.append({url=url, file=file, object=object, actions = [ { object=object, method = method, args = args } ] })
	process_queue()

## Clears the entire queue and cancels the active request, if any.
##
## Callback actions belonging to cleared queue entries are discarded. The
## completion handler expects a nonempty queue, so a later completion can find
## no entry to process.
func cancel():
	queue.clear()
	if downloading:
		downloading = false
		cancel_request()

## Completes the active queue entry and starts the next request.
##
## The completed request is expected at the front of a nonempty queue. On a
## successful HTTP result, attempts `DirAccess.rename_absolute()` and invokes
## every registered action regardless of the rename result. On HTTP failure,
## reports an error and skips the actions. The completed entry is then removed.
## [param result] HTTPRequest result code.
## [param response_code] HTTP response code; currently unused.
## [param headers] Response headers; currently unused.
## [param body] Response body; unused because output is written to a file.
func _on_HTTPRequest_completed(result, response_code, headers, body):
	downloading = false
	var request = queue.front()
	if result == RESULT_SUCCESS:
		DirAccess.rename_absolute("user://http_download", request.file)
		print("Downloaded "+request.url)
		for a in request.actions:
			a.object.callv(a.method, a.args)
	else:
		push_error("HTTP request for "+request.url+" failed")
	queue.pop_front()
	process_queue()
