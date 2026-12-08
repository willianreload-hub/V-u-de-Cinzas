class_name GameHUD
extends Control

signal attack_requested(skill: bool)
signal skill_requested(slot: int)
signal auto_requested(enabled: bool)
signal class_requested(id: String)
signal travel_requested(destination: String)
signal quest_follow_requested(destination: String)
signal menu_requested

const CampaignViewModel = preload("res://features/progression/campaign_view.gd")
const NAV_TABS: Array[String] = ["Personagem", "Habilidades", "Inventário", "Invocação", "Runas", "Alquimia", "Credo", "Forja", "Coleções", "Contratos", "Metas", "Crônica", "Ajuda", "Poções"]
const RunePanelScript = preload("res://features/ui/rune_panel.gd")
const AlchemyPanelScript = preload("res://features/ui/alchemy_panel.gd")
const CreedPanelScript = preload("res://features/ui/creed_panel.gd")
const PotionPanelScript = preload("res://features/ui/potion_panel.gd")
const ForgePanelScript = preload("res://features/ui/forge_panel.gd")
const SkillPanelScript = preload("res://features/ui/skill_panel.gd")
const SKILL_ICONS: Dictionary = {"attack": preload("res://assets/ui/skills/attack.png"), "van_corte": preload("res://assets/ui/skills/van_corte.png"), "van_onda": preload("res://assets/ui/skills/van_onda.png"), "van_juramento": preload("res://assets/ui/skills/van_juramento.png"), "van_investida": preload("res://assets/ui/skills/van_investida.png"), "van_muralha": preload("res://assets/ui/skills/van_muralha.png"), "van_eclipse": preload("res://assets/ui/skills/van_eclipse.png"), "van_brasas": preload("res://assets/ui/skills/van_brasas.png"), "van_juramento_final": preload("res://assets/ui/skills/van_juramento_final.png"), "ran_eclipse": preload("res://assets/ui/skills/ran_eclipse.png"), "ran_chuva": preload("res://assets/ui/skills/ran_chuva.png"), "ran_marca": preload("res://assets/ui/skills/ran_marca.png"), "ran_perfurante": preload("res://assets/ui/skills/ran_perfurante.png"), "ran_armadilha": preload("res://assets/ui/skills/ran_armadilha.png"), "ran_vento": preload("res://assets/ui/skills/ran_vento.png"), "ran_farol": preload("res://assets/ui/skills/ran_farol.png"), "ran_ultima": preload("res://assets/ui/skills/ran_ultima.png"), "auto": preload("res://assets/ui/skills/auto.png")}
const ICONS: Dictionary = {"pocao_vida": preload("res://assets/ui/icons/pocao_vida.png"), "pocao_vigor": preload("res://assets/ui/icons/pocao_vigor.png"), "pocao_forca": preload("res://assets/ui/icons/pocao_forca.png"), "moeda_ouro": preload("res://assets/ui/icons/moeda_ouro.png"), "selo": preload("res://assets/ui/icons/selo.png"), "minerio": preload("res://assets/ui/icons/minerio.png"), "pergaminho_skill": preload("res://assets/ui/icons/pergaminho_skill.png"), "buff_queimadura": preload("res://assets/ui/icons/buff_queimadura.png"), "buff_lentidao": preload("res://assets/ui/icons/buff_lentidao.png"), "buff_escudo": preload("res://assets/ui/icons/buff_escudo.png"), "buff_atordoamento": preload("res://assets/ui/icons/buff_atordoamento.png"), "buff_critico": preload("res://assets/ui/icons/buff_critico.png"), "sword": preload("res://assets/icons/sword.svg"), "bow": preload("res://assets/icons/bow.svg"), "armor": preload("res://assets/icons/armor.svg"), "mount": preload("res://assets/icons/mount.svg"), "sigil": preload("res://assets/icons/sigil.svg"), "crystal": preload("res://assets/icons/crystal.svg"), "quest": preload("res://assets/icons/quest.svg"), "skill": preload("res://assets/icons/skill.svg"), "bag": preload("res://assets/icons/bag.svg")}

