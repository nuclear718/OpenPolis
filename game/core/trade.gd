extends RefCounted
## One backpack for the session. Each shop keeps its own prices and inventory.

var _wallet: Node
var _stores := {}
var _bag := {}


func setup(profiles: Array, deliveries: Node) -> void:
	_wallet = deliveries
	_stores.clear()
	_bag.clear()
	for profile in profiles:
		var listings := {}
		for item in profile.items:
			listings[item.id] = {
				"id": item.id, "name": item.name,
				"buy": int(item.buy), "sell": int(item.sell), "stock": int(item.stock)
			}
			if item.get("starter", false):
				_bag[item.id] = 1
		_stores[profile.id] = listings


func items(shop_id: String) -> Array:
	var rows := []
	for item: Dictionary in _stores.get(shop_id, {}).values():
		var row := item.duplicate(true)
		row.owned = _bag.get(item.id, 0)
		rows.append(row)
	return rows


# The caller checks proximity and damage. Only the local listings determine price.
func exchange(shop_id: String, item_id: String, buying: bool) -> String:
	var item: Dictionary = _stores.get(shop_id, {}).get(item_id, {})
	if item.is_empty():
		return "invalid"
	var owned: int = _bag.get(item_id, 0)
	if buying:
		if item.stock == 0:
			return "empty"
		if _wallet.balance < item.buy:
			return "money"
		_wallet.balance -= item.buy
		item.stock -= 1
		_bag[item_id] = owned + 1
		return "bought"
	if owned == 0:
		return "missing"
	_wallet.balance += item.sell
	item.stock += 1
	_bag[item_id] = owned - 1
	return "sold"
