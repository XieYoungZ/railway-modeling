extends RefCounted
## One fixed origin. Grid y follows world z, and every joint is a full shared edge.
const SIZE := Vector2(242,132)
const MAX_COUNT := 16
const ORIGIN := {Vector2i.ZERO:true}
const NEIGHBORS := [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]

static func rect(cell: Vector2i) -> Rect2:
	return Rect2((Vector2(cell)-Vector2(0.5,0.5))*SIZE,SIZE)

static func bounds(grid: Dictionary) -> Rect2:
	var area := rect(Vector2i.ZERO)
	for cell in grid:
		area = area.merge(rect(cell))
	return area

static func _connected(grid: Dictionary) -> bool:
	if not grid.has(Vector2i.ZERO):
		return false
	var seen := ORIGIN.duplicate()
	var pending: Array[Vector2i] = [Vector2i.ZERO]
	while not pending.is_empty():
		var cell: Vector2i = pending.pop_back()
		for direction: Vector2i in NEIGHBORS:
			var next := cell+direction
			if grid.has(next) and not seen.has(next):
				seen[next] = true
				pending.append(next)
	return seen.size() == grid.size()

static func cells(layout: Dictionary) -> Dictionary:
	if not layout.has("boards"):
		return ORIGIN.duplicate()
	var data: Variant = layout.boards
	if not data is Array or data.size()<2 or data.size()>MAX_COUNT:
		return {}
	var grid := {}
	for pair in data:
		if not pair is Array or pair.size()!=2:
			return {}
		# JSON numbers can be floats. Reject fractions and outliers before casting.
		for n in pair:
			if not (n is int or n is float) or not is_finite(n) or absf(n)>=MAX_COUNT or floorf(n)!=n:
				return {}
		var cell := Vector2i(pair[0],pair[1])
		if grid.has(cell):
			return {}
		grid[cell] = true
	return grid if _connected(grid) else {}

# Mutate only after validation. Keep legacy single-board layouts byte-compatible.
static func change(layout: Dictionary, cell: Vector2i, adding: bool) -> String:
	var grid := cells(layout)
	if grid.is_empty() or grid.has(cell)==adding:
		return "board_target"
	if adding:
		if grid.size()>=MAX_COUNT:
			return "board_limit"
		grid[cell] = true
	else:
		if cell==Vector2i.ZERO:
			return "board_origin"
		grid.erase(cell)
	if not _connected(grid):
		return "board_detached"
	if grid.size()==1:
		layout.erase("boards")
	else:
		var data := []
		for point: Vector2i in grid:
			data.append([point.x,point.y])
		layout["boards"] = data
	return ""

# Search only the grid cells touched by this footprint. Its bounding box can
# cover a missing corner even when the actual rotated or curved shape does not.
static func gaps(grid: Dictionary, area: Rect2, tolerance: float) -> Array[Rect2]:
	var holes: Array[Rect2] = []
	var first := Vector2i(((area.position+SIZE/2)/SIZE).floor())
	var last := Vector2i(((area.end+SIZE/2)/SIZE).floor())
	for x in range(first.x,last.x+1):
		for z in range(first.y,last.y+1):
			var cell := Vector2i(x,z)
			if not grid.has(cell):
				var hole := rect(cell).grow(-tolerance)
				if hole.intersects(area):
					holes.append(hole)
	return holes