class Orb:
	extends Control
	var value: float = 100.0:
		set(next):
			value = next
			queue_redraw()
	var max_value: float = 100.0:
		set(next):
			max_value = maxf(1.0, next)
			queue_redraw()
	var fill_color: Color = Color("c1272d"):
		set(next):
			fill_color = next
			queue_redraw()
	var caption: String = ""
	var heart: bool = false
	var crescent: bool = false

	func _heart_points(rect: Rect2) -> PackedVector2Array:
		var points: PackedVector2Array = PackedVector2Array()
		var steps: int = 64
		for i: int in steps:
			var t: float = TAU * float(i) / float(steps)
			var x: float = 16.0 * pow(sin(t), 3.0)
			var y: float = 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
			points.append(Vector2(rect.position.x + (x + 17.0) / 34.0 * rect.size.x, rect.position.y + (17.0 - y) / 34.0 * rect.size.y))
		return points

	func _clip_below(points: PackedVector2Array, level_y: float) -> PackedVector2Array:
		var clipped: PackedVector2Array = PackedVector2Array()
		for i: int in points.size():
			var current: Vector2 = points[i]
			var previous: Vector2 = points[(i + points.size() - 1) % points.size()]
			var current_in: bool = current.y >= level_y
			var previous_in: bool = previous.y >= level_y
			if current_in != previous_in:
				clipped.append(previous.lerp(current, (level_y - previous.y) / (current.y - previous.y)))
			if current_in:
				clipped.append(current)
		return clipped

	func _draw_heart() -> void:
		var rect: Rect2 = Rect2(Vector2(4, 2), size - Vector2(8, 6))
		var outline: PackedVector2Array = _heart_points(rect)
		draw_colored_polygon(outline, Color(0.05, 0.02, 0.03, 0.94))
		var ratio: float = clampf(value / max_value, 0.0, 1.0)
		if ratio > 0.0:
			var level_y: float = rect.position.y + rect.size.y * (1.0 - ratio)
			var filled: PackedVector2Array = _clip_below(_heart_points(rect.grow(-4.0)), level_y)
			if filled.size() > 2:
				draw_colored_polygon(filled, fill_color)
		var closed: PackedVector2Array = outline.duplicate()
		closed.append(outline[0])
		draw_polyline(closed, Color("8a6a3b"), 5.0)
		draw_polyline(closed, Color("e8c98a"), 2.0)
		draw_circle(Vector2(size.x * 0.34, size.y * 0.30), size.x * 0.07, Color(1, 1, 1, 0.30))

	func _draw_crescent(center: Vector2, radius: float) -> void:
		draw_arc(center + Vector2(-4, 0), radius - 1.0, -1.05, 1.05, 40, Color("e8c98a"), 6.0)
		var star: Vector2 = center + Vector2(radius * 0.62, -radius * 0.82)
		draw_circle(star, 3.2, Color("ffe9bb"))
		draw_line(star + Vector2(-6, 0), star + Vector2(6, 0), Color("ffe9bb"), 1.6)
		draw_line(star + Vector2(0, -6), star + Vector2(0, 6), Color("ffe9bb"), 1.6)

	func _draw() -> void:
		if heart:
			_draw_heart()
			draw_texture_rect(UIStyle.ORB_RING, Rect2(Vector2(-8, -8), size + Vector2(16, 16)), false)
			_draw_text(size * Vector2(0.5, 0.44))
			return
		var center: Vector2 = size * 0.5
		var radius: float = minf(size.x, size.y) * 0.5 - 2.0
		draw_circle(center, radius, Color(0.03, 0.05, 0.07, 0.92))
		var ratio: float = clampf(value / max_value, 0.0, 1.0)
		if ratio > 0.0:
			var level_y: float = center.y + radius * (1.0 - 2.0 * ratio)
			var points: PackedVector2Array = PackedVector2Array()
			var steps: int = 40
			for i: int in steps + 1:
				# Segment below the fill level, swept along the circle.
				var a: float = lerpf(asin(clampf((level_y - center.y) / radius, -1.0, 1.0)), PI - asin(clampf((level_y - center.y) / radius, -1.0, 1.0)), float(i) / float(steps))
				points.append(center + Vector2(cos(a), sin(a)) * (radius - 3.0))
			if ratio >= 0.999:
				draw_circle(center, radius - 3.0, fill_color)
			elif points.size() > 2:
				draw_colored_polygon(points, fill_color)
		draw_arc(center, radius, 0.0, TAU, 64, Color("c9a269"), 2.5)
		draw_arc(center, radius - 5.0, 0.0, TAU, 64, Color(0, 0, 0, 0.55), 1.5)
		draw_circle(center + Vector2(-radius * 0.35, -radius * 0.45), radius * 0.16, Color(1, 1, 1, 0.28))
		if crescent:
			_draw_crescent(center, radius)
		draw_texture_rect(UIStyle.ORB_RING, Rect2(Vector2(-8, -8), size + Vector2(16, 16)), false)
		_draw_text(center)

	func _draw_text(center: Vector2) -> void:
		var font: Font = UIStyle.BODY
		var number: String = str(roundi(value))
		draw_string(font, center + Vector2(-font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x * 0.5, 4), number, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
		if not caption.is_empty():
			draw_string(font, center + Vector2(-font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x * 0.5, 20), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("ffe9bb"))

class CornerFrame:
	extends Control
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var gold: Color = Color("e8c98a")
		var bronze: Color = Color("c9a269")
		var length: float = 16.0
		for corner: Vector2 in [Vector2.ZERO, Vector2(size.x, 0), Vector2(0, size.y), Vector2(size.x, size.y)]:
			var sx: float = 1.0 if corner.x == 0.0 else -1.0
			var sy: float = 1.0 if corner.y == 0.0 else -1.0
			draw_line(corner + Vector2(sx * 2, sy * length), corner + Vector2(sx * 2, sy * 2), gold, 2.0)
			draw_line(corner + Vector2(sx * 2, sy * 2), corner + Vector2(sx * length, sy * 2), gold, 2.0)
			var c: Vector2 = corner + Vector2(sx * 9, sy * 9)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -4), c + Vector2(4, 0), c + Vector2(0, 4), c + Vector2(-4, 0)]), bronze)

var session: GameSession
var view: CampaignViewModel
var wallet: Label
var subtitle: Label
var menu_button: Button
var identity: Label
var stats_label: Label
var points_label: Label
var attribute_values: Dictionary = {}
var attribute_buttons: Dictionary = {}
var hp: Orb
var xp: ProgressBar
var status_label: Label
var quest: Label
var quest_title: Label
var side_quests: Label
var minimap_region: Label
var minimap_view: Minimap
var travel_button: Button
var claim: Button
var pane: PanelContainer
var pane_scroll: ScrollContainer
var pane_content: VBoxContainer
var pane_title: Label
var inventory: InventoryPanel
var summon: SummonPanel
var runes: RunePanelScript
var alchemy: AlchemyPanelScript
var creed: CreedPanelScript
var potion_panel: PotionPanelScript
var forge: ForgePanelScript
var skills_panel: SkillPanelScript
var character: VBoxContainer
var collections: VBoxContainer
var bounties: VBoxContainer
var milestones: VBoxContainer
var chronicle: VBoxContainer
var help: VBoxContainer
var intro_panel: PanelContainer
var intro_title: Label
var intro_body: Label
var intro_action: Button
var intro_beat: String = ""
var region_label: Label
var region_timer: float = 0.0
var notice: Label
var target_label: Label
var auto_button: Button
var skill_buttons: Array[Button] = []
var last_skill_texts: Array[String] = []
var flight_panel: VBoxContainer
var flight_bar: Orb
var flight_label: Label
var flight_hint: Label
var current_tab: String = ""
var navigation_menu: MenuButton
var auto_enabled: bool = false
var notice_timer: float = 0.0
var tutorial_panel: PanelContainer
var tutorial_title_label: Label
var tutorial_text_label: Label
var dialogue_active: bool = false
var collection_count: int = -1

func _add_corners(panel: Control) -> void:
	var frame: CornerFrame = CornerFrame.new()
	frame.anchor_left = panel.anchor_left
	frame.anchor_top = panel.anchor_top
	frame.anchor_right = panel.anchor_right
	frame.anchor_bottom = panel.anchor_bottom
	frame.offset_left = panel.offset_left
	frame.offset_top = panel.offset_top
	frame.offset_right = panel.offset_right
	frame.offset_bottom = panel.offset_bottom
	add_child(frame)

