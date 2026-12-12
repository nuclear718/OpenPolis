extends SceneTree

const Content := preload("res://game/core/content.gd")
const Trade := preload("res://game/core/trade.gd")
const Deliveries := preload("res://game/core/deliveries.gd")

var failures := 0
var checks := 0


func _initialize() -> void:
	var data := Content.load_all()
	if data.is_empty():
		quit(1)
		return
	_reject(data, ["id"], "market", "duplicate shop")
	_reject(data, ["accent"], "blue", ".accent")
	_reject(data, ["items", 0, "id"], "grip", "exclusively")
	_reject(data, ["items", 0, "stock"], 2, "exactly one", "garage")
	_reject(data, ["items", 0, "starter"], true, "exactly one", "garage")
	_reject(data, ["items", 0, "id"], "bogus", "exclusively", "garage")
	_reject(data, ["cell"], [0, 4], ".cell")
	_reject(data, ["corner"], 1.5, ".corner")
	_reject(data, ["name", "zh_TW"], "", ".name.zh_TW")
	_reject(data, ["items"], [], ".items")
	_reject(data, ["items", 0], null, ".items[0]")
	_reject(data, ["items", 0, "id"], "brew", "duplicate item")
	_reject(data, ["items", 0, "buy"], -1, ".buy")
	_reject(data, ["items", 0, "sell"], data.shops[0].items[0].buy, ".sell")
	_reject(data, ["items", 0, "stock"], 2.5, ".stock")
	_reject(data, ["items", 0, "starter"], 3, ".starter")
	_reject(data, ["items", 1, "name", "ja"], "", ".name.ja")
	_reject(data, ["items", 1, "name", "en"], "Tea", "conflicting names")
	var collision := data.duplicate(true)
	collision.shops[0].cell = collision.shops[1].cell
	collision.shops[0].corner = collision.shops[1].corner
	_check(Content.validate(collision).contains("already occupied"), "one shop per building")

	var wallet := Deliveries.new()
	wallet.setup(data.quests)
	var trade := Trade.new()
	trade.setup(data.shops, wallet)
	var fresh := trade.items("cafe")
	_check(wallet.balance == 0 and fresh[0].owned == 1, "start with goods, not cash")
	_check(trade.exchange("cafe", "brew", true) == "money", "insufficient cash")
	_check(trade.exchange("cafe", "brew", false) == "missing", "empty backpack slot")
	_check(trade.exchange("cafe", "wax", true) == "invalid", "shop does not carry item")
	_check(trade.exchange("unknown", "brew", false) == "invalid", "unknown shop")
	_check(wallet.balance == 0 and trade.items("cafe") == fresh, "failed trades change nothing")
	_check(trade.exchange("cafe", "mug", false) == "sold", "sell starter mug")
	_check(wallet.balance == 14 and trade.items("cafe")[0].stock == 4, "shop now holds mug")
	_check(trade.exchange("cafe", "mug", false) == "missing", "no double sale")
	_check(trade.exchange("market", "beans", true) == "bought" and wallet.balance == 0,
		"can spend the exact balance")
	_check(trade.items("cafe")[2].owned == 1 and trade.items("market")[1].owned == 1,
		"the same beans travel between shops")
	_check(trade.exchange("cafe", "beans", false) == "sold" and wallet.balance == 19,
		"selling beans uses the destination price")
	_check(trade.items("market")[1].stock == 4 and trade.items("cafe")[2].stock == 3,
		"each shop keeps its own stock")
	_check(trade.exchange("records", "vinyl", true) == "bought" and wallet.balance == 3,
		"buy vinyl at Pier Records")
	_check(trade.exchange("bar", "vinyl", false) == "sold" and wallet.balance == 27,
		"Dusk Bar buys vinyl at a premium")
	_check(trade.exchange("bar", "lime", true) == "bought" and wallet.balance == 19,
		"spend the margin at the bar")

	_check(wallet.accept("first_brew"), "accept delivery after trading")
	wallet.check(wallet.target)
	_check(wallet.balance == 139, "deliveries and trade share a wallet")
	var quote := trade.items("workshop")
	quote[1].buy = 0
	for i in 4:
		_check(trade.exchange("workshop", "towel", true) == "bought", "buy from workshop")
	_check(wallet.balance == 99, "changing a UI snapshot cannot set prices")
	_check(trade.exchange("workshop", "towel", true) == "empty" and wallet.balance == 99,
		"sold-out listing cannot mint goods or take money")
	_check(trade.exchange("workshop", "towel", false) == "sold" and wallet.balance == 105,
		"sale replenishes an empty listing")
	_check(trade.items("workshop")[1].stock == 1 and trade.items("market")[2].owned == 3,
		"one unit moves per sale")
	trade.setup(data.shops, wallet)
	_check(trade.items("cafe") == fresh and trade.items("workshop")[1].stock == 4,
		"fresh session restores stock and starters without mutating the catalogue")
	wallet.free()
	print("Trade: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _reject(data: Dictionary, path: Array, value: Variant, field: String, store := "cafe") -> void:
	var copy := data.duplicate(true)
	var parent: Variant = copy.shops.filter(func(shop): return shop.id == store).front()
	for key in path.slice(0, -1):
		parent = parent[key]
	parent[path.back()] = value
	var issue := Content.validate(copy)
	_check(issue.begins_with("shops.json") and issue.contains(field), str(path) + " got " + issue)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)
