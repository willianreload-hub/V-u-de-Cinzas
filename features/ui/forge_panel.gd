class_name ForgePanel
extends VBoxContainer

const CampaignViewModel = preload("res://features/progression/campaign_view.gd")

var session: GameSession
var view: CampaignViewModel
var icons: Dictionary
var status: Label
var recipes: VBoxContainer
var items: VBoxContainer

func configure(play: GameSession, textures: Dictionary) -> void:
	session = play
	view = play.view()
	icons = textures
	add_child(UIStyle.label("Forja do pouso", 27, UIStyle.PAPER, true))
	add_child(UIStyle.wrapped("Receitas transformam ouro e minérios em equipamento novo na bolsa. O refinamento fortalece uma peça já existente em até cinco graus, somando atributos permanentes àquela instância."))
	status = UIStyle.label("", 19, UIStyle.COPPER)
	add_child(status)
	add_child(UIStyle.separator())
	add_child(UIStyle.label("Receitas", 22, UIStyle.PAPER, true))
	recipes = VBoxContainer.new()
	add_child(recipes)
	add_child(UIStyle.separator())
	add_child(UIStyle.label("Refinamento", 22, UIStyle.PAPER, true))
	add_child(UIStyle.wrapped("Armas ganham +2 de ataque por grau; armaduras ganham +1 de defesa por grau. O custo cresce a cada grau."))
	items = VBoxContainer.new()
	add_child(items)
	session.changed.connect(refresh)
	refresh()

func refresh() -> void:
	view = session.view()
	status.text = "Nível %d · %d/%d espaços na bolsa" % [view.level, view.bag_count, view.bag_capacity]
	UIStyle.clear(recipes)
	for row: Dictionary in view.crafting:
		var button: Button = UIStyle.button("%s · %d ouro + %d minérios" % [str(row.name), int(row.gold), int(row.materials)], _craft.bind(str(row.id)), icons.crystal)
		button.disabled = not bool(row.unlocked) or view.gold < int(row.gold) or view.materials < int(row.materials) or view.bag_count >= view.bag_capacity
		button.tooltip_text = "%s\n%s" % [str(row.item), "Desbloqueia no nível %d." % int(row.unlock_level) if not bool(row.unlocked) else ("Bolsa cheia." if view.bag_count >= view.bag_capacity else "Forja uma nova instância de %s." % str(row.item))]
		recipes.add_child(button)
	UIStyle.clear(items)
	for row: Dictionary in view.owned_items:
		var rank: int = int(row.refinement)
		var button: Button = UIStyle.button("%s · refinamento %d/%d" % [str(row.name), rank, view.refine_max], _refine.bind(int(row.uid)), icons.get(str(row.icon), icons.crystal))
		button.disabled = bool(row.refine_maxed) or view.gold < int(row.refine_gold) or view.materials < int(row.refine_materials)
		button.tooltip_text = "Grau máximo alcançado." if bool(row.refine_maxed) else "Próximo grau custa %d ouro + %d minérios." % [int(row.refine_gold), int(row.refine_materials)]
		items.add_child(button)

func _craft(id: String) -> void:
	session.craft(id)

func _refine(uid: int) -> void:
	session.refine(uid)