func _icon_slot(icon: Texture2D, key: String, tip: String, callback: Callable) -> Button:
	var button: Button = Button.new()
	button.custom_minimum_size = Vector2(64, 64)
	button.icon = icon
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.tooltip_text = tip
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_shadow_color", Color.BLACK)
	button.add_theme_constant_override("shadow_offset_x", 1)
	button.add_theme_constant_override("shadow_offset_y", 2)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var style: StyleBoxFlat = UIStyle.box(Color(0, 0, 0, 0), UIStyle.GOLD if state in ["hover", "pressed"] else UIStyle.BRONZE_DARK, 0)
		style.set_border_width_all(2 if state in ["hover", "pressed"] else 1)
		style.set_corner_radius_all(4)
		button.add_theme_stylebox_override(state, style)
	button.pressed.connect(callback)
	return button

func _slot_column(button: Button, key: String) -> VBoxContainer:
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	column.add_child(button)
	var key_label: Label = UIStyle.label(key, 13, UIStyle.PAPER)
	key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(key_label)
	return column

func configure(play: GameSession) -> void:
	session = play
	view = play.view()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UIStyle.build_theme()
	# Compact top-right header: chapter, systems, wallet, save, menu.
	var header: PanelContainer = PanelContainer.new()
	header.anchor_left = 0.30
	header.anchor_right = 1.0
	header.offset_left = 0
	header.offset_right = -16
	header.offset_top = 12
	header.offset_bottom = 60
	header.add_theme_stylebox_override("panel", UIStyle.heavy_box(16))
	add_child(header)
	_add_corners(header)
	var header_row: HBoxContainer = HBoxContainer.new()
	header_row.name = "HeaderRow"
	header.add_child(header_row)
	subtitle = UIStyle.label("CAPÍTULO 1/8 · OFFLINE", 13, UIStyle.MUTED)
	subtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(subtitle)
	navigation_menu = MenuButton.new()
	navigation_menu.name = "SystemsMenu"
	navigation_menu.text = "Sistemas  ▾"
	navigation_menu.custom_minimum_size = Vector2(128, 36)
	header_row.add_child(navigation_menu)
	for index: int in NAV_TABS.size():
		navigation_menu.get_popup().add_item(NAV_TABS[index], index)
	navigation_menu.get_popup().id_pressed.connect(_on_navigation_selected)
	wallet = UIStyle.label("", 14, UIStyle.COPPER)
	header_row.add_child(wallet)
	var save_button: Button = UIStyle.button("Salvar", _save)
	save_button.custom_minimum_size = Vector2(68, 36)
	header_row.add_child(save_button)
	menu_button = UIStyle.button("Menu", _return_to_menu)
	menu_button.custom_minimum_size = Vector2(64, 36)
	header_row.add_child(menu_button)
	# Minimapa real circular, canto superior esquerdo.
	minimap_view = Minimap.new()
	minimap_view.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	minimap_view.offset_left = 16
	minimap_view.offset_right = 146
	minimap_view.offset_top = 12
	minimap_view.offset_bottom = 142
	minimap_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(minimap_view)
	minimap_region = UIStyle.label("", 12, Color("ffe9bb"), true)
	minimap_region.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	minimap_region.offset_left = 0
	minimap_region.offset_right = 162
	minimap_region.offset_top = 146
	minimap_region.offset_bottom = 168
	minimap_region.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	minimap_region.add_theme_color_override("font_shadow_color", UIStyle.INK)
	minimap_region.add_theme_constant_override("shadow_offset_x", 1)
	minimap_region.add_theme_constant_override("shadow_offset_y", 2)
	add_child(minimap_region)
	# Quest tracker, right side: main quest card plus compact side contracts.
	# Clicking the travel button auto-runs the quest or returns to the NPC.
	var contract: PanelContainer = PanelContainer.new()
	contract.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	contract.offset_left = -300
	contract.offset_right = -16
	contract.offset_top = 72
	contract.offset_bottom = 300
	contract.add_theme_stylebox_override("panel", UIStyle.heavy_box(16))
	add_child(contract)
	_add_corners(contract)
	var quest_box: VBoxContainer = VBoxContainer.new()
	contract.add_child(quest_box)
	quest_title = UIStyle.label("", 15, UIStyle.COPPER, true)
	quest_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quest_box.add_child(quest_title)
	quest = UIStyle.wrapped("")
	quest.add_theme_font_size_override("font_size", 15)
	quest_box.add_child(quest)
	travel_button = UIStyle.button("Seguir para as ruínas", _travel_quest, ICONS.quest)
	travel_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	travel_button.custom_minimum_size.y = 42
	quest_box.add_child(travel_button)
	claim = UIStyle.button("Receber recompensa", _claim)
	# Quest rewards are delivered through the quest-giver dialogue; keeping a
	# second claim button here made the compact quest card overflow.
	claim.hide()
	quest_box.add_child(claim)
	side_quests = UIStyle.label("", 14, UIStyle.MUTED)
	quest_box.add_child(side_quests)
	# Target frame, top-center, thin.
	var target_box: PanelContainer = PanelContainer.new()
	target_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	target_box.offset_left = -150
	target_box.offset_right = 150
	target_box.offset_top = 66
	target_box.offset_bottom = 104
	target_box.add_theme_stylebox_override("panel", UIStyle.heavy_box(14))
	add_child(target_box)
	_add_corners(target_box)
	target_label = UIStyle.label("Nenhum alvo · T para selecionar", 15, UIStyle.MUTED)
	target_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	target_box.add_child(target_label)
	tutorial_panel = PanelContainer.new()
	tutorial_panel.anchor_left = 0.26
	tutorial_panel.anchor_right = 0.74
	tutorial_panel.offset_left = 0
	tutorial_panel.offset_right = 0
	tutorial_panel.offset_top = 140
	tutorial_panel.offset_bottom = 238
	tutorial_panel.add_theme_stylebox_override("panel", UIStyle.heavy_box(16))
	add_child(tutorial_panel)
	_add_corners(tutorial_panel)
	var tutorial_box: VBoxContainer = VBoxContainer.new()
	tutorial_panel.add_child(tutorial_box)
	tutorial_title_label = UIStyle.label("", 20, Color("ffe08a"), true)
	tutorial_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tutorial_box.add_child(tutorial_title_label)
	tutorial_text_label = UIStyle.wrapped("")
	tutorial_text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tutorial_box.add_child(tutorial_text_label)
	var skip: Button = UIStyle.button("Pular tutorial (veterano)", func() -> void: session.state.skip_tutorial())
	skip.custom_minimum_size.y = 30
	tutorial_box.add_child(skip)
	tutorial_panel.hide()
	region_label = UIStyle.label("", 18, UIStyle.COPPER, true)
	region_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	region_label.offset_left = -260
	region_label.offset_right = 260
	region_label.offset_top = 112
	region_label.offset_bottom = 134
	region_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	region_label.add_theme_color_override("font_shadow_color", UIStyle.INK)
	region_label.add_theme_constant_override("shadow_offset_x", 1)
	region_label.add_theme_constant_override("shadow_offset_y", 2)
	region_label.visible = false
	add_child(region_label)
	# Bottom bar: life heart, identity/XP/skill icons, vigor orb, one piece.
	var bottom_panel: PanelContainer = PanelContainer.new()
	bottom_panel.anchor_left = 0.14
	bottom_panel.anchor_right = 0.86
	bottom_panel.anchor_top = 1.0
	bottom_panel.anchor_bottom = 1.0
	bottom_panel.offset_left = 0
	bottom_panel.offset_right = 0
	bottom_panel.offset_top = -212
	bottom_panel.offset_bottom = -44
	var bottom_style: StyleBoxTexture = UIStyle.panel_box(18)
	bottom_style.content_margin_left = 52
	bottom_style.content_margin_right = 52
	bottom_style.content_margin_top = 30
	bottom_style.content_margin_bottom = 30
	bottom_panel.add_theme_stylebox_override("panel", bottom_style)
	add_child(bottom_panel)
	_add_corners(bottom_panel)
	var bottom: HBoxContainer = HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom_panel.add_child(bottom)
	var life_column: VBoxContainer = VBoxContainer.new()
	bottom.add_child(life_column)
	hp = Orb.new()
	hp.custom_minimum_size = Vector2(112, 112)
	hp.heart = false  # orbe de vida ornamentado (kit), não mais coração
	hp.fill_color = Color("c1272d")
	hp.caption = "VIDA"
	hp.tooltip_text = "Vida"
	life_column.add_child(hp)
	var center_column: VBoxContainer = VBoxContainer.new()
	center_column.alignment = BoxContainer.ALIGNMENT_END
	bottom.add_child(center_column)
	identity = UIStyle.label("", 16, UIStyle.PAPER, true)
	identity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	identity.add_theme_color_override("font_shadow_color", UIStyle.INK)
	identity.add_theme_constant_override("shadow_offset_x", 1)
	identity.add_theme_constant_override("shadow_offset_y", 2)
	var plaque: PanelContainer = PanelContainer.new()
	plaque.add_theme_stylebox_override("panel", UIStyle.box(Color(0.06, 0.08, 0.11, 0.94), UIStyle.BRONZE_DARK, 6))
	plaque.add_child(identity)
	center_column.add_child(plaque)
	status_label = UIStyle.label("", 14, Color("e8a09a"))
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_column.add_child(status_label)
	xp = ProgressBar.new()
	xp.custom_minimum_size = Vector2(460, 7)
	xp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp.show_percentage = false
	xp.add_theme_stylebox_override("fill", UIStyle.box(Color("7fd4c1"), Color("7fd4c1"), 0))
	center_column.add_child(xp)
	var actions: HBoxContainer = HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	center_column.add_child(actions)
	var attack_button: Button = _icon_slot(SKILL_ICONS.attack, "1", "Atacar", attack_requested.emit.bind(false))
	actions.add_child(_slot_column(attack_button, "1"))
	for slot: int in 4:
		var button: Button = _icon_slot(SKILL_ICONS.van_corte, str(slot + 2), "Habilidade", skill_requested.emit.bind(slot))
		actions.add_child(_slot_column(button, str(slot + 2)))
		skill_buttons.append(button)
		last_skill_texts.append("")
	auto_button = _icon_slot(SKILL_ICONS.auto, "6", "Auto: desligado", _toggle_auto)
	actions.add_child(_slot_column(auto_button, "6"))
	flight_panel = VBoxContainer.new()
	bottom.add_child(flight_panel)
	flight_bar = Orb.new()
	flight_bar.custom_minimum_size = Vector2(112, 112)
	flight_bar.crescent = true
	flight_bar.fill_color = Color("2b6cb0")
	flight_bar.caption = "VIGOR"
	flight_bar.max_value = 100.0
	flight_bar.value = 100.0
	flight_bar.tooltip_text = "Vigor do voo"
	flight_panel.add_child(flight_bar)
	flight_label = UIStyle.label("Pronto · vigor 100%", 11, UIStyle.PAPER)
	flight_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	flight_panel.add_child(flight_label)
	flight_hint = UIStyle.label("Espaço pula · Espaço no ar: pulo duplo · segurar Espaço: planador · Shift desce", 12, UIStyle.MUTED)
	flight_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	flight_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	flight_hint.custom_minimum_size.x = 150
	flight_hint.hide()
	flight_panel.add_child(flight_hint)
	var home_button: Button = UIStyle.button("Voltar ao pouso", travel_requested.emit.bind("home"))
	home_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	home_button.offset_left = 16
	home_button.offset_right = 176
	home_button.offset_top = -92
	home_button.offset_bottom = -48
	add_child(home_button)
	var controls: Label = UIStyle.label("WASD mover · Espaço pular/duplo/planador · T alvo · E falar · M montar · I/P/N/C painéis · ESC fechar", 13, UIStyle.PAPER)
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	controls.offset_left = 16
	controls.offset_right = -16
	controls.offset_top = -38
	controls.offset_bottom = -8
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.add_theme_color_override("font_shadow_color", UIStyle.INK)
	controls.add_theme_constant_override("shadow_offset_x", 1)
	controls.add_theme_constant_override("shadow_offset_y", 2)
	add_child(controls)
	notice = UIStyle.label("Bem-vindo ao Pouso da Bruma. Explore as ruínas e cumpra seu primeiro contrato.", 17, UIStyle.PAPER)
	notice.anchor_left = 0.24
	notice.anchor_right = 0.76
	notice.anchor_top = 1.0
	notice.anchor_bottom = 1.0
	notice.offset_left = 0
	notice.offset_right = 0
	notice.offset_top = -260
	notice.offset_bottom = -220
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.add_theme_color_override("font_shadow_color", UIStyle.INK)
	notice.add_theme_constant_override("shadow_offset_x", 1)
	notice.add_theme_constant_override("shadow_offset_y", 2)
	add_child(notice)
	pane = PanelContainer.new()
	pane.anchor_left = 0.63
	pane.anchor_right = 1.0
	pane.anchor_top = 0.0
	pane.anchor_bottom = 1.0
	pane.offset_left = 0
	pane.offset_right = -16
	pane.offset_top = 68
	pane.offset_bottom = -206
	add_child(pane)
	_add_corners(pane)
	var pane_column: VBoxContainer = VBoxContainer.new()
	pane.add_child(pane_column)
	var pane_header: HBoxContainer = HBoxContainer.new()
	pane_column.add_child(pane_header)
	pane_title = UIStyle.label("", 20, UIStyle.GOLD, true)
	pane_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pane_header.add_child(pane_title)
	var pane_back: Button = UIStyle.button("← Voltar", close_panel)
	pane_back.custom_minimum_size = Vector2(104, 36)
	pane_header.add_child(pane_back)
	var pane_close: Button = UIStyle.button("✕", close_panel)
	pane_close.custom_minimum_size = Vector2(44, 36)
	pane_close.tooltip_text = "Fechar (ESC)"
	pane_header.add_child(pane_close)
	pane_column.add_child(UIStyle.separator())
	pane_scroll = ScrollContainer.new()
	pane_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pane_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pane_column.add_child(pane_scroll)
	pane_content = VBoxContainer.new()
	pane_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pane_scroll.add_child(pane_content)
	inventory = InventoryPanel.new()
	pane_content.add_child(inventory)
	inventory.configure(session, ICONS)
	inventory.tab_requested.connect(show_tab)
	summon = SummonPanel.new()
	pane_content.add_child(summon)
	summon.configure(session, ICONS)
	runes = RunePanelScript.new()
	pane_content.add_child(runes)
	runes.configure(session, ICONS)
	alchemy = AlchemyPanelScript.new()
	pane_content.add_child(alchemy)
	alchemy.configure(session, ICONS)
	creed = CreedPanelScript.new()
	pane_content.add_child(creed)
	creed.configure(session, ICONS)
	potion_panel = PotionPanelScript.new()
	pane_content.add_child(potion_panel)
	potion_panel.configure(session, ICONS)
	forge = ForgePanelScript.new()
	pane_content.add_child(forge)
	forge.configure(session, ICONS)
	skills_panel = SkillPanelScript.new()
	pane_content.add_child(skills_panel)
	skills_panel.configure(session, ICONS)
	character = VBoxContainer.new()
	pane_content.add_child(character)
	_build_character()
	collections = VBoxContainer.new()
	pane_content.add_child(collections)
	bounties = VBoxContainer.new()
	pane_content.add_child(bounties)
	milestones = VBoxContainer.new()
	pane_content.add_child(milestones)
	chronicle = VBoxContainer.new()
	pane_content.add_child(chronicle)
	help = VBoxContainer.new()
	pane_content.add_child(help)
	_build_help()
	intro_panel = PanelContainer.new()
	intro_panel.anchor_left = 0.27
	intro_panel.anchor_right = 0.73
	intro_panel.anchor_top = 0.22
	intro_panel.anchor_bottom = 0.78
	intro_panel.offset_left = 0
	intro_panel.offset_right = 0
	intro_panel.offset_top = 0
	intro_panel.offset_bottom = 0
	add_child(intro_panel)
	_add_corners(intro_panel)
	var intro_box: VBoxContainer = VBoxContainer.new()
	intro_panel.add_child(intro_box)
	intro_title = UIStyle.label("", 30, UIStyle.COPPER, true)
	intro_box.add_child(intro_title)
	intro_body = UIStyle.wrapped("")
	intro_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	intro_box.add_child(intro_body)
	intro_action = UIStyle.button("Despertar", _dismiss_intro)
	intro_box.add_child(intro_action)
	intro_panel.hide()
	session.changed.connect(refresh)
	session.message.connect(show_notice)
	refresh()
	close_panel()

