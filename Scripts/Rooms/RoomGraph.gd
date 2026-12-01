extends RefCounted

# A neighbor callback allows the same algorithms to work with unlocked doors,
# static adjacency lists, or any other graph whose nodes use string IDs.
static func shortest_path(origin: String, destination: String, neighbors: Callable) -> Array[String]:
	var queue: Array[String] = [origin]
	var previous := {origin: ""}
	var head := 0
	while head < queue.size():
		var node := queue[head]
		head += 1
		if node == destination:
			var path: Array[String] = []
			while not node.is_empty():
				path.append(node)
				node = previous[node]
			path.reverse()
			return path
		for next: String in neighbors.call(node):
			if not previous.has(next):
				previous[next] = node
				queue.append(next)
	return []

static func reachable(origin: String, neighbors: Callable, allowed: Callable) -> Dictionary:
	var seen: Dictionary = {}
	_visit(origin, neighbors, allowed, seen)
	return seen

static func _visit(node: String, neighbors: Callable, allowed: Callable, seen: Dictionary) -> void:
	if seen.has(node) or not allowed.call(node):
		return
	seen[node] = true
	for next: String in neighbors.call(node):
		_visit(next, neighbors, allowed, seen)
