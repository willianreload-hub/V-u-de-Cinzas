class_name CreedPanel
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
	add_child(UIStyle.label("Credo dos sobreviventes", 27, UIStyle.PAPER, true))
	add_child(UIStyle.wrapped("Cada credo é um voto permanente que soma atributos em todos os graus. Fortalecer um voto consome ouro e minérios; o custo cresce a cada grau. Votos diferentes desbloqueiam em níveis diferentes e nunca são perdidos."))
	status = UIStyle.label("", 19, UIStyle.COPPER)
	add_child(status)
	add_child(UIStyle.separator())
	list = VBoxContainer.new()
	add_child(list)
	session.changed.connect(refresh)
	refresh()

func refresh() -> void:
	view = session.view()
	var strengthened: int = 0
	for row: Dictionary in view.creed:
		if int(row.rank) > 0:
			strengthened += 1
	status.text = "Nível %d · %d/%d credos fortalecidos" % [view.level, strengthened, view.creed.size()]
	UIStyle.clear(list)
	for row: Dictionary in view.creed:
		var rank: int = int(row.rank)
		var max_rank: int = int(row.max_rank)
		var button: Button = UIStyle.button("%s · grau %d/%d" % [str(row.name), rank, max_rank], _upgrade.bind(str(row.id)), icons.sigil)
		button.add_theme_color_override("font_color", UIStyle.COPPER if rank > 0 else UIStyle.PAPER)
		button.disabled = bool(row.maxed) or not bool(row.unlocked) or view.gold < int(row.gold) or view.materials < int(row.materials)
		var detail: String = str(row.description)
		if bool(row.maxed):
			detail += "\nGrau máximo alcançado."
		elif not bool(row.unlocked):
			detail += "\nDesbloqueia no nível %d." % int(row.unlock_level)
		else:
			detail += "\nPróximo grau: %d ouro + %d minérios." % [int(row.gold), int(row.materials)]
		button.tooltip_text = detail
		list.add_child(button)

func _upgrade(id: String) -> void:
	session.upgrade_creed(id)