func _pin(node: Control, left: float, top: float, right: float, bottom: float, wide: bool = false) -> void:
	add_child(node)
	if wide:
		node.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	node.offset_left = left
	node.offset_top = top
	node.offset_right = right
	node.offset_bottom = bottom

func _build_character() -> void:
	character.add_child(UIStyle.label("Seu juramento", 30, UIStyle.PAPER, true))
	character.add_child(UIStyle.wrapped("Duas classes iniciais, progressão independente. Troque no pouso, fora de combate. O restante do catálogo será ampliado nas próximas etapas."))
	for option: Dictionary in view.classes:
		var id: String = str(option.id)
		character.add_child(UIStyle.button(str(option.name), class_requested.emit.bind(id), ICONS.sword if id == "vanguard" else ICONS.bow))
		character.add_child(UIStyle.wrapped(str(option.description)))
	character.add_child(UIStyle.separator())
	stats_label = UIStyle.label("", 23, UIStyle.COPPER)
	character.add_child(stats_label)
	character.add_child(UIStyle.separator())
	character.add_child(UIStyle.label("Atributos", 24, UIStyle.PAPER, true))
	points_label = UIStyle.label("", 19, UIStyle.COPPER)
	character.add_child(points_label)
	for id: String in AttributeRules.IDS:
		var row: HBoxContainer = HBoxContainer.new()
		var name_label: Label = UIStyle.label(str(AttributeRules.DISPLAY_NAMES[id]), 18, UIStyle.PAPER)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		var value_label: Label = UIStyle.label("0", 18, UIStyle.COPPER)
		attribute_values[id] = value_label
		row.add_child(value_label)
		var add_button: Button = UIStyle.button("+", session.allocate_attribute.bind(id))
		add_button.custom_minimum_size = Vector2(48, 36)
		attribute_buttons[id] = add_button
		row.add_child(add_button)
		character.add_child(row)
	character.add_child(UIStyle.wrapped("Um ponto por nível, sem teto de nível. A maestria de combate sobe ao derrotar inimigos com a classe ativa. Runas e alquimia desbloqueiam no nível 55. O total disponível considera todos os níveis já conquistados nesta classe."))
	character.add_child(UIStyle.wrapped("O equipamento, os contratos ativos e as coleções somam bônus por origem, sem duplicar atributos ao reequipar."))
	character.add_child(UIStyle.label("Arte de desenvolvimento", 21, UIStyle.PAPER, true))
	character.add_child(UIStyle.wrapped("Vanguarda: IRON VAGABOND // The Nameless Swordsman por 6 (Atahan3D), CC BY 4.0; modelo otimizado, rig e animações adaptados localmente. Chefe: BRONTHAK // The Ironspike Bulwark por 6 (Atahan3D), CC BY 4.0; modelo otimizado, rig, lança e escudo integrados e animações adaptados localmente. Clipes Mesh2Motion CC0; ferramenta MIT. Criatura Creep Horror Creature por Goofy goober bird (Dinos10000), CC BY 4.0; reexportada e adaptada localmente. Demais humanoides e animações KayKit CC0. Montarias usam seis silhuetas procedurais originais, sem modelo externo. Fontes e créditos completos acompanham o jogo.\n\nPersonagens com AnimationTree e eventos de impacto. O Iron usa espada integrada; o Bronthak traz lança e escudo rígidos; equipamentos continuam concedendo os mesmos atributos, sem troca visual por item. Dobras de armadura e tecido ainda são limitações do protótipo. Patrulheiro continua provisório. Asas do planador e inclinação de voo são procedurais originais."))

