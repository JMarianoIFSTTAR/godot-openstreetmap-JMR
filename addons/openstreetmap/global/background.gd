## Executes pure callable actions sequentially on one worker thread.
##
## Actions must not access the active SceneTree. An optional completion
## callable is invoked with `call_deferred()` on the main thread.
## A mutex protects the queue and worker lifecycle state.
extends Node

var thread := Thread.new()
var mutex := Mutex.new()
var finished: Variant

var queue := []

func _ready():
	pass

## Joins the worker before the autoload is destroyed.
func _exit_tree() -> void:
	if finished == true || thread.is_alive():
		thread.wait_to_finish()

## Queues a pure callable action for execution on the worker thread.
##
## The optional completion callable receives the action's return value through
## `call_deferred()`, so it runs on the main thread. If the previous worker has
## finished, it is joined before the queue is restarted.
## [param action] Pure callable to execute on the worker thread.
## [param callback] Optional callable invoked with the action result.
func run(action: Callable, callback: Callable = Callable()) -> void:
	mutex.lock()
	if finished:
		thread.wait_to_finish()
	queue.append({ action = action, callback = callback })
	if !thread.is_alive():
		finished = false
		thread.start(execute)
	mutex.unlock()

## Drains the action queue in FIFO order until it is empty.
##
## Each pure action is invoked on the worker thread. Completion callables are
## deferred to the main thread. When the queue is empty, marks the worker as
## finished and returns.
func execute() -> void:
	while true:
		mutex.lock()
		if queue.is_empty():
			finished = true
			mutex.unlock()
			return
		var action := queue.front()
		queue.pop_front()
		mutex.unlock()
		var result: Variant = action.action.call()
		if action.callback.is_valid():
			action.callback.call_deferred(result)

