extends RefCounted
## One local collection. Each table may use the full quantity independently.
## Free grants have stable identities, including when migrating a copied v2.
const Layout := preload("res://scripts/construction/layout.gd")
const SCHEMA := 1
const KIT := "M1-PC"
const EXPANSION := "PP05-Free"

var owned := Layout.stock(false)
var _expanded := false

func claimed() -> bool:
	return _expanded

func claim() -> bool:
	if _expanded:
		return false
	_expanded = true
	owned.assign(Layout.stock(true))
	return true

func snapshot() -> Dictionary:
	return {"schema":SCHEMA, "grants":[KIT,EXPANSION] if _expanded else [KIT], "owned":owned.duplicate()}

static func valid_stock(stock: Dictionary, expanded: bool) -> bool:
	var expected := Layout.stock(expanded)
	if stock.size() != expected.size():
		return false
	for code in expected:
		if not Layout.number(stock.get(code)) or stock[code] != expected[code]:
			return false
	return true

func restore(data: Dictionary) -> String:
	if not Layout.number(data.get("schema")):
		return "corrupt"
	if data.schema > SCHEMA:
		return "newer"
	if data.schema != SCHEMA or data.size() != 3 or not data.get("owned") is Dictionary \
			or not data.get("grants") is Array:
		return "corrupt"
	var expanded: bool = data.grants == [KIT,EXPANSION]
	if not expanded and data.grants != [KIT]:
		return "corrupt"
	if not valid_stock(data.owned,expanded):
		return "corrupt"
	# A stale reader must not revoke a grant already present in this profile.
	if expanded:
		claim()
	return ""