func _build_help() -> void:
	var target: int = view.quest_target
	help.add_child(UIStyle.label("Prólogo jogável", 28, UIStyle.PAPER, true))
	help.add_child(UIStyle.wrapped("1. Siga para as ruínas.\n2. Selecione um alvo com T ou clique.\n3. Use ataque e as três habilidades; auto combate é opcional (tecla 5).\n4. Derrote %d inimigos e receba o contrato.\n5. Equipe e melhore itens.\n6. Invoque, combine duplicatas e ative contratos.\n7. Monte com M; Espaço pula, Espaço no ar dá pulo duplo e segurar Espaço abre o planador.\n8. Fale com aliados pela tecla E e receba contratos paralelos na aba Contratos.\n9. Siga até a Costa dos Ecos após o vale e salve para retomar." % target))
	help.add_child(UIStyle.separator())
	help.add_child(UIStyle.label("Escopo desta versão", 23, UIStyle.COPPER, true))
	help.add_child(UIStyle.wrapped("Vila, ruínas, vale, cripta e Costa dos Ecos; duas classes com três habilidades cada e graus evolutivos; loot, inventário, melhoria segura, forja, refinamento, invocação, combinação, garantia por falhas, coleções, runas, alquimia, credo e save. A Praça de Ashvale reúne seis NPCs: Vigia Iara abre contratos, Mestra Vael aprimora habilidades, Boticária Suri vende poções de vida e buffs, e Zelador Corvo abre o credo; Orin e Mael seguem no vale e na costa. Montarias ativas aceleram o deslocamento com M; o planador abre segurando Espaço após o pulo duplo, com recarga. Proficiência de combate evolui por classe; runas e alquimia desbloqueiam no nível 55; sem teto de nível. Após o nível 55, eventos locais alteram o mundo, inimigos escalam e a Arena das Cinzas, no altar da cripta, libera três ondas e metas persistentes na aba Metas. A aba Crônica registra o prólogo, os oito capítulos e o epílogo; o nome da região aparece no topo ao cruzar cada marco."))
	help.add_child(UIStyle.label("Etapas seguintes", 23, UIStyle.COPPER, true))
	help.add_child(UIStyle.wrapped("Ampliação de classes e avanços, alquimia completa, novas regiões e dungeons. Depois: infusão, potencial, espíritos, cartas, transcendência e forja avançada. Sistemas online requerem servidor separado."))
	help.add_child(UIStyle.separator())
	help.add_child(UIStyle.wrapped("Design inspirado em sistemas públicos de Night Crows. Código, interface, ícones, nomes e balanceamento próprios; modelos e animações de fontes licenciadas. Nenhum asset do cliente original foi usado."))
	help.add_child(UIStyle.wrapped("Taxas e fórmulas são do protótipo. Não representam dados extraídos de Night Crows. Não há pagamentos, login ou serviços externos."))

