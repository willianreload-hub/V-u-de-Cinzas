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
	add_child(UIStyle.wrapped("Oito habilidades por classe: compre com ouro, forje com minérios ou receba em missões. Equipe até 4 na barra (teclas 2–5; Auto na 6). Raridade amplia o dano: Normal, Rara, Épica e Lendária. Grau 1–5 com ouro e minérios."))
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
	status.text = "%s · nível %d · %d ouro · %d minérios" % [view.class_title, view.level, view.gold, view.materials]
	UIStyle.clear(list)
	for row: Dictionary in view.skills:
		var id: String = str(row.id)
		var rarity_color: Color = [UIStyle.MUTED, Color("78afe1"), Color("b291da"), Color("d1ab6f")][clampi(int(row.rarity), 0, 3)]
		var heading: HBoxContainer = HBoxContainer.new()
		var icon_rect: TextureRect = TextureRect.new()
		icon_rect.texture = load("res://assets/ui/skills/%s.png" % id) if ResourceLoader.exists("res://assets/ui/skills/%s.png" % id) else icons.skill
		icon_rect.custom_minimum_size = Vector2(48, 48)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		heading.add_child(icon_rect)
		var title: Label = UIStyle.label("%s · %s%s" % [str(row.name), str(row.rarity_name), " · grau %d/%d" % [int(row.rank), int(row.max_rank)] if bool(row.learned) else ""], 19, rarity_color, true)
		heading.add_child(title)
		list.add_child(heading)
		var detail: String = "%s\nMultiplicador: %.2f× · recarga %.1f s" % [str(row.description), float(row.factor), float(row.cooldown)]
		if not bool(row.unlocked):
			detail += "\nDesbloqueia no nível %d." % int(row.unlock_level)
		elif not bool(row.learned):
			match str(row.acquire):
				"buy":
					detail += "\nComprar com a Mestra Vael: %d ouro." % int(row.buy_gold)
				"craft":
					detail += "\nForjar: %d ouro + %d minérios%s." % [int(row.buy_gold), int(row.craft_materials), " (após a missão final)" if not str(row.quest).is_empty() else ""]
				"mission":
					detail += "\nRecompensa de missão (%s)." % str(row.quest)
		list.add_child(UIStyle.wrapped(detail))
		var actions: HBoxContainer = HBoxContainer.new()
		if not bool(row.learned):
			var learn: Button = UIStyle.button("Aprender", session.learn_skill.bind(id), icons.pergaminho_skill)
			learn.disabled = not bool(row.unlocked)
			actions.add_child(learn)
		else:
			var toggle: Button = UIStyle.button("Desequipar" if bool(row.equipped) else "Equipar na barra", (session.unequip_skill if bool(row.equipped) else session.equip_skill).bind(id))
			actions.add_child(toggle)
			var upgrade: Button = UIStyle.button("Elevar grau · %d ouro + %d minérios" % [int(row.gold), int(row.materials)], _upgrade.bind(id))
			upgrade.disabled = bool(row.maxed) or view.gold < int(row.gold) or view.materials < int(row.materials)
			actions.add_child(upgrade)
		list.add_child(actions)
		list.add_child(UIStyle.separator())

func _upgrade(id: String) -> void:
	session.upgrade_skill(id)
