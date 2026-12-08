class_name PotionPanel
extends VBoxContainer

const CampaignViewModel = preload("res://features/progression/campaign_view.gd")

var session: GameSession
var view: CampaignViewModel
var icons: Dictionary
var status: Label
var list: VBoxContainer
var tick: float = 0.0

func configure(play: GameSession, textures: Dictionary) -> void:
	session = play
	view = play.view()
	icons = textures
	add_child(UIStyle.label("Boticária Suri — poções", 27, UIStyle.PAPER, true))
	add_child(UIStyle.wrapped("Compre poções com ouro e beba quando precisar. Poções de vida curam na hora; poções de buff duram alguns minutos e apenas uma fica ativa por vez."))
	status = UIStyle.label("", 19, UIStyle.COPPER)
	add_child(status)
	add_child(UIStyle.separator())
	list = VBoxContainer.new()
	add_child(list)
	add_child(UIStyle.wrapped("O estoque fica gravado no personagem ativo. Poções de buff não se acumulam: beber outra substitui o efeito anterior."))
	session.changed.connect(refresh)
	refresh()

func _process(delta: float) -> void:
	if not visible:
		return
	tick += delta
	if tick < 1.0:
		return
	tick = 0.0
	_update_status()

func refresh() -> void:
	view = session.view()
	_update_status()
	UIStyle.clear(list)
	for row: Dictionary in view.potions:
		var id: String = str(row.id)
		var heading: HBoxContainer = HBoxContainer.new()
		var icon_rect: TextureRect = TextureRect.new()
		icon_rect.texture = icons.get(str(row.icon), icons.crystal)
		icon_rect.custom_minimum_size = Vector2(44, 44)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		heading.add_child(icon_rect)
		heading.add_child(UIStyle.label("%s ×%d" % [str(row.name), int(row.count)], 20, UIStyle.PAPER, true))
		list.add_child(heading)
		var detail: String = str(row.description)
		if bool(row.active):
			detail += "\nEfeito ativo."
		list.add_child(UIStyle.wrapped(detail))
		var actions: HBoxContainer = HBoxContainer.new()
		var buy: Button = UIStyle.button("Comprar · %d ouro" % int(row.gold), _buy.bind(id), icons.get(str(row.icon), icons.crystal))
		buy.disabled = view.gold < int(row.gold)
		buy.tooltip_text = "Adiciona uma unidade ao estoque."
		actions.add_child(buy)
		var drink: Button = UIStyle.button("Beber ×%d" % int(row.count), _drink.bind(id), icons.get(str(row.icon), icons.crystal))
		drink.disabled = int(row.count) <= 0
		drink.tooltip_text = str(row.description)
		actions.add_child(drink)
		list.add_child(actions)
		list.add_child(UIStyle.separator())

func _update_status() -> void:
	var line: String = "Ouro: %d" % view.gold
	if not view.potion_buff_id.is_empty():
		var remaining: int = view.potion_buff_until - int(Time.get_unix_time_from_system())
		if remaining > 0:
			var name: String = view.potion_buff_id
			for row: Dictionary in view.potions:
				if str(row.id) == view.potion_buff_id:
					name = str(row.name)
					break
			line += " · %s ativa · %d:%02d" % [name, int(remaining / 60), remaining % 60]
	status.text = line

func _buy(id: String) -> void:
	session.buy_potion(id)

func _drink(id: String) -> void:
	session.drink_potion(id)
