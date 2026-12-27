## Executes queued method calls sequentially on a single worker thread.
##
## Actions are added with `run()` and drained in FIFO order by `execute()`.
## A mutex protects the queue and worker lifecycle state.
extends Node

var thread = Thread.new()
var mutex = Mutex.new()
var finished

var queue = []

func _ready():
	pass

## Queues one method call for execution on the worker thread.
##
## The action is invoked as `object.call(method, data)`, so `data` is passed as
## a single argument. If the previous worker has finished, it is joined before
## the queue is restarted.
## [param object] Object whose method will be called.
## [param method] Name of the method to call.
## [param data] Single argument passed to the method.
func run(object, method, data):
	mutex.lock()
	if finished:
		thread.wait_to_finish()
	queue.append({ object = object, method = method, data = data})
	if !thread.is_active():
		finished = false
		thread.start(execute)
	mutex.unlock()

## Drains the action queue in FIFO order until it is empty.
##
## Each action is invoked on the worker thread. When the queue is empty, marks
## the worker as finished and returns.
## [param data] Reserved parameter; currently unused.
func execute(data):
	while true:
		mutex.lock()
		if queue.is_empty():
			finished = true
			mutex.unlock()
			return
		var action = queue.front()
		queue.pop_front()
		mutex.unlock()
		#print("Running "+action.method+" on "+str(action.object))
		action.object.call(action.method, action.data)

