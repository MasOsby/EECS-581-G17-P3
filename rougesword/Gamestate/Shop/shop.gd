extends Control
class_name Shop
## The shop node. Every visit stocks POTIONS_PER_ROLL random potions (no repeats)
## from `potion_pool` and RELICS_PER_ROLL random relics the player doesn't own yet.
## The whole shop can be rerolled for gold: BASE_REROLL_COST, +1 per paid reroll.
## Relics can discount rerolls or grant free ones (see GameState).
##
## The inventory shown here is a view of GameState.player_inventory, the same
## one the combat HUD shows. Buying a potion with a full inventory waits for the
## player to discard (or drink) something, then completes the purchase.

const POTIONS_PER_ROLL := 3
const RELICS_PER_ROLL := 3
const BASE_REROLL_COST := 3

@export var sell_item: PackedScene
@export var potion_container: Container
@export var relic_container: Container
## Every potion the shop can sell. Add more ItemData here as they are made.
@export var potion_pool: Array[ItemData] = []
@export var exit_button: BaseButton
@export var reroll_button: Button

@onready var inventory: Inventory = $InventoryWindow
# Player Gold
@onready var gold: Label = $gold_icon/player_gold
#Panel with Description Label
@onready var description_panel: PanelContainer = $DescriptionPanel
@onready var description_label: Label = $DescriptionPanel/Label
@onready var notice: Label = $Notice

#Or idle prompt
var idle_prompt: String = "Hover over an item to see its effect."

var _rng := RandomNumberGenerator.new()
var _paid_rerolls: int = 0
var _free_rerolls_used: int = 0
var _entries: Array[SellItem] = []
var _pending: SellItem = null     # potion waiting on a free inventory slot
var _notice_tween: Tween

func _ready() -> void:
	_rng.randomize()
	notice.modulate.a = 0.0

	# Potions can be drunk (health only) or discarded while shopping.
	inventory.use_filter = _can_use_item
	inventory.discard_allowed = true
	inventory.use_requested.connect(_on_use_requested)

	GameState.gold_changed.connect(_on_gold_changed)
	GameState.inventory_changed.connect(_on_inventory_changed)
	GameState.relics_changed.connect(_update_reroll_button)
	if exit_button:
		exit_button.pressed.connect(_on_exit_button_pressed)
	if reroll_button:
		reroll_button.pressed.connect(_on_reroll_pressed)

	_roll_stock()
	_on_gold_changed(GameState.player_gold)
	_show_idle_prompt()
	CompendiumButton.attach(self, Vector2(606, 440))   # bottom-right corner, free of the gold readout

# Stock

## Replaces everything on the shelves with a fresh random selection.
func _roll_stock() -> void:
	_clear_pending()
	for entry in _entries:
		entry.get_parent().remove_child(entry)
		entry.queue_free()
	_entries.clear()
	for child in relic_container.get_children():   # the "own everything" note
		child.queue_free()

	for data in _pick(potion_pool, POTIONS_PER_ROLL):
		var entry := _add_entry(potion_container)
		entry.setup_item(data as ItemData)

	var available: Array = []
	for relic in RelicData.all():
		if not GameState.has_relic(relic):
			available.append(relic)
	if available.is_empty():
		var note := Label.new()
		note.text = "You own every relic!"
		note.add_theme_color_override("font_color", Color(0.46, 0.31, 0.0))
		relic_container.add_child(note)
	for data in _pick(available, RELICS_PER_ROLL):
		var entry := _add_entry(relic_container)
		entry.setup_relic(data as RelicData)

	_update_reroll_button()
	_show_idle_prompt()

## `count` distinct random elements of `pool` (fewer if the pool is smaller).
func _pick(pool: Array, count: int) -> Array:
	var remaining: Array = []
	for element in pool:
		if element != null:
			remaining.append(element)
	var picked: Array = []
	while picked.size() < count and not remaining.is_empty():
		picked.append(remaining.pop_at(_rng.randi_range(0, remaining.size() - 1)))
	return picked

func _add_entry(container: Container) -> SellItem:
	var entry := sell_item.instantiate() as SellItem
	container.add_child(entry)
	entry.hovered.connect(_on_entry_hovered)
	entry.clicked.connect(_on_entry_clicked)
	_entries.append(entry)
	return entry

# Rerolling

