class_name UIStyle
extends RefCounted

const INK: Color = Color("0b151d")
const STEEL: Color = Color("152734")
const COPPER: Color = Color("bf946c")
const PAPER: Color = Color("e0d5bc")
const MUTED: Color = Color("96adb8")
const GREEN: Color = Color("80b8a3")
const RED: Color = Color("c97970")
const DISPLAY: Font = preload("res://assets/fonts/cinzel.ttf")
const BODY: Font = preload("res://assets/fonts/source_sans.ttf")

static func box(color: Color, border: Color = Color("40525c"), margin: int = 12) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(1)
	style.set_content_margin_all(margin)
	style.set_corner_radius_all(3)
	return style

static func build_theme() -> Theme:
	var theme: Theme = Theme.new()
	theme.default_font = BODY
	theme.default_font_size = 19
	theme.set_color("font_color", "Label", PAPER)
	theme.set_color("font_color", "Button", PAPER)
	theme.set_color("font_hover_color", "Button", Color.WHITE)
	theme.set_color("font_disabled_color", "Button", Color("607681"))
	theme.set_stylebox("normal", "Button", box(STEEL))
	theme.set_stylebox("hover", "Button", box(Color("233a47"), COPPER))
	theme.set_stylebox("pressed", "Button", box(Color("35505b"), COPPER))
	theme.set_stylebox("disabled", "Button", box(Color("11212b")))
	theme.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), PAPER, 0))
	theme.set_stylebox("panel", "PanelContainer", box(Color(0.04, 0.08, 0.11, 0.96), Color("566169"), 20))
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
