class_name GameHUD
extends Control

signal attack_requested(skill: bool)
signal skill_requested(slot: int)
signal auto_requested(enabled: bool)
signal class_requested(id: String)
signal travel_requested(destination: String)
signal quest_follow_requested(destination: String)
signal menu_requested

const CampaignViewModel = preload("res://features/progression/campaign_view.gd")
const NAV_TABS: Array[String] = ["Personagem", "Habilidades", "Inventário", "Invocação", "Runas", "Alquimia", "Credo", "Forja", "Coleções", "Contratos", "Metas", "Crônica", "Ajuda", "Poções"]
const RunePanelScript = preload("res://features/ui/rune_panel.gd")
const AlchemyPanelScript = preload("res://features/ui/alchemy_panel.gd")
const CreedPanelScript = preload("res://features/ui/creed_panel.gd")
const PotionPanelScript = preload("res://features/ui/potion_panel.gd")
const ForgePanelScript = preload("res://features/ui/forge_panel.gd")
const SkillPanelScript = preload("res://features/ui/skill_panel.gd")
const ICONS: Dictionary = {"sword": preload("res://assets/icons/sword.svg"), "bow": preload("res://assets/icons/bow.svg"), "armor": preload("res://assets/icons/armor.svg"), "mount": preload("res://assets/icons/mount.svg"), "sigil": preload("res://assets/icons/sigil.svg"), "crystal": preload("res://assets/icons/crystal.svg"), "quest": preload("res://assets/icons/quest.svg"), "skill": preload("res://assets/icons/skill.svg"), "bag": preload("res://assets/icons/bag.svg")}

var session: GameSession
var view: CampaignViewModel
var wallet: Label
var subtitle: Label
var menu_button: Button
var identity: Label
var stats_label: Label
var points_label: Label
var attribute_values: Dictionary = {}
var attribute_buttons: Dictionary = {}
var hp: ProgressBar
var xp: ProgressBar
var status_label: Label
var quest: Label
var quest_title: Label
var travel_button: Button
var claim: Button
var pane: PanelContainer
var pane_scroll: ScrollContainer
var pane_content: VBoxContainer
var inventory: InventoryPanel
var summon: SummonPanel
var runes: RunePanelScript
var alchemy: AlchemyPanelScript
var creed: CreedPanelScript
var potion_panel: PotionPanelScript
var forge: ForgePanelScript
var skills_panel: SkillPanelScript
var character: VBoxContainer
var collections: VBoxContainer
var bounties: VBoxContainer
var milestones: VBoxContainer
var chronicle: VBoxContainer
var help: VBoxContainer
var intro_panel: PanelContainer
var intro_title: Label
var intro_body: Label
var intro_action: Button
var intro_beat: String = ""
var region_label: Label
var region_timer: float = 0.0
var notice: Label
var target_label: Label
var auto_button: Button
var skill_buttons: Array[Button] = []
var last_skill_texts: Array[String] = []
var flight_panel: PanelContainer
var flight_bar: ProgressBar
var flight_label: Label
var flight_hint: Label
var flight_fill: StyleBoxFlat
var current_tab: String = ""
var navigation_menu: MenuButton
var auto_enabled: bool = false
var notice_timer: float = 0.0
var dialogue_active: bool = false
var collection_count: int = -1

