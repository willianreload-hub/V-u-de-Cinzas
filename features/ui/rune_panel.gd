class_name RunePanel
extends VBoxContainer

const CampaignViewModel = preload("res://features/progression/campaign_view.gd")

var session: GameSession
var view: CampaignViewModel
var icons: Dictionary
var status: Label
var list: VBoxContainer

func configure(play: GameSession, textures: Dictionary) -> void:
	session = play
	view = play.view()
	icons = textures
	add_child(UIStyle.label("Runas do juramento", 27, UIStyle.PAPER, true))
	add_child(UIStyle.wrapped("Runas ocupam espaços fixos e somam bônus permanentes enquanto equipadas. Desbloqueiam no nível 55, sem teto de nível. Cada runa é item único: cópias extras ficam guardadas."))
	status = UIStyle.label("", 19, UIStyle.COPPER)
	add_child(status)
	add_child(UIStyle.separator())
	list = VBoxContainer.new()
	add_child(list)
	session.changed.connect(refresh)
	refresh()

func refresh() -> void:
	view = session.view()
	status.text = "Nível %d · %d/%d espaços · %s" % [view.level, view.equipped_runes.size(), view.rune_slots, "runas ativas" if view.runes_unlocked else "desbloqueia no nível %d" % view.runes_unlock_level]
	UIStyle.clear(list)
	var found: bool = false
	for row: Dictionary in view.runes:
		if int(row.count) <= 0:
			continue
		found = true
		var equipped: bool = bool(row.equipped)
		var button: Button = UIStyle.button("%s ×%d%s" % [str(row.name), int(row.count), " · equipada" if equipped else " · equipar"], _toggle.bind(str(row.id)), icons.crystal)
		button.add_theme_color_override("font_color", GameCatalog.RARITY_COLORS[int(row.rarity)])
		var requirements_met: bool = view.runes_unlocked and (equipped or view.equipped_runes.size() < view.rune_slots)
		button.disabled = not requirements_met
		button.tooltip_text = "%s · %s\n%s" % [GameCatalog.RARITIES[int(row.rarity)], str(row.description), "Runas desbloqueiam no nível %d." % view.runes_unlock_level if not view.runes_unlocked else "Clique para %s." % ("guardar" if equipped else "equipar")]
		list.add_child(button)
	if not found:
		list.add_child(UIStyle.wrapped("Nenhuma runa no acervo. O Guardião do juramento entrega uma runa ao ser derrotado."))

func _toggle(id: String) -> void:
	if view.equipped_runes.has(id):
		session.unequip_rune(id)
	else:
		session.equip_rune(id)
