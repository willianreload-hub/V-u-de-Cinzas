class_name AlchemyPanel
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
	add_child(UIStyle.label("Alquimia de campo", 27, UIStyle.PAPER, true))
	add_child(UIStyle.wrapped("Elixires consomem ouro e minérios e concedem um bônus temporário. Apenas um elixir fica ativo por vez; preparar outro substitui o anterior. Desbloqueia no nível 55."))
	status = UIStyle.label("", 19, UIStyle.COPPER)
	add_child(status)
	add_child(UIStyle.separator())
	list = VBoxContainer.new()
	add_child(list)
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
	for row: Dictionary in view.alchemy:
		var button: Button = UIStyle.button("%s · %d ouro + %d minérios" % [str(row.name), int(row.gold), int(row.materials)], _brew.bind(str(row.id)), icons.crystal)
		button.tooltip_text = str(row.description)
		button.disabled = not view.alchemy_unlocked or view.gold < int(row.gold) or view.materials < int(row.materials)
		if bool(row.active):
			button.text = str(row.name) + " · ativo"
		list.add_child(button)

func _update_status() -> void:
	if not view.alchemy_unlocked:
		status.text = "Nível %d · desbloqueia no nível %d" % [view.level, view.alchemy_unlock_level]
		return
	var remaining: int = view.elixir_until - int(Time.get_unix_time_from_system())
	if view.elixir_id.is_empty() or remaining <= 0:
		status.text = "Nível %d · nenhum elixir ativo" % view.level
		return
	var name: String = view.elixir_id
	for row: Dictionary in view.alchemy:
		if str(row.id) == view.elixir_id:
			name = str(row.name)
			break
	status.text = "Nível %d · %s ativo · %d:%02d" % [view.level, name, int(remaining / 60), remaining % 60]

func _brew(id: String) -> void:
	session.brew_elixir(id)