func configure(play: GameSession) -> void:
	session = play
	view = play.view()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UIStyle.build_theme()
	var header: PanelContainer = PanelContainer.new()
	_pin(header, 24, 20, -24, 86, true)
	var header_row: HBoxContainer = HBoxContainer.new()
	header_row.name = "HeaderRow"
	header.add_child(header_row)
	header_row.add_child(UIStyle.label("VÉU DE CINZAS", 28, UIStyle.PAPER, true))
	subtitle = UIStyle.label("CAPÍTULO 1/8 · OFFLINE", 15, UIStyle.MUTED)
	subtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(subtitle)
	navigation_menu = MenuButton.new()
	navigation_menu.name = "SystemsMenu"
	navigation_menu.text = "Sistemas  ▾"
	navigation_menu.custom_minimum_size = Vector2(148, 44)
	header_row.add_child(navigation_menu)
	for index: int in NAV_TABS.size():
		navigation_menu.get_popup().add_item(NAV_TABS[index], index)
	navigation_menu.get_popup().id_pressed.connect(_on_navigation_selected)
	wallet = UIStyle.label("", 20, UIStyle.COPPER)
	header_row.add_child(wallet)
	header_row.add_child(UIStyle.button("Salvar", _save))
	menu_button = UIStyle.button("Menu", _return_to_menu)
	header_row.add_child(menu_button)
	var character_box: PanelContainer = PanelContainer.new()
	_pin(character_box, 24, 108, 320, 220)
	var char_row: VBoxContainer = VBoxContainer.new()
	character_box.add_child(char_row)
	identity = UIStyle.label("", 20, UIStyle.PAPER, true)
	char_row.add_child(identity)
	hp = ProgressBar.new()
	hp.custom_minimum_size.y = 22
	char_row.add_child(hp)
	xp = ProgressBar.new()
	xp.custom_minimum_size.y = 12
	xp.show_percentage = false
	xp.add_theme_stylebox_override("fill", UIStyle.box(UIStyle.COPPER, UIStyle.COPPER, 0))
	char_row.add_child(xp)
	status_label = UIStyle.label("", 15, UIStyle.MUTED)
	char_row.add_child(status_label)
	var contract: PanelContainer = PanelContainer.new()
	_pin(contract, 24, 266, 320, 470)
	var quest_box: VBoxContainer = VBoxContainer.new()
	contract.add_child(quest_box)
	quest_title = UIStyle.label("", 19, UIStyle.COPPER, true)
	quest_box.add_child(quest_title)
	quest = UIStyle.wrapped("")
	quest_box.add_child(quest)
	travel_button = UIStyle.button("Seguir para as ruínas", _travel_quest, ICONS.quest)
	travel_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	travel_button.custom_minimum_size.y = 50
	quest_box.add_child(travel_button)
	claim = UIStyle.button("Receber recompensa", _claim)
	# Quest rewards are delivered through the quest-giver dialogue; keeping a
	# second claim button here made the compact quest card overflow.
	claim.hide()
	quest_box.add_child(claim)
	flight_panel = PanelContainer.new()
	_pin(flight_panel, 24, 478, 320, 576)
	var flight_column: VBoxContainer = VBoxContainer.new()
	flight_panel.add_child(flight_column)
	var flight_row: HBoxContainer = HBoxContainer.new()
	flight_column.add_child(flight_row)
	flight_row.add_child(UIStyle.label("PLANADOR", 17, UIStyle.COPPER, true))
	flight_label = UIStyle.label("Pronto · vigor 100%", 15, UIStyle.PAPER)
	flight_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	flight_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flight_row.add_child(flight_label)
	flight_bar = ProgressBar.new()
	flight_bar.custom_minimum_size.y = 12
	flight_bar.max_value = 100.0
	flight_bar.value = 100.0
	flight_bar.show_percentage = false
	flight_bar.tooltip_text = "Vigor do voo"
	flight_fill = UIStyle.box(UIStyle.GREEN, UIStyle.GREEN, 0)
	flight_bar.add_theme_stylebox_override("fill", flight_fill)
	flight_column.add_child(flight_bar)
	flight_hint = UIStyle.label("Espaço pula · Espaço no ar: pulo duplo · segurar Espaço: planador · Shift desce", 14, UIStyle.MUTED)
	flight_column.add_child(flight_hint)
	var target_box: PanelContainer = PanelContainer.new()
	target_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	target_box.offset_left = -220
	target_box.offset_right = 100
	target_box.offset_top = 110
	target_box.offset_bottom = 160
	add_child(target_box)
	target_label = UIStyle.label("Nenhum alvo · T para selecionar", 16, UIStyle.MUTED)
	target_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	target_box.add_child(target_label)
	region_label = UIStyle.label("", 18, UIStyle.COPPER, true)
	region_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	region_label.offset_left = -260
	region_label.offset_right = 260
	region_label.offset_top = 84
	region_label.offset_bottom = 108
	region_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	region_label.add_theme_color_override("font_shadow_color", UIStyle.INK)
	region_label.add_theme_constant_override("shadow_offset_x", 1)
	region_label.add_theme_constant_override("shadow_offset_y", 2)
	region_label.visible = false
	add_child(region_label)
	var actions: HBoxContainer = HBoxContainer.new()
	actions.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	actions.offset_left = -430
	actions.offset_right = 430
	actions.offset_top = -135
	actions.offset_bottom = -71
	add_child(actions)
	var attack_button: Button = UIStyle.button("1  Atacar", attack_requested.emit.bind(false), ICONS.sword)
	attack_button.custom_minimum_size = Vector2(135, 64)
	actions.add_child(attack_button)
	for slot: int in 3:
		var button: Button = UIStyle.button("%d  Habilidade" % (slot + 2), skill_requested.emit.bind(slot), ICONS.skill)
		button.custom_minimum_size = Vector2(165, 64)
		button.add_theme_font_size_override("font_size", 14)
		button.clip_text = true
		actions.add_child(button)
		skill_buttons.append(button)
		last_skill_texts.append("")
	auto_button = UIStyle.button("5  Auto: desligado", _toggle_auto, ICONS.sigil)
	auto_button.custom_minimum_size = Vector2(175, 64)
	actions.add_child(auto_button)
	var home_button: Button = UIStyle.button("Voltar ao pouso", travel_requested.emit.bind("home"))
	home_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	home_button.offset_left = 24
	home_button.offset_right = 220
	home_button.offset_top = -135
	home_button.offset_bottom = -87
	add_child(home_button)
	var controls: Label = UIStyle.label("WASD mover · Espaço pular · G voo · T alvo · E falar · M montar · I/P/N/C painéis · ESC fechar", 14, UIStyle.PAPER)
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	controls.offset_left = 24
	controls.offset_right = -24
	controls.offset_top = -41
	controls.offset_bottom = -14
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.add_theme_color_override("font_shadow_color", UIStyle.INK)
	controls.add_theme_constant_override("shadow_offset_x", 1)
	controls.add_theme_constant_override("shadow_offset_y", 2)
	add_child(controls)
	notice = UIStyle.label("Bem-vindo ao Pouso da Bruma. Explore as ruínas e cumpra seu primeiro contrato.", 19, UIStyle.PAPER)
	notice.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	notice.offset_left = 340
	notice.offset_right = -340
	notice.offset_top = -186
	notice.offset_bottom = -144
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.add_theme_color_override("font_shadow_color", UIStyle.INK)
	notice.add_theme_constant_override("shadow_offset_x", 1)
	notice.add_theme_constant_override("shadow_offset_y", 2)
	add_child(notice)
	pane = PanelContainer.new()
	pane.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	pane.offset_left = -496
	pane.offset_right = -24
	pane.offset_top = 164
	pane.offset_bottom = -198
	add_child(pane)
	pane_scroll = ScrollContainer.new()
	pane_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pane.add_child(pane_scroll)
	pane_content = VBoxContainer.new()
	pane_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pane_scroll.add_child(pane_content)
	inventory = InventoryPanel.new()
	pane_content.add_child(inventory)
	inventory.configure(session, ICONS)
	summon = SummonPanel.new()
	pane_content.add_child(summon)
	summon.configure(session, ICONS)
	runes = RunePanelScript.new()
	pane_content.add_child(runes)
	runes.configure(session, ICONS)
	alchemy = AlchemyPanelScript.new()
	pane_content.add_child(alchemy)
	alchemy.configure(session, ICONS)
	creed = CreedPanelScript.new()
	pane_content.add_child(creed)
	creed.configure(session, ICONS)
	potion_panel = PotionPanelScript.new()
	pane_content.add_child(potion_panel)
	potion_panel.configure(session, ICONS)
	forge = ForgePanelScript.new()
	pane_content.add_child(forge)
	forge.configure(session, ICONS)
	skills_panel = SkillPanelScript.new()
	pane_content.add_child(skills_panel)
	skills_panel.configure(session, ICONS)
	character = VBoxContainer.new()
	pane_content.add_child(character)
	_build_character()
	collections = VBoxContainer.new()
	pane_content.add_child(collections)
	bounties = VBoxContainer.new()
	pane_content.add_child(bounties)
	milestones = VBoxContainer.new()
	pane_content.add_child(milestones)
	chronicle = VBoxContainer.new()
	pane_content.add_child(chronicle)
	help = VBoxContainer.new()
	pane_content.add_child(help)
	_build_help()
	intro_panel = PanelContainer.new()
	intro_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	intro_panel.offset_left = -340
	intro_panel.offset_right = 340
	intro_panel.offset_top = -230
	intro_panel.offset_bottom = 230
	add_child(intro_panel)
	var intro_box: VBoxContainer = VBoxContainer.new()
	intro_panel.add_child(intro_box)
	intro_title = UIStyle.label("", 30, UIStyle.COPPER, true)
	intro_box.add_child(intro_title)
	intro_body = UIStyle.wrapped("")
	intro_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	intro_box.add_child(intro_body)
	intro_action = UIStyle.button("Despertar", _dismiss_intro)
	intro_box.add_child(intro_action)
	intro_panel.hide()
	session.changed.connect(refresh)
	session.message.connect(show_notice)
	refresh()
	show_tab("Personagem")

