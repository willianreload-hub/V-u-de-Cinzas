class_name UIStyle
extends RefCounted

const INK: Color = Color("0b151d")
const STEEL: Color = Color("152734")
const COPPER: Color = Color("c9a269")
const BRONZE_DARK: Color = Color("7a5f3a")
const GOLD: Color = Color("e8c98a")
const PAPER: Color = Color("e0d5bc")
const MUTED: Color = Color("96adb8")
const GREEN: Color = Color("80b8a3")
const RED: Color = Color("c97970")
const DISPLAY: Font = preload("res://assets/fonts/cinzel.ttf")
const BODY: Font = preload("res://assets/fonts/source_sans.ttf")
const HEAVY_FRAME: Texture2D = preload("res://assets/ui/frames/heavy_frame.png")
const ORB_RING: Texture2D = preload("res://assets/ui/frames/orb_ring.png")

static func box(color: Color, border: Color = BRONZE_DARK, margin: int = 12) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(2)
	style.set_content_margin_all(margin)
	style.set_corner_radius_all(2)
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 4
	style.shadow_offset = Vector2(0, 2)
	return style

static func panel_box(margin: int = 20) -> StyleBoxTexture:
	# Moldura pesada própria (metal negro, bronze, caveiras nos cantos),
	# 9-slice: cantos não deformam em nenhuma resolução.
	var style: StyleBoxTexture = StyleBoxTexture.new()
	style.texture = HEAVY_FRAME
	style.texture_margin_left = 76
	style.texture_margin_top = 76
	style.texture_margin_right = 76
	style.texture_margin_bottom = 76
	style.set_content_margin_all(maxi(margin, 56))
	style.modulate_color = Color(1, 1, 1, 0.97)
	return style

static func heavy_box(margin: int = 10) -> StyleBoxFlat:
	# Versão compacta do visual pesado para barras/painéis pequenos,
	# onde a moldura 9-slice com caveiras esmagaria o conteúdo.
	var style: StyleBoxFlat = box(Color(0.04, 0.045, 0.06, 0.95), Color("8a6a3b"), margin)
	style.set_border_width_all(3)
	style.border_blend = true
	return style

static func build_theme() -> Theme:
	var theme: Theme = Theme.new()
	theme.default_font = BODY
	theme.default_font_size = 19
	theme.set_color("font_color", "Label", PAPER)
	theme.set_color("font_color", "Button", PAPER)
	theme.set_color("font_hover_color", "Button", Color.WHITE)
	theme.set_color("font_disabled_color", "Button", Color("607681"))
	theme.set_stylebox("normal", "Button", box(Color(0.07, 0.09, 0.12, 0.94)))
	theme.set_stylebox("hover", "Button", box(Color(0.11, 0.13, 0.17, 0.96), GOLD))
	theme.set_stylebox("pressed", "Button", box(Color(0.20, 0.15, 0.09, 0.96), GOLD))
	theme.set_stylebox("disabled", "Button", box(Color(0.05, 0.06, 0.08, 0.85), Color("4a4033")))
	theme.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), PAPER, 0))
	theme.set_stylebox("panel", "PanelContainer", panel_box())
	theme.set_stylebox("panel", "PopupMenu", panel_box(12))
	theme.set_stylebox("background", "ProgressBar", box(Color("102129"), Color("304853"), 0))
	theme.set_stylebox("fill", "ProgressBar", box(GREEN, GREEN, 0))
	theme.set_color("font_color", "ProgressBar", PAPER)
	theme.set_font("font", "TooltipLabel", BODY)
	theme.set_font_size("font_size", "TooltipLabel", 17)
	theme.set_stylebox("panel", "TooltipPanel", box(INK, COPPER))
	theme.set_constant("separation", "VBoxContainer", 10)
	theme.set_constant("separation", "HBoxContainer", 10)
	theme.set_constant("h_separation", "GridContainer", 8)
	theme.set_constant("v_separation", "GridContainer", 8)
	theme.set_stylebox("scroll", "VScrollBar", box(Color(0.05, 0.05, 0.07, 0.9), BRONZE_DARK, 0))
	theme.set_stylebox("grabber", "VScrollBar", box(Color("7a1d22"), GOLD, 0))
	theme.set_stylebox("grabber_highlight", "VScrollBar", box(Color("a1272d"), GOLD, 0))
	theme.set_stylebox("grabber_pressed", "VScrollBar", box(Color("c1272d"), GOLD, 0))
	theme.set_constant("separation", "ScrollContainer", 6)
	return theme

static func label(text: String, size: int = 19, color: Color = PAPER, display: bool = false) -> Label:
	var node: Label = Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	if display:
		node.add_theme_font_override("font", DISPLAY)
	return node

static func button(text: String, callback: Callable, icon: Texture2D = null) -> Button:
	var node: Button = Button.new()
	node.text = text
	node.custom_minimum_size.y = 44
	node.pressed.connect(callback)
	if icon != null:
		node.icon = icon
		node.custom_minimum_size.x = BODY.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 64
		node.expand_icon = true
		node.add_theme_constant_override("icon_max_width", 28)
	return node

static func wrapped(text: String, color: Color = MUTED) -> Label:
	var node: Label = label(text, 18, color)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return node

static func clear(node: Node) -> void:
	for child: Node in node.get_children():
		node.remove_child(child)
		child.queue_free()

static func separator() -> HSeparator:
	var separator: HSeparator = HSeparator.new()
	separator.add_theme_stylebox_override("separator", box(Color("40505a"), Color("40505a"), 0))
	return separator
