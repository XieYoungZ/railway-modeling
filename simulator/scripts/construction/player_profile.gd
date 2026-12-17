extends RefCounted
## One local collection. Each table may use the full quantity independently.
## Free grants have stable identities, including when migrating a copied v2.
const Layout := preload("res://scripts/construction/layout.gd")
const SCHEMA := 1
const KIT := "M1-PC"
const EXPANSION := "PP05-Free"

var owned := {}
var _expanded := false

# Legacy workshop sessions always started with a kit. A new player entering
# from the home screen may play creative mode before opening their first box.
func _init(with_kit := true) -> void:
	if with_kit:
		claim_kit()

func has_kit() -> bool:
	return not owned.is_empty()

func claim_kit() -> bool:
	if has_kit():
		return false
	owned.assign(Layout.stock(false))
	return true

func claimed() -> bool:
	return _expanded

func claim() -> bool:
	if _expanded or not has_kit():
		return false
	_expanded = true
	owned.assign(Layout.stock(true))
	return true

func snapshot() -> Dictionary:
	var grants := [KIT] if has_kit() else []
	if _expanded:
		grants.append(EXPANSION)
	return {"schema":SCHEMA, "grants":grants, "owned":owned.duplicate()}

static func valid_stock(stock: Dictionary, expanded: bool) -> bool:
	var expected := Layout.stock(expanded)
	if stock.size() != expected.size():
		return false
	for code in expected:
		if not Layout.number(stock.get(code)) or stock[code] != expected[code]:
			return false
	return true

# Merge only validated grants. An older reader cannot revoke a later grant.
func restore(data: Dictionary) -> String:
	if not Layout.number(data.get("schema")):
		return "corrupt"
	if data.schema > SCHEMA:
		return "newer"
	if data.schema != SCHEMA or data.size() != 3 or not data.get("owned") is Dictionary \
			or not data.get("grants") is Array:
		return "corrupt"
	if data.grants.is_empty():
		return "" if data.owned.is_empty() else "corrupt"
	var expanded: bool = data.grants == [KIT,EXPANSION]
	if not expanded and data.grants != [KIT]:
		return "corrupt"
	if not valid_stock(data.owned,expanded):
		return "corrupt"
	claim_kit()
	if expanded:
		claim()
	return ""
