class_name InventoryPanel
extends VBoxContainer

const CampaignViewModel = preload("res://features/progression/campaign_view.gd")

var session: GameSession
var view: CampaignViewModel
var slots: Array[Button] = []
var selected: int = 1
var summary: Label
var detail: Label
var description: Label
var equip_button: Button
var enhance_button: Button
var collect_button: Button
var icons: Dictionary

func configure(play: GameSession, textures: Dictionary) -> void:
	session = play
	view = play.view()
	icons = textures
	add_child(UIStyle.label("Equipamentos", 28, UIStyle.PAPER, true))
	summary = UIStyle.label("")
	add_child(summary)
	add_child(UIStyle.wrapped("Selecione um item para equipar, melhorar ou registrar. Cada cópia mantém sua própria melhoria."))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 6
	add_child(grid)
	for i: int in view.bag_capacity:
		var button: Button = UIStyle.button("", _select_slot.bind(i))
		button.custom_minimum_size = Vector2(61, 65)
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 35)
		var badge: Label = UIStyle.label("", 14, UIStyle.PAPER)
		badge.name = "Badge"
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		badge.offset_left = -35
		badge.offset_top = -21
		badge.offset_right = -4
		badge.offset_bottom = -3
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		button.add_child(badge)
		grid.add_child(button)
		slots.append(button)
	add_child(UIStyle.separator())
	detail = UIStyle.label("", 22, UIStyle.PAPER, true)
	add_child(detail)
	description = UIStyle.wrapped("")
	add_child(description)
	equip_button = UIStyle.button("Equipar", _equip)
	enhance_button = UIStyle.button("Melhorar", _enhance)
	collect_button = UIStyle.button("Registrar e consumir", _collect)
	add_child(equip_button)
	add_child(enhance_button)
	add_child(collect_button)
	session.changed.connect(refresh)
	refresh()

func _owned(uid: int) -> Dictionary:
	for item: Dictionary in view.owned_items:
		if int(item.uid) == uid:
			return item
	return {}

func refresh() -> void:
	view = session.view()
	summary.text = "%d / %d espaços · %d minérios" % [view.bag_count, view.bag_capacity, view.materials]
	for i: int in slots.size():
		var slot: Button = slots[i]
		var badge: Label = slot.get_node("Badge")
		if i >= view.owned_items.size():
			badge.text = ""
			slot.text = ""
			slot.icon = null
			slot.disabled = true
			continue
		var item: Dictionary = view.owned_items[i]
		slot.icon = icons[item.icon]
		slot.text = ""
		badge.text = ("+%d" % int(item.enhancement)) + (" E" if bool(item.equipped) else "")
		slot.add_theme_stylebox_override("normal", UIStyle.box(UIStyle.STEEL, UIStyle.COPPER if selected == int(item.uid) else GameCatalog.RARITY_COLORS[int(item.rarity)], 8))
		slot.tooltip_text = str(item.name) + " · " + GameCatalog.RARITIES[int(item.rarity)]
		slot.disabled = false
		slot.add_theme_color_override("font_color", GameCatalog.RARITY_COLORS[int(item.rarity)])
	if _owned(selected).is_empty():
		selected = int(view.owned_items[0].uid) if not view.owned_items.is_empty() else -1
	var instance: Dictionary = _owned(selected)
	if instance.is_empty():
		detail.text = "Nenhum item selecionado"
		description.text = "Derrote inimigos para obter equipamentos."
		equip_button.disabled = true
		enhance_button.disabled = true
		collect_button.disabled = true
		return
	var equipped: bool = bool(instance.equipped)
	var cost: int = 80 + int(instance.enhancement) * 40
	detail.text = "%s +%d" % [str(instance.name), int(instance.enhancement)]
	detail.add_theme_color_override("font_color", GameCatalog.RARITY_COLORS[int(instance.rarity)])
	description.text = "%s · %s\nAtaque +%d · Defesa +%d\nInstância #%d%s" % [GameCatalog.RARITIES[int(instance.rarity)], "Arma" if instance.slot == "weapon" else "Armadura", int(instance.attack), int(instance.defense), selected, " · equipado" if equipped else ""]
	equip_button.text = "Equipado" if equipped else "Equipar"
	equip_button.disabled = equipped or (str(instance.class_id) != "" and str(instance.class_id) != view.class_id)
	enhance_button.text = "Melhorar · %d ouro + 1 minério" % cost if int(instance.enhancement) < 7 else "Melhoria máxima +7"
	enhance_button.disabled = int(instance.enhancement) >= 7 or view.gold < cost or view.materials < 1
	collect_button.disabled = equipped or view.item_collection.has(str(instance.definition))
	collect_button.tooltip_text = "Consome esta cópia e concede +2 ataque permanente. Não consome itens equipados."

func _select_slot(index: int) -> void:
	if index < view.owned_items.size():
		selected = int(view.owned_items[index].uid)
		refresh()

func _equip() -> void:
	session.equip(selected)

func _enhance() -> void:
	session.enhance(selected)

func _collect() -> void:
	session.register_item(selected)
