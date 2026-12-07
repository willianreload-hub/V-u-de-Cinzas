class_name SkillPanel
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
	add_child(UIStyle.label("Habilidades da classe", 27, UIStyle.PAPER, true))
	add_child(UIStyle.wrapped("Cada classe possui três habilidades com recargas independentes. Teclas 2, 3 e 4 executam as habilidades na ordem da barra. Elevar o grau custa ouro e minérios e amplia o dano; o desbloqueio depende do nível da classe ativa."))
	status = UIStyle.label("", 19, UIStyle.COPPER)
	add_child(status)
	add_child(UIStyle.separator())
	list = VBoxContainer.new()
	add_child(list)
	add_child(UIStyle.wrapped("A habilidade de cura do Vanguarda exige um alvo para o golpe, mas recupera vida assim que é executada. A Marca do caçador do Patrulheiro sempre acerta criticamente."))
	session.changed.connect(refresh)
	refresh()

func refresh() -> void:
	view = session.view()
	status.text = "%s · nível %d · graus evoluem até 5" % [view.class_title, view.level]
	UIStyle.clear(list)
	for row: Dictionary in view.skills:
		var button: Button = UIStyle.button("%s · grau %d/%d · %d ouro + %d minérios" % [str(row.name), int(row.rank), int(row.max_rank), int(row.gold), int(row.materials)], _upgrade.bind(str(row.id)), icons.get(str(row.icon), icons.skill))
		button.disabled = not bool(row.unlocked) or bool(row.maxed) or view.gold < int(row.gold) or view.materials < int(row.materials)
		var detail: String = "%s\nMultiplicador atual: %.2f× · recarga %.1f s" % [str(row.description), float(row.factor), float(row.cooldown)]
		if not bool(row.unlocked):
			detail += "\nDesbloqueia no nível %d." % int(row.unlock_level)
		elif bool(row.maxed):
			detail += "\nGrau máximo alcançado."
		else:
			detail += "\nPróximo grau: %d ouro + %d minérios." % [int(row.gold), int(row.materials)]
		button.tooltip_text = detail
		list.add_child(button)

func _upgrade(id: String) -> void:
	session.upgrade_skill(id)
