## Creates and pools instances of PackedScene-like objects.
##
## Pool keys map to Arrays of available instances, allowing repeated creation
## to reuse objects instead of instantiating them again.
extends Node

var pool := {}

func _ready():
	# Called every time the node is added to the scene.
	# Initialization here
	pass

## Returns one pooled or newly instantiated object.
##
## Reuses and removes the most recently pooled instance when available;
## otherwise calls `object.instantiate()`.
## [param object] PackedScene or compatible object used to create an instance.
## [return] The reused or newly instantiated object.
func new(object):
	if pool.has(object):
		var p: Variant = pool[object]
		if !p.is_empty():
			var x: Variant = p.back()
			p.pop_back()
			return x
	return object.instantiate()

## Creates or reuses instances in bulk.
##
## With `count = 0`, behaves like `new()`. Otherwise, pooled instances are
## consumed first and any remaining requested instances are instantiated.
## [param object] PackedScene or compatible object used to create instances.
## [param count] Number of instances requested; defaults to 0.
## [return] A single object for `count = 0`; otherwise an Array of instances,
## except for the early-return case below.
##
## Current edge case: the early `return` yields `null` only when `count > 0`
## and the pool size is greater than `count`; `count` pooled instances have
## already been removed.
func newnew(object, count = 0):
	if count == 0:
		if pool.has(object):
			var p: Variant = pool[object]
			if !p.is_empty():
				var x: Variant = p.back()
				p.pop_back()
				return x
		return object.instantiate()
	else:
		var a: Variant = []
		if pool.has(object):
			var p: Variant = pool[object]
			if p.size() > 0:
				if p.size() <= count:
					a = p
					pool[object] = []
					count -= p.size()
				else:
					for i in range(count):
						a.append(p.back())
						p.pop_back()
					return
		for i in range(count):
			a.append(object.instantiate())
		return a

## Adds an instance to a pool without removing it from the scene tree.
## [param x] Instance to retain.
## [param c] Pool key, normally the PackedScene used to create `x`.
func keep(x, c):
	if !pool.has(c):
		pool[c] = [x]
	else:
		pool[c].append(x)