func _pin(node: Control, left: float, top: float, right: float, bottom: float, wide: bool = false) -> void:
	add_child(node)
	if wide:
		node.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	node.offset_left = left
	node.offset_top = top
	node.offset_right = right
	node.offset_bottom = bottom

func _build_character() -> void:
	character.add_child(UIStyle.label("Seu juramento", 30, UIStyle.PAPER, true))
	character.add_child(UIStyle.wrapped("Duas classes iniciais, progressão independente. Troque no pouso, fora de combate. O restante do catálogo será ampliado nas próximas etapas."))
	for option: Dictionary in view.classes:
		var id: String = str(option.id)
		character.add_child(UIStyle.button(str(option.name), class_requested.emit.bind(id), ICONS.sword if id == "vanguard" else ICONS.bow))
		character.add_child(UIStyle.wrapped(str(option.description)))
	character.add_child(UIStyle.separator())
	stats_label = UIStyle.label("", 23, UIStyle.COPPER)
	character.add_child(stats_label)
	character.add_child(UIStyle.separator())
	character.add_child(UIStyle.label("Atributos", 24, UIStyle.PAPER, true))
	points_label = UIStyle.label("", 19, UIStyle.COPPER)
	character.add_child(points_label)
	for id: String in AttributeRules.IDS:
		var row: HBoxContainer = HBoxContainer.new()
		var name_label: Label = UIStyle.label(str(AttributeRules.DISPLAY_NAMES[id]), 18, UIStyle.PAPER)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		var value_label: Label = UIStyle.label("0", 18, UIStyle.COPPER)
		attribute_values[id] = value_label
		row.add_child(value_label)
		var add_button: Button = UIStyle.button("+", session.allocate_attribute.bind(id))
		add_button.custom_minimum_size = Vector2(48, 36)
		attribute_buttons[id] = add_button
		row.add_child(add_button)
		character.add_child(row)
	character.add_child(UIStyle.wrapped("Um ponto por nível, sem teto de nível. A maestria de combate sobe ao derrotar inimigos com a classe ativa. Runas e alquimia desbloqueiam no nível 55. O total disponível considera todos os níveis já conquistados nesta classe."))
	character.add_child(UIStyle.wrapped("O equipamento, os contratos ativos e as coleções somam bônus por origem, sem duplicar atributos ao reequipar."))
	character.add_child(UIStyle.label("Arte de desenvolvimento", 21, UIStyle.PAPER, true))
	character.add_child(UIStyle.wrapped("Vanguarda: IRON VAGABOND // The Nameless Swordsman por 6 (Atahan3D), CC BY 4.0; modelo otimizado, rig e animações adaptados localmente. Chefe: BRONTHAK // The Ironspike Bulwark por 6 (Atahan3D), CC BY 4.0; modelo otimizado, rig, lança e escudo integrados e animações adaptados localmente. Clipes Mesh2Motion CC0; ferramenta MIT. Criatura Creep Horror Creature por Goofy goober bird (Dinos10000), CC BY 4.0; reexportada e adaptada localmente. Demais humanoides e animações KayKit CC0. Montarias usam seis silhuetas procedurais originais, sem modelo externo. Fontes e créditos completos acompanham o jogo.\n\nPersonagens com AnimationTree e eventos de impacto. O Iron usa espada integrada; o Bronthak traz lança e escudo rígidos; equipamentos continuam concedendo os mesmos atributos, sem troca visual por item. Dobras de armadura e tecido ainda são limitações do protótipo. Patrulheiro continua provisório. Asas do planador e inclinação de voo são procedurais originais."))

