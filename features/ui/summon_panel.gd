class_name SummonPanel
extends VBoxContainer

const CampaignViewModel = preload("res://features/progression/campaign_view.gd")

var session: GameSession
var view: CampaignViewModel
var icons: Dictionary
var kind: String = "mount"
var kind_title: Label
var rates: Label
var results_grid: GridContainer
var contract_list: VBoxContainer
var combine_list: VBoxContainer
var single_button: Button
var ten_button: Button

func configure(play: GameSession, textures: Dictionary) -> void:
	session = play
	view = play.view()
	icons = textures
	add_child(UIStyle.label("Câmara dos pactos", 27, UIStyle.PAPER, true))
	add_child(UIStyle.wrapped("Contratos de montaria e estilo. Primeiras cópias entram na coleção sem consumo. Duplicatas alimentam a combinação."))
	var selector: HBoxContainer = HBoxContainer.new()
	selector.add_child(UIStyle.button("Montarias", _set_kind.bind("mount"), icons.mount))
	selector.add_child(UIStyle.button("Estilos", _set_kind.bind("style"), icons.sigil))
	add_child(selector)
	kind_title = UIStyle.label("", 22, UIStyle.COPPER, true)
	add_child(kind_title)
	var buttons: HBoxContainer = HBoxContainer.new()
	single_button = UIStyle.button("Invocar 1 · 1 selo", _summon.bind(1))
	ten_button = UIStyle.button("Invocar 10 · 10 selos", _summon.bind(10))
	buttons.add_child(single_button)
	buttons.add_child(ten_button)
	add_child(buttons)
	add_child(UIStyle.button("Ver taxas e regras do protótipo", _toggle_rates))
	rates = UIStyle.wrapped("Comum 70% · Incomum 24% · Raro 5%\nÉpico 0,9% · Lendário 0,09% · Mítico 0,01%\nSem garantia por invocações. Combine 4 cópias da mesma raridade; a cópia equipada fica protegida.\nPromoção: 30 / 21 / 18 / 16 / 15%. Após 8 falhas (10 para mítico), a próxima combinação promove.\nTaxas próprias, não recuperadas de Night Crows. Sem dinheiro real.")
	rates.visible = false
	add_child(rates)
	results_grid = GridContainer.new()
	results_grid.columns = 2
	add_child(results_grid)
	add_child(UIStyle.separator())
	add_child(UIStyle.label("Combinar duplicatas", 23, UIStyle.PAPER, true))
	combine_list = VBoxContainer.new()
	add_child(combine_list)
	add_child(UIStyle.separator())
	add_child(UIStyle.label("Contratos obtidos", 23, UIStyle.PAPER, true))
	contract_list = VBoxContainer.new()
	add_child(contract_list)
	session.changed.connect(refresh)
	refresh()

func _set_kind(value: String) -> void:
	kind = value
	UIStyle.clear(results_grid)
	refresh()

func _toggle_rates() -> void:
	rates.visible = not rates.visible

func _summon(amount: int) -> void:
	var results: Array[String] = session.summon(kind, amount)
	if not results.is_empty():
		_show_results(results)

func _combine(rarity: int) -> void:
	var result: Dictionary = session.combine(kind, rarity)
	if not result.is_empty():
		_show_results([str(result.id)])

func _rows() -> Dictionary:
	var lookup: Dictionary = {}
	for row: Dictionary in view.contracts:
		lookup[row.id] = row
	return lookup

func _show_results(results: Array[String]) -> void:
	view = session.view()
	var lookup: Dictionary = _rows()
	UIStyle.clear(results_grid)
	for id: String in results:
		if not lookup.has(id):
			continue
		var row: Dictionary = lookup[id]
		var card: PanelContainer = PanelContainer.new()
		card.custom_minimum_size.x = 192
		card.add_theme_stylebox_override("panel", UIStyle.box(UIStyle.STEEL, GameCatalog.RARITY_COLORS[int(row.rarity)], 9))
		var content: HBoxContainer = HBoxContainer.new()
		var icon: TextureRect = TextureRect.new()
		icon.texture = icons[row.icon]
		icon.custom_minimum_size = Vector2(28, 36)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		content.add_child(icon)
		var label: Label = UIStyle.label(str(row.name) + "\n" + GameCatalog.RARITIES[int(row.rarity)], 15, GameCatalog.RARITY_COLORS[int(row.rarity)])
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		content.add_child(label)
		card.add_child(content)
		results_grid.add_child(card)

func refresh() -> void:
	view = session.view()
	kind_title.text = "Montarias" if kind == "mount" else "Estilos de arma"
	single_button.disabled = view.tickets < view.summon_cost
	ten_button.disabled = view.tickets < view.summon_cost * 10
	UIStyle.clear(combine_list)
	for rarity: int in 5:
		var available: int = 0
		for row: Dictionary in view.contracts:
			if str(row.kind) != kind or int(row.rarity) != rarity:
				continue
			available += maxi(0, int(row.count) - (1 if bool(row.active) else 0))
		var key: String = "%s:%d" % [kind, rarity]
		var fail_count: int = int(view.combine_failures.get(key, 0))
		var button: Button = UIStyle.button("%s · %d/4 cópias · garantia %d/%d" % [GameCatalog.RARITIES[rarity], available, fail_count, view.guarantee_failures[rarity]], _combine.bind(rarity))
		button.add_theme_color_override("font_color", GameCatalog.RARITY_COLORS[rarity])
		button.disabled = available < 4
		combine_list.add_child(button)
	UIStyle.clear(contract_list)
	var found: bool = false
	for row: Dictionary in view.contracts:
		if str(row.kind) != kind or int(row.count) <= 0:
			continue
		found = true
		var button: Button = UIStyle.button("%s ×%d%s" % [str(row.name), int(row.count), " · ativo" if bool(row.active) else " · ativar"], session.equip_contract.bind(str(row.id)), icons[row.icon])
		button.add_theme_color_override("font_color", GameCatalog.RARITY_COLORS[int(row.rarity)])
		button.tooltip_text = "%s · Ataque +%d · Vida +%d\nA aparência 3D de montarias e estilos será produzida em etapa posterior." % [GameCatalog.RARITIES[int(row.rarity)], int(row.attack), int(row.health)]
		button.disabled = bool(row.active)
		contract_list.add_child(button)
	if not found:
		contract_list.add_child(UIStyle.wrapped("Seu acervo está vazio. Use os selos recebidos nos contratos para invocar."))