func show_tab(tab: String) -> void:
	if current_tab == tab and pane.visible:
		close_panel()
		return
	current_tab = tab
	pane.show()
	if pane_title != null:
		pane_title.text = tab.to_upper()
	_layout_tutorial()
	inventory.visible = tab == "Inventário"
	summon.visible = tab == "Invocação"
	runes.visible = tab == "Runas"
	alchemy.visible = tab == "Alquimia"
	creed.visible = tab == "Credo"
	potion_panel.visible = tab == "Poções"
	forge.visible = tab == "Forja"
	skills_panel.visible = tab == "Habilidades"
	character.visible = tab == "Personagem"
	collections.visible = tab == "Coleções"
	bounties.visible = tab == "Contratos"
	milestones.visible = tab == "Metas"
	chronicle.visible = tab == "Crônica"
	help.visible = tab == "Ajuda"
	pane_scroll.scroll_vertical = 0

func _on_navigation_selected(id: int) -> void:
	if id >= 0 and id < NAV_TABS.size():
		show_tab(NAV_TABS[id])

func close_panel() -> void:
	pane.hide()
	current_tab = ""
	_layout_tutorial()

func _layout_tutorial() -> void:
	# Banner do tutorial nunca fica sob o painel lateral aberto.
	if tutorial_panel == null:
		return
	tutorial_panel.anchor_right = 0.60 if pane.visible else 0.74

func open_service(service: String) -> void:
	match service:
		"skills":
			show_tab("Habilidades")
		"potions":
			show_tab("Poções")
		"buffs":
			show_tab("Credo")
		"missions":
			show_tab("Contratos")