func _build_help() -> void:
	var target: int = view.quest_target
	help.add_child(UIStyle.label("Prólogo jogável", 28, UIStyle.PAPER, true))
	help.add_child(UIStyle.wrapped("1. Siga para as ruínas.\n2. Selecione um alvo com T ou clique.\n3. Use ataque e as três habilidades; auto combate é opcional (tecla 5).\n4. Derrote %d inimigos e receba o contrato.\n5. Equipe e melhore itens.\n6. Invoque, combine duplicatas e ative contratos.\n7. Monte com M; Espaço pula, Espaço no ar dá pulo duplo e segurar Espaço abre o planador.\n8. Fale com aliados pela tecla E e receba contratos paralelos na aba Contratos.\n9. Siga até a Costa dos Ecos após o vale e salve para retomar." % target))
	help.add_child(UIStyle.separator())
	help.add_child(UIStyle.label("Escopo desta versão", 23, UIStyle.COPPER, true))
	help.add_child(UIStyle.wrapped("Vila, ruínas, vale, cripta e Costa dos Ecos; duas classes com três habilidades cada e graus evolutivos; loot, inventário, melhoria segura, forja, refinamento, invocação, combinação, garantia por falhas, coleções, runas, alquimia, credo e save. A Praça de Ashvale reúne seis NPCs: Vigia Iara abre contratos, Mestra Vael aprimora habilidades, Boticária Suri vende poções de vida e buffs, e Zelador Corvo abre o credo; Orin e Mael seguem no vale e na costa. Montarias ativas aceleram o deslocamento com M; o planador abre segurando Espaço após o pulo duplo, com recarga. Proficiência de combate evolui por classe; runas e alquimia desbloqueiam no nível 55; sem teto de nível. Após o nível 55, eventos locais alteram o mundo, inimigos escalam e a Arena das Cinzas, no altar da cripta, libera três ondas e metas persistentes na aba Metas. A aba Crônica registra o prólogo, os oito capítulos e o epílogo; o nome da região aparece no topo ao cruzar cada marco."))
	help.add_child(UIStyle.label("Etapas seguintes", 23, UIStyle.COPPER, true))
	help.add_child(UIStyle.wrapped("Ampliação de classes e avanços, alquimia completa, novas regiões e dungeons. Depois: infusão, potencial, espíritos, cartas, transcendência e forja avançada. Sistemas online requerem servidor separado."))
	help.add_child(UIStyle.separator())
	help.add_child(UIStyle.wrapped("Design inspirado em sistemas públicos de Night Crows. Código, interface, ícones, nomes e balanceamento próprios; modelos e animações de fontes licenciadas. Nenhum asset do cliente original foi usado."))
	help.add_child(UIStyle.wrapped("Taxas e fórmulas são do protótipo. Não representam dados extraídos de Night Crows. Não há pagamentos, login ou serviços externos."))

