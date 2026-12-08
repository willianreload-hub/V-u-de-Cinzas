class_name InventoryPanel
extends VBoxContainer

signal tab_requested(tab: String)

const CampaignViewModel = preload("res://features/progression/campaign_view.gd")
const PORTRAITS: Dictionary = {"vanguard": preload("res://assets/ui/portraits/vanguard.png"), "ranger": preload("res://assets/ui/portraits/ranger.png")}
const ITEM_ICONS: Dictionary = {"iron_sword": preload("res://assets/ui/items/iron_sword.png"), "ash_bow": preload("res://assets/ui/items/ash_bow.png"), "leather_armor": preload("res://assets/ui/items/leather_armor.png"), "dusk_sword": preload("res://assets/ui/items/dusk_sword.png"), "dusk_bow": preload("res://assets/ui/items/dusk_bow.png"), "warden_armor": preload("res://assets/ui/items/warden_armor.png")}
const RED_ACCENT: Color = Color("a52a2a")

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
var name_label: Label
var stats_label: Label
var attributes_label: Label
var portrait: TextureRect
var weapon_slot: Button
var armor_slot: Button
var currency_label: Label

func _tab(text: String, active: bool, tab: String = "") -> Button:
	var button: Button = UIStyle.button(text, func() -> void:
		if not tab.is_empty():
			tab_requested.emit(tab))
	button.custom_minimum_size = Vector2(0, 38)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 14)
	button.clip_text = true
	if active:
		button.add_theme_stylebox_override("normal", UIStyle.box(Color(0.16, 0.05, 0.05, 0.96), RED_ACCENT, 8))
		button.add_theme_color_override("font_color", Color("ffd9d0"))
	return button

func _equip_slot(caption: String) -> Button:
	var button: Button = Button.new()
	button.custom_minimum_size = Vector2(72, 72)
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.tooltip_text = caption
	button.add_theme_stylebox_override("normal", UIStyle.box(Color(0.05, 0.06, 0.09, 0.95), UIStyle.BRONZE_DARK, 0))
	button.add_theme_stylebox_override("hover", UIStyle.box(Color(0.05, 0.06, 0.09, 0.95), UIStyle.GOLD, 0))
	var label: Label = UIStyle.label(caption, 11, UIStyle.COPPER)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	label.offset_top = -18
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_child(label)
	return button

func configure(play: GameSession, textures: Dictionary) -> void:
	session = play
	view = play.view()
	icons = textures
	add_theme_constant_override("separation", 8)
	var tabs: HBoxContainer = HBoxContainer.new()
	add_child(tabs)
	tabs.add_child(_tab("PERSONAGEM", true))
	tabs.add_child(_tab("HABILIDADES", false, "Habilidades"))
	name_label = UIStyle.label("", 24, UIStyle.PAPER, true)
	add_child(name_label)
	var sheet: HBoxContainer = HBoxContainer.new()
	add_child(sheet)
	var left: VBoxContainer = VBoxContainer.new()
	left.custom_minimum_size.x = 154
	sheet.add_child(left)
	left.add_child(UIStyle.label("Materiais e atributos", 15, UIStyle.COPPER, true))
	stats_label = UIStyle.label("", 17, UIStyle.PAPER)
	left.add_child(stats_label)
	left.add_child(UIStyle.separator())
	attributes_label = UIStyle.label("", 16, UIStyle.MUTED)
	left.add_child(attributes_label)
	var doll: VBoxContainer = VBoxContainer.new()
	doll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.add_child(doll)
	portrait = TextureRect.new()
	portrait.custom_minimum_size = Vector2(176, 236)
	portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	doll.add_child(portrait)
	var equip_row: HBoxContainer = HBoxContainer.new()
	equip_row.alignment = BoxContainer.ALIGNMENT_CENTER
	doll.add_child(equip_row)
	weapon_slot = _equip_slot("Arma")
	equip_row.add_child(weapon_slot)
	armor_slot = _equip_slot("Armadura")
	equip_row.add_child(armor_slot)
	var subtabs: HBoxContainer = HBoxContainer.new()
	add_child(subtabs)
	subtabs.add_child(_tab("Equipamento", true))
	subtabs.add_child(_tab("Consumíveis", false, "Poções"))
	subtabs.add_child(_tab("Contratos", false, "Contratos"))
	summary = UIStyle.label("", 15, UIStyle.MUTED)
	add_child(summary)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	add_child(grid)
	for i: int in view.bag_capacity:
		var button: Button = UIStyle.button("", _select_slot.bind(i))
		button.custom_minimum_size = Vector2(62, 62)
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var badge: Label = UIStyle.label("", 13, UIStyle.PAPER)
		badge.name = "Badge"
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		badge.offset_left = -38
		badge.offset_top = -20
		badge.offset_right = -4
		badge.offset_bottom = -2
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		badge.add_theme_color_override("font_shadow_color", Color.BLACK)
		badge.add_theme_constant_override("shadow_offset_x", 1)
		badge.add_theme_constant_override("shadow_offset_y", 1)
		button.add_child(badge)
		grid.add_child(button)
		slots.append(button)
	add_child(UIStyle.separator())
	detail = UIStyle.label("", 21, UIStyle.PAPER, true)
	add_child(detail)
	description = UIStyle.wrapped("")
	add_child(description)
	var actions: HBoxContainer = HBoxContainer.new()
	add_child(actions)
	equip_button = UIStyle.button("Equipar", _equip)
	enhance_button = UIStyle.button("Melhorar", _enhance)
	collect_button = UIStyle.button("Registrar", _collect)
	for button: Button in [equip_button, enhance_button, collect_button]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(0, 44)
		button.clip_text = true
		button.add_theme_font_size_override("font_size", 14)
		actions.add_child(button)
	currency_label = UIStyle.label("", 16, UIStyle.COPPER)
	add_child(currency_label)
	session.changed.connect(refresh)
	refresh()