func refresh() -> void:
	view = session.view()
	wallet.text = "● %d ouro   ◆ %d selos   ▲ %d minérios" % [view.gold, view.tickets, view.materials]
	if view.character_name.is_empty():
		identity.text = "%s · nível %d" % [view.class_title, view.level]
	else:
		identity.text = "%s · %s · nível %d" % [view.character_name, view.class_title, view.level]
	subtitle.text = "EPÍLOGO · OFFLINE" if view.campaign_complete else "CAPÍTULO %d/%d · OFFLINE" % [view.quest_step, view.quest_total]
	for chapter: Dictionary in view.chapters:
		if str(chapter.get("id", "")) != view.quest_id:
			continue
		var speaker: String = str(chapter.get("speaker", ""))
		if not speaker.is_empty():
			subtitle.text += " · %s: %s" % ["ENTREGA" if view.claim_enabled else "NPC", speaker]
		break
	xp.max_value = view.xp_required
	xp.value = view.xp_current
	stats_label.text = "Ataque %d\nDefesa %d\nVida máxima %d\nMaestria %d · %d/%d" % [view.attack, view.defense, view.health, view.proficiency_level, view.proficiency_xp, view.proficiency_required_xp]
	points_label.text = "Pontos disponíveis: %d" % view.available_points
	for id: String in attribute_values:
		attribute_values[id].text = str(int(view.attributes.get(id, 0)))
		attribute_buttons[id].disabled = view.available_points <= 0
	tutorial_panel.visible = view.tutorial_active
	if view.tutorial_active:
		tutorial_title_label.text = "★ " + view.tutorial_title
		tutorial_text_label.text = view.tutorial_text
	quest_title.text = "%d/%d · %s" % [view.quest_step, view.quest_total, view.quest_title]
	quest.text = view.quest_text
	travel_button.text = "Retornar ao NPC" if view.claim_enabled else view.travel_label
	travel_button.tooltip_text = "Ir ao objetivo, lutar até concluí-lo e retornar ao NPC da missão."
	claim.disabled = not view.claim_enabled
	var side_lines: Array[String] = []
	for bounty: Dictionary in view.side_contracts:
		if bool(bounty.claimed):
			continue
		var mark: String = "◆ ENTREGA · " if bool(bounty.claimable) else "• "
		side_lines.append("%s%s · %d/%d" % [mark, str(bounty.title), int(bounty.kills), int(bounty.target)])
		if side_lines.size() >= 3:
			break
	side_quests.text = "\n".join(side_lines)
	xp.tooltip_text = "%d / %d XP" % [view.xp_current, xp.max_value]
	var count: int = view.collection_contracts + view.collection_items
	if count != collection_count:
		collection_count = count
		_refresh_collections()
	_refresh_bounties()
	_refresh_milestones()
	_refresh_chronicle()
	var beat: String = ""
	if view.campaign_complete and not view.epilogue_seen:
		beat = "epilogue"
	elif not view.prologue_seen:
		beat = "prologue"
	_show_intro(beat)

func _refresh_bounties() -> void:
	UIStyle.clear(bounties)
	bounties.add_child(UIStyle.label("Contratos secundários", 25, UIStyle.PAPER, true))
	bounties.add_child(UIStyle.wrapped("Aldeões registram caçadas paralelas. O progresso conta abates do arquétipo indicado, independentemente da cadeia principal."))
	for bounty: Dictionary in view.side_contracts:
		var row: Label = UIStyle.label("%s · %d/%d" % [str(bounty.title), int(bounty.kills), int(bounty.target)], 20, UIStyle.COPPER)
		bounties.add_child(row)
		var detail: String = str(bounty.description) + "\nDado por %s · recompensa %d ouro, %d materiais" % [str(bounty.giver), int(bounty.reward_gold), int(bounty.reward_materials)]
		bounties.add_child(UIStyle.wrapped(detail))
		if bool(bounty.claimed):
			bounties.add_child(UIStyle.label("Cumprido", 18, UIStyle.GREEN))
		else:
			var claim_button: Button = UIStyle.button("Receber contrato", session.claim_side_contract.bind(str(bounty.id)))
			claim_button.disabled = not bool(bounty.claimable)
			bounties.add_child(claim_button)
		bounties.add_child(UIStyle.separator())

func _refresh_milestones() -> void:
	UIStyle.clear(milestones)
	milestones.add_child(UIStyle.label("Metas de longo prazo", 25, UIStyle.PAPER, true))
	milestones.add_child(UIStyle.wrapped("A Arena das Cinzas fica no altar da cripta do vale: aproxime-se e use E após o nível 55. Vitórias: %d." % view.arena_clears))
	for milestone: Dictionary in view.milestones:
		var row: Label = UIStyle.label("%s · %d/%d" % [str(milestone.title), int(milestone.value), int(milestone.target)], 20, UIStyle.COPPER)
		milestones.add_child(row)
		milestones.add_child(UIStyle.wrapped(str(milestone.description)))
		if bool(milestone.claimed):
			milestones.add_child(UIStyle.label("Cumprida", 18, UIStyle.GREEN))
		else:
			var claim_button: Button = UIStyle.button("Receber meta", session.claim_milestone.bind(str(milestone.id)))
			claim_button.disabled = not bool(milestone.claimable)
			milestones.add_child(claim_button)
		milestones.add_child(UIStyle.separator())

func _refresh_chronicle() -> void:
	UIStyle.clear(chronicle)
	chronicle.add_child(UIStyle.label("Crônica do Portador", 25, UIStyle.PAPER, true))
	if not view.prologue_text.is_empty():
		chronicle.add_child(UIStyle.label(view.prologue_title, 20, UIStyle.COPPER))
		chronicle.add_child(UIStyle.wrapped(view.prologue_text))
	chronicle.add_child(UIStyle.separator())
	for chapter: Dictionary in view.chapters:
		var status: String = str(chapter.get("status", "locked"))
		var heading: String = "Capítulo %d · %s" % [int(chapter.get("index", 0)), str(chapter.get("title", ""))]
		var color: Color = UIStyle.MUTED if status == "locked" else UIStyle.COPPER
		chronicle.add_child(UIStyle.label(heading, 20, color))
		if status == "locked":
			chronicle.add_child(UIStyle.wrapped("Selo ainda oculto."))
			continue
		var speaker: String = str(chapter.get("speaker", ""))
		if not speaker.is_empty():
			chronicle.add_child(UIStyle.label(speaker, 17, UIStyle.MUTED))
		chronicle.add_child(UIStyle.wrapped(str(chapter.get("brief", ""))))
		var progress_text: String = "Concluído" if status == "claimed" else "Em curso · %d/%d" % [int(chapter.get("progress", 0)), int(chapter.get("target", 1))]
		chronicle.add_child(UIStyle.label(progress_text, 17, UIStyle.GREEN if status == "claimed" else UIStyle.PAPER))
		chronicle.add_child(UIStyle.separator())
	chronicle.add_child(UIStyle.separator())
	chronicle.add_child(UIStyle.label("Gente de Ashvale", 25, UIStyle.PAPER, true))
	for npc: Dictionary in view.npc_stories:
		chronicle.add_child(UIStyle.label("%s · %s" % [str(npc.name), str(npc.title)], 20, UIStyle.COPPER))
		chronicle.add_child(UIStyle.wrapped(str(npc.story)))
	if view.campaign_complete:
		chronicle.add_child(UIStyle.label(view.epilogue_title, 20, UIStyle.COPPER))
		chronicle.add_child(UIStyle.wrapped(view.epilogue_text))