func show_tab(tab: String) -> void:
	if current_tab == tab and pane.visible:
		pane.hide()
		current_tab = ""
		return
	current_tab = tab
	pane.show()
	inventory.visible = tab == "Inventário"
	summon.visible = tab == "Invocação"
	runes.visible = tab == "Runas"
	alchemy.visible = tab == "Alquimia"
	creed.visible = tab == "Credo"
	potion_panel.visible = tab == "Poções"
	forge.visible = tab == "Forja"
	skills_panel.visible = tab == "Habilidades"
	character.visible = tab == "Personagem"
	collections.visible = tab == "Coleções"
	bounties.visible = tab == "Contratos"
	milestones.visible = tab == "Metas"
	chronicle.visible = tab == "Crônica"
	help.visible = tab == "Ajuda"
	pane_scroll.scroll_vertical = 0

func _on_navigation_selected(id: int) -> void:
	if id >= 0 and id < NAV_TABS.size():
		show_tab(NAV_TABS[id])

func close_panel() -> void:
	pane.hide()
	current_tab = ""

func open_service(service: String) -> void:
	match service:
		"skills":
			show_tab("Habilidades")
		"potions":
			show_tab("Poções")
		"buffs":
			show_tab("Credo")
		"missions":
			show_tab("Contratos")