func _free_rerolls_left() -> int:
	return maxi(0, GameState.free_rerolls_per_visit() - _free_rerolls_used)

## What the next reroll costs right now. Free rerolls don't raise the price.
func _reroll_cost() -> int:
	if _free_rerolls_left() > 0:
		return 0
	return maxi(0, BASE_REROLL_COST + _paid_rerolls - GameState.reroll_discount())

func _update_reroll_button() -> void:
	if not reroll_button:
		return
	var cost := _reroll_cost()
	reroll_button.text = "Reroll (Free)" if cost == 0 else "Reroll (%dG)" % cost
	reroll_button.disabled = false

func _on_reroll_pressed() -> void:
	var cost := _reroll_cost()
	if GameState.player_gold < cost:
		_flash("Not enough gold to reroll!")
		return
	if _free_rerolls_left() > 0:
		_free_rerolls_used += 1
	else:
		_paid_rerolls += 1
	GameState.player_gold -= cost
	_roll_stock()

# Buying

func _on_entry_clicked(entry: SellItem) -> void:
	if entry.sold:
		return
	if entry == _pending:   # clicking the waiting potion again cancels the purchase
		_clear_pending()
		_show_idle_prompt()
		return
	_clear_pending()
	if GameState.player_gold < entry.price:
		_flash("Not enough gold!")
		return
	if entry.relic_data != null:
		_buy_relic(entry)
	elif GameState.inventory_has_room():
		_buy_potion(entry)
	else:
		_pending = entry
		entry.set_pending(true)
		_show_notice("Inventory full! Discard or use an item to buy the %s.\n(Click it again to cancel.)" % entry.display_name)

func _buy_relic(entry: SellItem) -> void:
	if not GameState.add_relic(entry.relic_data):
		return
	GameState.player_gold -= entry.price
	entry.mark_sold()
	_flash("Bought %s!" % entry.display_name)

func _buy_potion(entry: SellItem) -> void:
	if not GameState.add_item(entry.item_data):
		return
	GameState.player_gold -= entry.price
	entry.mark_sold()
	_flash("Bought %s!" % entry.display_name)

func _clear_pending() -> void:
	if _pending != null and is_instance_valid(_pending):
		_pending.set_pending(false)
	_pending = null

## A slot opened up (discarded or drunk): finish a purchase that was waiting for it.
func _on_inventory_changed() -> void:
	if _pending == null or not GameState.inventory_has_room():
		return
	var entry := _pending
	_clear_pending()
	if GameState.player_gold < entry.price:
		_flash("Not enough gold!")
		return
	_buy_potion(entry)

# Using potions in the shop

func _can_use_item(item: ItemData) -> bool:
	return item.type == ItemData.PotionType.HEALTH and GameState.player_health < GameState.player_max_health

func _on_use_requested(slot: int) -> void:
	var item := GameState.player_inventory[slot]
	if item == null or not _can_use_item(item):
		return
	var healed := GameState.heal_player(item.health_gain)
	GameState.remove_item_at(slot)
	_flash("Healed %d health." % healed)

# UI

# Update Player gold in the Shop UI
func _on_gold_changed(new_gold: int) -> void:
	if gold:
		gold.text = str(new_gold)
	for entry in _entries:
		entry.refresh_affordable()

#Text shown in menu when an item is not hovered
func _show_idle_prompt() -> void:
	description_label.text = idle_prompt
	description_panel.visible = true

#Display description or idle text
func _on_entry_hovered(entry: SellItem, is_hovering: bool) -> void:
	if not is_hovering:
		_show_idle_prompt()
		return
	description_label.text = "%s (%dG)\n%s" % [entry.display_name, entry.price, entry.description]
	description_panel.visible = true

## A message that fades after a moment.
func _flash(text: String) -> void:
	_show_notice(text)
	_notice_tween = create_tween()
	_notice_tween.tween_interval(1.6)
	_notice_tween.tween_property(notice, "modulate:a", 0.0, 0.5)

## A message that stays until replaced or flashed over.
func _show_notice(text: String) -> void:
	if _notice_tween:
		_notice_tween.kill()
	notice.text = text
	notice.modulate.a = 1.0

#Handling when exit button is pressed
func _on_exit_button_pressed() -> void:
	_clear_pending()
	GameState.change_state(GameState.State.MAP)