func _show_intro(beat: String) -> void:
	if beat == intro_beat:
		return
	intro_beat = beat
	if beat.is_empty():
		intro_panel.hide()
		return
	intro_title.text = view.epilogue_title if beat == "epilogue" else view.prologue_title
	intro_body.text = view.epilogue_text if beat == "epilogue" else view.prologue_text
	intro_action.text = view.epilogue_action if beat == "epilogue" else view.prologue_action
	intro_panel.show()

func _dismiss_intro() -> void:
	if intro_beat.is_empty():
		return
	session.mark_story(intro_beat)
	intro_beat = ""
	intro_panel.hide()

func show_region(name: String) -> void:
	var text: String = "· %s ·" % name
	if region_label.text == text and region_timer > 0.0:
		return
	region_label.text = text
	minimap_region.text = name
	region_label.visible = true
	region_label.modulate.a = 1.0
	region_timer = 4.0

func _refresh_collections() -> void:
	UIStyle.clear(collections)
	collections.add_child(UIStyle.label("Arquivo dos juramentos", 25, UIStyle.PAPER, true))
	collections.add_child(UIStyle.wrapped("Contratos: %d/%d · +%d ataque\nItens: %d/%d · +%d ataque\nPrimeiras cópias são registradas uma vez. Contratos não são consumidos; itens registrados no inventário são consumidos." % [view.collection_contracts, view.total_contracts, view.collection_contract_bonus, view.collection_items, view.total_items, view.collection_item_bonus]))
	for contract: Dictionary in view.contracts:
		var found: bool = bool(contract.found)
		var row: Label = UIStyle.label(("Registrado · " if found else "Não descoberto · ") + str(contract.name), 18, GameCatalog.RARITY_COLORS[int(contract.rarity)] if found else UIStyle.MUTED)
		collections.add_child(row)
	collections.add_child(UIStyle.separator())
	for item: Dictionary in view.items:
		var found: bool = bool(item.found)
		collections.add_child(UIStyle.label(("Registrado · " if found else "Pendente · ") + str(item.name), 18, UIStyle.GREEN if found else UIStyle.MUTED))

func show_notice(text: String) -> void:
	notice.text = text
	notice.modulate.a = 1.0
	notice_timer = 7.0
	notice.visible = not dialogue_active

func set_dialogue_active(active: bool) -> void:
	dialogue_active = active
	if active:
		notice_timer = 0.0
		notice.hide()
	else:
		notice.visible = notice_timer > 0.0

func update_health(current: int, maximum: int) -> void:
	hp.max_value = maximum
	hp.value = current
	hp.tooltip_text = "%d / %d vida" % [current, maximum]

func update_target(text: String) -> void:
	target_label.text = text

func update_status(text: String) -> void:
	status_label.text = text
	status_label.visible = not text.is_empty()

func update_flight(flying: bool, stamina_ratio: float, cooldown: float, state_name: String) -> void:
	if flight_bar == null:
		return
	var ratio: float = clampf(stamina_ratio, 0.0, 1.0)
	flight_bar.value = ratio * 100.0
	var color: Color = Color("2b6cb0")
	if ratio < 0.3:
		color = UIStyle.RED
	elif ratio < 0.6:
		color = UIStyle.COPPER
	flight_bar.fill_color = color
	if flying:
		flight_label.text = "%s · vigor %d%%" % [state_name, roundi(ratio * 100.0)]
		flight_hint.text = "Shift desce · solte o Espaço para recolher"
	elif cooldown > 0.0:
		flight_label.text = "Recompondo · %.1f s" % cooldown
		flight_hint.text = "Aguarde para abrir o planador novamente"
	else:
		flight_label.text = "Pronto · vigor %d%%" % roundi(ratio * 100.0)
		flight_hint.text = "Espaço pula · Espaço no ar: pulo duplo · segurar Espaço: planador · Shift desce"

func update_skills(entries: Array) -> void:
	for slot: int in skill_buttons.size():
		var button: Button = skill_buttons[slot]
		if slot >= entries.size():
			button.visible = false
			continue
		button.visible = true
		var entry: Dictionary = entries[slot]
		var key: int = slot + 2
		var seconds: int = ceili(float(entry.get("cooldown", 0.0)))
		var unlocked: bool = bool(entry.get("unlocked", true))
		var text: String
		if not unlocked:
			text = "Nv %d" % int(entry.get("unlock_level", 1))
		elif seconds > 0:
			text = "%ds" % seconds
		else:
			text = ""
		button.disabled = seconds > 0 or not unlocked
		button.icon = SKILL_ICONS.get(str(entry.get("id", "")), ICONS.skill)
		var rarity_colors: Array[Color] = [Color.WHITE, Color(0.75, 0.85, 1.2), Color(1.05, 0.8, 1.3), Color(1.35, 1.1, 0.65)]
		button.modulate = Color(0.45, 0.45, 0.5) if not unlocked else rarity_colors[clampi(int(entry.get("rarity", 0)), 0, 3)]
		if text != last_skill_texts[slot]:
			last_skill_texts[slot] = text
			button.text = text
		var tooltip: String = "%d · %s · recarga %.1f s" % [key, str(entry.get("name", "")), float(entry.get("cooldown_max", 0.0))]
		if not unlocked:
			tooltip += " · desbloqueia no nível %d" % int(entry.get("unlock_level", 1))
		elif seconds > 0:
			tooltip += " · em recarga"
		button.tooltip_text = tooltip

func _toggle_auto() -> void:
	auto_enabled = not auto_enabled
	auto_button.tooltip_text = "6 · Auto: ligado" if auto_enabled else "6 · Auto: desligado"
	auto_button.modulate = Color(1.25, 1.15, 0.8) if auto_enabled else Color.WHITE
	auto_requested.emit(auto_enabled)

func _save() -> void:
	session.save_now()

func _return_to_menu() -> void:
	session.save_now()
	menu_requested.emit()

func _claim() -> void:
	session.claim_quest()

func _travel_quest() -> void:
	quest_follow_requested.emit(view.travel_target)

func _process(delta: float) -> void:
	if notice_timer > 0:
		notice_timer -= delta
		if notice_timer < 1:
			notice.modulate.a = maxf(0.0, notice_timer)
	if region_timer > 0.0:
		region_timer -= delta
		if region_timer < 1.0:
			region_label.modulate.a = maxf(0.0, region_timer)
		if region_timer <= 0.0:
			region_timer = 0.0
			region_label.visible = false