func refresh() -> void:
	view = session.view()
	wallet.text = "%d ouro     %d selos     %d minérios" % [view.gold, view.tickets, view.materials]
	if view.character_name.is_empty():
		identity.text = "%s · nível %d" % [view.class_title, view.level]
	else:
		identity.text = "%s · %s · nível %d" % [view.character_name, view.class_title, view.level]
	subtitle.text = "EPÍLOGO · OFFLINE" if view.campaign_complete else "CAPÍTULO %d/%d · OFFLINE" % [view.quest_step, view.quest_total]
	for chapter: Dictionary in view.chapters:
		if str(chapter.get("id", "")) != view.quest_id:
			continue
		var speaker: String = str(chapter.get("speaker", ""))
		if not speaker.is_empty():
			subtitle.text += " · %s: %s" % ["ENTREGA" if view.claim_enabled else "NPC", speaker]
		break
	xp.max_value = view.xp_required
	xp.value = view.xp_current
	stats_label.text = "Ataque %d\nDefesa %d\nVida máxima %d\nMaestria %d · %d/%d" % [view.attack, view.defense, view.health, view.proficiency_level, view.proficiency_xp, view.proficiency_required_xp]
	points_label.text = "Pontos disponíveis: %d" % view.available_points
	for id: String in attribute_values:
		attribute_values[id].text = str(int(view.attributes.get(id, 0)))
		attribute_buttons[id].disabled = view.available_points <= 0
	quest_title.text = "%d/%d · %s" % [view.quest_step, view.quest_total, view.quest_title]
	quest.text = view.quest_text
	travel_button.text = "Retornar ao NPC" if view.claim_enabled else view.travel_label
	travel_button.tooltip_text = "Ir ao objetivo, lutar até concluí-lo e retornar ao NPC da missão."
	claim.disabled = not view.claim_enabled
	xp.tooltip_text = "%d / %d XP" % [view.xp_current, xp.max_value]
	var count: int = view.collection_contracts + view.collection_items
	if count != collection_count:
		collection_count = count
		_refresh_collections()
	_refresh_bounties()
	_refresh_milestones()
	_refresh_chronicle()
	var beat: String = ""
	if view.campaign_complete and not view.epilogue_seen:
		beat = "epilogue"
	elif not view.prologue_seen:
		beat = "prologue"
	_show_intro(beat)

func _refresh_bounties() -> void:
	UIStyle.clear(bounties)
	bounties.add_child(UIStyle.label("Contratos secundários", 25, UIStyle.PAPER, true))
	bounties.add_child(UIStyle.wrapped("Aldeões registram caçadas paralelas. O progresso conta abates do arquétipo indicado, independentemente da cadeia principal."))
	for bounty: Dictionary in view.side_contracts:
		var row: Label = UIStyle.label("%s · %d/%d" % [str(bounty.title), int(bounty.kills), int(bounty.target)], 20, UIStyle.COPPER)
		bounties.add_child(row)
		var detail: String = str(bounty.description) + "\nDado por %s · recompensa %d ouro, %d materiais" % [str(bounty.giver), int(bounty.reward_gold), int(bounty.reward_materials)]
		bounties.add_child(UIStyle.wrapped(detail))
		if bool(bounty.claimed):
			bounties.add_child(UIStyle.label("Cumprido", 18, UIStyle.GREEN))
		else:
			var claim_button: Button = UIStyle.button("Receber contrato", session.claim_side_contract.bind(str(bounty.id)))
			claim_button.disabled = not bool(bounty.claimable)
			bounties.add_child(claim_button)
		bounties.add_child(UIStyle.separator())