func _owned(uid: int) -> Dictionary:
	for item: Dictionary in view.owned_items:
		if int(item.uid) == uid:
			return item
	return {}

func _equipped(slot_name: String) -> Dictionary:
	for item: Dictionary in view.owned_items:
		if bool(item.equipped) and str(item.slot) == slot_name:
			return item
	return {}

func _refresh_equip_slot(button: Button, item: Dictionary, caption: String) -> void:
	if item.is_empty():
		button.icon = null
		button.tooltip_text = caption + ": vazio"
		return
	button.icon = ITEM_ICONS.get(str(item.definition), icons.get(str(item.icon)))
	button.tooltip_text = "%s +%d · %s" % [str(item.name), int(item.enhancement), caption]
	button.add_theme_stylebox_override("normal", UIStyle.box(Color(0.05, 0.06, 0.09, 0.95), GameCatalog.RARITY_COLORS[int(item.rarity)], 0))

func refresh() -> void:
	view = session.view()
	var display_name: String = view.character_name if not view.character_name.is_empty() else "Portador"
	name_label.text = "%s\n%s · Nível %d" % [display_name.to_upper(), view.class_title, view.level]
	var specific_portrait: String = "res://assets/ui/portraits/%s_%s.png" % [view.class_id, view.presentation_id]
	portrait.texture = load(specific_portrait) if ResourceLoader.exists(specific_portrait) else PORTRAITS.get(view.class_id, PORTRAITS.vanguard)
	portrait.modulate = Color.WHITE.lerp(PlayerAppearanceCatalog.tint_color(view.appearance_tint), 0.18)
	stats_label.text = "Poder de ataque  %d\nArmadura  %d\nVida  %d" % [view.attack, view.defense, view.health]
	var lines: Array[String] = []
	for id: String in AttributeRules.IDS:
		lines.append("%s  %d" % [str(AttributeRules.DISPLAY_NAMES[id]), int(view.attributes.get(id, 0))])
	attributes_label.text = "\n".join(lines)
	_refresh_equip_slot(weapon_slot, _equipped("weapon"), "Arma")
	_refresh_equip_slot(armor_slot, _equipped("armor"), "Armadura")
	summary.text = "%d / %d espaços" % [view.bag_count, view.bag_capacity]
	currency_label.text = "● %d ouro    ◆ %d selos    ⛏ %d minérios" % [view.gold, view.tickets, view.materials]
	for i: int in slots.size():
		var slot: Button = slots[i]
		var badge: Label = slot.get_node("Badge")
		if i >= view.owned_items.size():
			badge.text = ""
			slot.text = ""
			slot.icon = null
			slot.disabled = true
			slot.add_theme_stylebox_override("normal", UIStyle.box(Color(0.04, 0.05, 0.07, 0.85), Color("3d3428"), 0))
			continue
		var item: Dictionary = view.owned_items[i]
		slot.icon = ITEM_ICONS.get(str(item.definition), icons.get(str(item.icon)))
		slot.text = ""
		badge.text = ("+%d" % int(item.enhancement)) + (" E" if bool(item.equipped) else "")
		if int(item.enhancement) >= 5:
			slot.modulate = Color(1.3, 1.12, 0.7) if int(item.enhancement) < 7 else Color(1.5, 1.25, 0.75)
			badge.add_theme_color_override("font_color", Color("ffd76a"))
		var border: Color = UIStyle.GOLD if selected == int(item.uid) else GameCatalog.RARITY_COLORS[int(item.rarity)]
		var style: StyleBoxFlat = UIStyle.box(Color(0.05, 0.06, 0.09, 0.95), border, 0)
		style.set_border_width_all(2 if selected == int(item.uid) else 1)
		slot.add_theme_stylebox_override("normal", style)
		slot.tooltip_text = str(item.name) + " · " + GameCatalog.RARITIES[int(item.rarity)]
		slot.disabled = false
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
	collect_button.text = "Registrar e consumir"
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