func _refresh_milestones() -> void:
	UIStyle.clear(milestones)
	milestones.add_child(UIStyle.label("Metas de longo prazo", 25, UIStyle.PAPER, true))
	milestones.add_child(UIStyle.wrapped("A Arena das Cinzas fica no altar da cripta do vale: aproxime-se e use E após o nível 55. Vitórias: %d." % view.arena_clears))
	for milestone: Dictionary in view.milestones:
		var row: Label = UIStyle.label("%s · %d/%d" % [str(milestone.title), int(milestone.value), int(milestone.target)], 20, UIStyle.COPPER)
		milestones.add_child(row)
		milestones.add_child(UIStyle.wrapped(str(milestone.description)))
		if bool(milestone.claimed):
			milestones.add_child(UIStyle.label("Cumprida", 18, UIStyle.GREEN))
		else:
			var claim_button: Button = UIStyle.button("Receber meta", session.claim_milestone.bind(str(milestone.id)))
			claim_button.disabled = not bool(milestone.claimable)
			milestones.add_child(claim_button)
		milestones.add_child(UIStyle.separator())

func _refresh_chronicle() -> void:
	UIStyle.clear(chronicle)
	chronicle.add_child(UIStyle.label("Crônica do Portador", 25, UIStyle.PAPER, true))
	if not view.prologue_text.is_empty():
		chronicle.add_child(UIStyle.label(view.prologue_title, 20, UIStyle.COPPER))
		chronicle.add_child(UIStyle.wrapped(view.prologue_text))
	chronicle.add_child(UIStyle.separator())
	for chapter: Dictionary in view.chapters:
		var status: String = str(chapter.get("status", "locked"))
		var heading: String = "Capítulo %d · %s" % [int(chapter.get("index", 0)), str(chapter.get("title", ""))]
		var color: Color = UIStyle.MUTED if status == "locked" else UIStyle.COPPER
		chronicle.add_child(UIStyle.label(heading, 20, color))
		if status == "locked":
			chronicle.add_child(UIStyle.wrapped("Selo ainda oculto."))
			continue
		var speaker: String = str(chapter.get("speaker", ""))
		if not speaker.is_empty():
			chronicle.add_child(UIStyle.label(speaker, 17, UIStyle.MUTED))
		chronicle.add_child(UIStyle.wrapped(str(chapter.get("brief", ""))))
		var progress_text: String = "Concluído" if status == "claimed" else "Em curso · %d/%d" % [int(chapter.get("progress", 0)), int(chapter.get("target", 1))]
		chronicle.add_child(UIStyle.label(progress_text, 17, UIStyle.GREEN if status == "claimed" else UIStyle.PAPER))
		chronicle.add_child(UIStyle.separator())
	if view.campaign_complete:
		chronicle.add_child(UIStyle.label(view.epilogue_title, 20, UIStyle.COPPER))
		chronicle.add_child(UIStyle.wrapped(view.epilogue_text))

func _show_intro(beat: String) -> void:
	if beat == intro_beat:
		return
	intro_beat = beat
	if beat.is_empty():
		intro_panel.hide()
		return
	intro_title.text = view.epilogue_title if beat == "epilogue" else view.prologue_title
	intro_body.text = view.epilogue_text if beat == "epilogue" else view.prologue_text
	intro_action.text = view.epilogue_action if beat == "epilogue" else view.prologue_action
	intro_panel.show()

func _dismiss_intro() -> void:
	if intro_beat.is_empty():
		return
	session.mark_story(intro_beat)
	intro_beat = ""
	intro_panel.hide()

func show_region(name: String) -> void:
	var text: String = "· %s ·" % name
	if region_label.text == text and region_timer > 0.0:
		return
	region_label.text = text
	region_label.visible = true
	region_label.modulate.a = 1.0
	region_timer = 4.0

func _refresh_collections() -> void:
	UIStyle.clear(collections)
	collections.add_child(UIStyle.label("Arquivo dos juramentos", 25, UIStyle.PAPER, true))
	collections.add_child(UIStyle.wrapped("Contratos: %d/%d · +%d ataque\nItens: %d/%d · +%d ataque\nPrimeiras cópias são registradas uma vez. Contratos não são consumidos; itens registrados no inventário são consumidos." % [view.collection_contracts, view.total_contracts, view.collection_contract_bonus, view.collection_items, view.total_items, view.collection_item_bonus]))
	for contract: Dictionary in view.contracts:
		var found: bool = bool(contract.found)
		var row: Label = UIStyle.label(("Registrado · " if found else "Não descoberto · ") + str(contract.name), 18, GameCatalog.RARITY_COLORS[int(contract.rarity)] if found else UIStyle.MUTED)
		collections.add_child(row)
	collections.add_child(UIStyle.separator())
	for item: Dictionary in view.items:
		var found: bool = bool(item.found)
		collections.add_child(UIStyle.label(("Registrado · " if found else "Pendente · ") + str(item.name), 18, UIStyle.GREEN if found else UIStyle.MUTED))

func show_notice(text: String) -> void:
	notice.text = text
	notice.modulate.a = 1.0
	notice_timer = 7.0
	notice.visible = not dialogue_active

func set_dialogue_active(active: bool) -> void:
	dialogue_active = active
	if active:
		notice_timer = 0.0
		notice.hide()
	else:
		notice.visible = notice_timer > 0.0

func update_health(current: int, maximum: int) -> void:
	hp.max_value = maximum
	hp.value = current
	hp.tooltip_text = "%d / %d vida" % [current, maximum]

func update_target(text: String) -> void:
	target_label.text = text

func update_status(text: String) -> void:
	status_label.text = text

func update_flight(flying: bool, stamina_ratio: float, cooldown: float, state_name: String) -> void:
	if flight_bar == null:
		return
	var ratio: float = clampf(stamina_ratio, 0.0, 1.0)
	flight_bar.value = ratio * 100.0
	var color: Color = UIStyle.GREEN
	if ratio < 0.3:
		color = UIStyle.RED
	elif ratio < 0.6:
		color = UIStyle.COPPER
	flight_fill.bg_color = color
	flight_fill.border_color = color
	if flying:
		flight_label.text = "%s · vigor %d%%" % [state_name, roundi(ratio * 100.0)]
		flight_hint.text = "Shift desce · G recolhe · pouse para atacar"
	elif cooldown > 0.0:
		flight_label.text = "Recompondo · %.1f s" % cooldown
		flight_hint.text = "Aguarde para abrir o planador novamente"
	else:
		flight_label.text = "Pronto · vigor %d%%" % roundi(ratio * 100.0)
		flight_hint.text = "Espaço pula · Espaço no ar: pulo duplo · segurar Espaço: planador · Shift desce"

func update_skills(entries: Array) -> void:
	for slot: int in skill_buttons.size():
		var button: Button = skill_buttons[slot]
		if slot >= entries.size():
			button.visible = false
			continue
		button.visible = true
		var entry: Dictionary = entries[slot]
		var key: int = slot + 2
		var seconds: int = ceili(float(entry.get("cooldown", 0.0)))
		var unlocked: bool = bool(entry.get("unlocked", true))
		var text: String
		if not unlocked:
			text = "%d  Nível %d" % [key, int(entry.get("unlock_level", 1))]
		elif seconds > 0:
			text = "%d  %ds" % [key, seconds]
		else:
			text = "%d  %s" % [key, str(entry.get("name", "Habilidade"))]
		button.disabled = seconds > 0 or not unlocked
		button.icon = ICONS.get(str(entry.get("icon", "skill")), ICONS.skill)
		if text != last_skill_texts[slot]:
			last_skill_texts[slot] = text
			button.text = text
		var tooltip: String = "%s · recarga %.1f s" % [str(entry.get("name", "")), float(entry.get("cooldown_max", 0.0))]
		if not unlocked:
			tooltip += " · desbloqueia no nível %d" % int(entry.get("unlock_level", 1))
		elif seconds > 0:
			tooltip += " · em recarga"
		button.tooltip_text = tooltip

func _toggle_auto() -> void:
	auto_enabled = not auto_enabled
	auto_button.text = "5  Auto: ligado" if auto_enabled else "5  Auto: desligado"
	auto_requested.emit(auto_enabled)

func _save() -> void:
	session.save_now()

func _return_to_menu() -> void:
	session.save_now()
	menu_requested.emit()

func _claim() -> void:
	session.claim_quest()

func _travel_quest() -> void:
	quest_follow_requested.emit(view.travel_target)

func _process(delta: float) -> void:
	if notice_timer > 0:
		notice_timer -= delta
		if notice_timer < 1:
			notice.modulate.a = maxf(0.0, notice_timer)
	if region_timer > 0.0:
		region_timer -= delta
		if region_timer < 1.0:
			region_label.modulate.a = maxf(0.0, region_timer)
		if region_timer <= 0.0:
			region_timer = 0.0
			region_label.visible = false
