class_name HudUI
extends CanvasLayer

signal start_pressed()
signal restart_pressed()
signal speed_selected(speed_mult: float)
signal coffee_bell_pressed()
signal action_coffee_pressed()
signal action_visit_pressed()
signal action_work_pressed()
signal close_selection_pressed()
signal agent_badge_clicked(agent_id: String)
signal zoom_in_pressed()
signal zoom_out_pressed()
signal reset_camera_pressed()

const FULL_CARD_POOL_SIZE: int = 10
const COMPACT_PILL_POOL_SIZE: int = 16

# Bright, modern Startup Company palette
const COLOR_CHARCOAL_BAR: Color = Color(0.149, 0.173, 0.212, 0.94) # #262c36 @ 94%
const COLOR_CHARCOAL_BORDER: Color = Color(0.243, 0.282, 0.345, 0.90)
const COLOR_CHARCOAL_BTN: Color = Color(0.212, 0.247, 0.306, 0.96)
const COLOR_CHARCOAL_BTN_HOVER: Color = Color(0.275, 0.318, 0.388, 0.98)
const COLOR_CHARCOAL_BTN_PRESSED: Color = Color(0.165, 0.192, 0.239, 0.98)
const COLOR_CORAL_ACTIVE: Color = Color("#f27449")
const COLOR_CORAL_HOVER: Color = Color("#f78863")
const COLOR_CORAL_PRESSED: Color = Color("#d95e36")

const COLOR_WHITE_CARD: Color = Color(1.0, 1.0, 1.0, 0.96)
const COLOR_WHITE_INSPECTOR: Color = Color(1.0, 1.0, 1.0, 0.97)
const COLOR_WHITE_MODAL: Color = Color(1.0, 1.0, 1.0, 0.98)
const COLOR_WHITE_HOVER: Color = Color("#f4f7fb")
const COLOR_WHITE_PRESSED: Color = Color("#e7edf5")
const COLOR_CARD_BORDER: Color = Color("#d7dde6")
const COLOR_SUBTLE_DIVIDER: Color = Color("#e6ebf2")
const COLOR_SOFT_GRAY: Color = Color("#f1f4f8")
const COLOR_TRACK_BG: Color = Color("#e6ebf2")

const COLOR_TEXT_DARK: Color = Color("#1e2430")
const COLOR_TEXT_MUTED: Color = Color("#5a6679")
const COLOR_TEXT_LIGHT: Color = Color("#f5f7fa")
const COLOR_TEXT_LIGHT_MUTED: Color = Color("#c8d1de")

const COLOR_GOLD: Color = Color("#f5c142")
const COLOR_MINT: Color = Color("#4cd289")
const COLOR_EMERALD: Color = Color("#2fb878")
const COLOR_EMERALD_HOVER: Color = Color("#3cc987")
const COLOR_EMERALD_PRESSED: Color = Color("#249c64")
const COLOR_BLUE: Color = Color("#2a9df4")
const COLOR_BLUE_HOVER: Color = Color("#45abf7")
const COLOR_BLUE_PRESSED: Color = Color("#1d83d1")
const COLOR_AMBER: Color = Color("#e5a12c")
const COLOR_TERRACOTTA: Color = Color("#e67e38")
const COLOR_TERRACOTTA_HOVER: Color = Color("#f0904f")
const COLOR_TERRACOTTA_PRESSED: Color = Color("#cc6824")
const COLOR_CORAL_WARN: Color = Color("#e85a68")
const COLOR_SHADOW_LIGHT: Color = Color(0.08, 0.12, 0.20, 0.16)
const COLOR_SHADOW_DARK: Color = Color(0.04, 0.06, 0.10, 0.28)

var _root: Control
var _badges_layer: Control
var _bold_font: FontVariation

var _coffee_glyph: String = ""
var _center_glyph: String = "○"

# Section 1: Top-Center Dark Charcoal Bar
var _top_bar_margin: MarginContainer
var _top_bar_panel: PanelContainer
var _top_bar_style: StyleBoxFlat
var _top_content_box: BoxContainer
var _top_left_row: HBoxContainer
var _top_right_row: HBoxContainer
var _top_divider: Panel
var _clock_label: Label
var _speed_buttons: Array[Button] = []
var _speed_values: Array[float] = [0.0, 1.0, 2.0, 3.0]
var _active_speed_idx: int = -1
var _deliveries_pill: PanelContainer
var _deliveries_label: Label
var _mood_pill: PanelContainer
var _mood_pill_style: StyleBoxFlat
var _mood_dot: Panel
var _mood_dot_style: StyleBoxFlat
var _mood_label: Label

# Section 2: Top-Right Compact White Company Summary Card
var _company_wrap: MarginContainer
var _company_vbox: VBoxContainer
var _top_coffee_btn: Button
var _company_card: PanelContainer
var _company_card_style: StyleBoxFlat
var _company_title_label: Label
var _company_stat_deliveries: Label
var _company_stat_mood: Label
var _company_stat_coffees: Label
var _company_stat_visits: Label
var _company_goal_title: Label
var _company_goal_desc: Label

# Section 3: Bottom Center Circular White Action Dock
var _bottom_dock_margin: MarginContainer
var _bottom_dock_row: HBoxContainer
var _dock_coffee_btn: Button
var _dock_zoom_out_btn: Button
var _dock_zoom_in_btn: Button
var _dock_center_btn: Button

# Section 4: Bottom Center White Agent Inspector Card
var _agent_card_margin: MarginContainer
var _agent_card: PanelContainer
var _agent_card_style: StyleBoxFlat
var _agent_vbox: VBoxContainer
var _agent_tag_pill: PanelContainer
var _agent_tag_style: StyleBoxFlat
var _agent_tag_label: Label
var _agent_name_label: Label
var _agent_role_label: Label
var _agent_close_btn: Button
var _agent_needs_row: HBoxContainer
var _agent_actions_row: HBoxContainer
var _energy_title_label: Label
var _energy_val_label: Label
var _energy_bar: ProgressBar
var _energy_fill_style: StyleBoxFlat
var _social_title_label: Label
var _social_val_label: Label
var _social_bar: ProgressBar
var _social_fill_style: StyleBoxFlat
var _focus_title_label: Label
var _focus_val_label: Label
var _focus_bar: ProgressBar
var _focus_fill_style: StyleBoxFlat
var _btn_coffee: Button
var _btn_visit: Button
var _btn_work: Button

# Section 5: Start & End Overlays
var _start_overlay: ColorRect
var _start_card: PanelContainer
var _start_vbox: VBoxContainer
var _start_eyebrow_label: Label
var _start_title_label: Label
var _start_subtitle_label: Label
var _start_hint_label: Label
var _start_button: Button

var _end_overlay: ColorRect
var _end_card: PanelContainer
var _end_vbox: VBoxContainer
var _end_badge_panel: PanelContainer
var _end_badge_label: Label
var _end_title_label: Label
var _end_reason_label: Label
var _end_stats_label: Label
var _restart_button: Button

# Pooled floating Startup-Company agent cards & compact name pills
var _full_cards: Array[Dictionary] = []
var _full_card_ids: Array[String] = []
var _compact_pills: Array[Dictionary] = []
var _compact_pill_ids: Array[String] = []

# Responsive & UI state
var _is_playing: bool = false
var _has_selected_agent: bool = false
var _show_company_card: bool = true
var _ui_boost: float = 1.0
var _badge_scale: float = 1.0
var _connected_agent_count: int = 0
var _last_goal: int = OfficeData.GOAL_DELIVERIES


func _ready() -> void:
	layer = 10
	if ThemeDB.fallback_font != null:
		_bold_font = FontVariation.new()
		_bold_font.base_font = ThemeDB.fallback_font
		_bold_font.variation_embolden = 0.42
		if ThemeDB.fallback_font.has_char(0x2615):
			_coffee_glyph = "☕ "
		if ThemeDB.fallback_font.has_char(0x25CE):
			_center_glyph = "◎"

	_root = Control.new()
	_root.name = "HudRoot"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# Floating world badges layer sits behind HUD chrome and modals
	_badges_layer = Control.new()
	_badges_layer.name = "AgentBadgesLayer"
	_badges_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_badges_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_badges_layer)

	_build_badge_pools()
	_build_top_bar()
	_build_company_summary_card()
	_build_bottom_dock()
	_build_agent_inspector_card()
	_build_start_overlay()
	_build_end_overlay()

	get_viewport().size_changed.connect(_on_viewport_resized)
	_apply_responsive_layout()
	show_start_screen()


func show_start_screen() -> void:
	_is_playing = false
	_has_selected_agent = false
	_start_overlay.visible = true
	_end_overlay.visible = false
	_top_bar_margin.visible = false
	_company_wrap.visible = false
	_bottom_dock_margin.visible = false
	_agent_card_margin.visible = false
	_badges_layer.visible = false
	_hide_all_badges()


func show_playing_hud() -> void:
	_is_playing = true
	_has_selected_agent = false
	_start_overlay.visible = false
	_end_overlay.visible = false
	_top_bar_margin.visible = true
	_company_wrap.visible = _show_company_card
	_bottom_dock_margin.visible = true
	_agent_card_margin.visible = false
	_badges_layer.visible = true


func show_end_screen(won: bool, deliveries: int, coffees: int, visits: int, reason_text: String) -> void:
	_is_playing = false
	_has_selected_agent = false
	_start_overlay.visible = false
	_top_bar_margin.visible = false
	_company_wrap.visible = false
	_bottom_dock_margin.visible = false
	_agent_card_margin.visible = false
	_badges_layer.visible = false
	_hide_all_badges()
	_end_overlay.visible = true

	var accent: Color = COLOR_EMERALD if won else COLOR_CORAL_WARN
	if won:
		_end_badge_label.text = "EXPEDIENTE FECHADO"
		_end_title_label.text = "Expediente concluído!"
	else:
		_end_badge_label.text = "PAUSA NECESSÁRIA"
		_end_title_label.text = "Equipe precisou de pausa!"

	_end_badge_label.add_theme_color_override("font_color", accent)
	_end_badge_panel.add_theme_stylebox_override(
		"panel",
		_make_style(
			Color(accent.r, accent.g, accent.b, 0.14),
			999,
			Color(accent.r, accent.g, accent.b, 0.42),
			1,
			int(roundf(12.0 * _ui_boost)),
			int(roundf(4.0 * _ui_boost))
		)
	)
	_end_card.add_theme_stylebox_override(
		"panel",
		_make_white_card_style(
			COLOR_WHITE_MODAL,
			int(roundf(20.0 * _ui_boost)),
			Color(accent.r, accent.g, accent.b, 0.55),
			2,
			int(roundf(28.0 * _ui_boost)),
			int(roundf(24.0 * _ui_boost)),
			22
		)
	)
	_end_reason_label.text = reason_text
	_end_stats_label.text = "Entregas: %d  ·  Cafés: %d  ·  Visitas: %d" % [deliveries, coffees, visits]


func update_top_bar(
	time_str: String,
	deliveries: int,
	goal: int,
	mood_pct: int,
	coffees: int,
	visits: int,
	speed_mult: float,
	bell_cooldown: float
) -> void:
	if time_str.begins_with("Dia") or time_str.find("·") != -1:
		_clock_label.text = time_str
	else:
		_clock_label.text = "Dia 1 · %s" % time_str

	_deliveries_label.text = "Entregas %d/%d" % [deliveries, goal]

	var clamped_mood: int = clampi(mood_pct, 0, 100)
	_mood_label.text = "Clima %d%%" % clamped_mood
	var mood_color: Color = COLOR_MINT
	var mood_text_on_white: Color = COLOR_EMERALD
	if clamped_mood < 40:
		mood_color = COLOR_CORAL_WARN
		mood_text_on_white = COLOR_CORAL_WARN
	elif clamped_mood < 70:
		mood_color = COLOR_GOLD
		mood_text_on_white = COLOR_AMBER

	_mood_label.add_theme_color_override("font_color", mood_color)
	_mood_dot_style.bg_color = mood_color
	_mood_pill_style.bg_color = Color(mood_color.r, mood_color.g, mood_color.b, 0.14)
	_mood_pill_style.border_color = Color(mood_color.r, mood_color.g, mood_color.b, 0.36)

	var next_speed_idx: int = 1
	if speed_mult <= 0.05:
		next_speed_idx = 0
	elif speed_mult < 1.5:
		next_speed_idx = 1
	elif speed_mult < 2.5:
		next_speed_idx = 2
	else:
		next_speed_idx = 3

	if next_speed_idx != _active_speed_idx:
		_active_speed_idx = next_speed_idx
		_refresh_speed_button_styles()

	# Coffee bell button state (both top-right and bottom dock)
	var bell_cooling: bool = bell_cooldown > 0.05
	var bell_text: String = "%sCafé geral" % _coffee_glyph
	if bell_cooling:
		var secs: int = maxi(1, int(ceilf(bell_cooldown)))
		bell_text = "Café (%ds)" % secs
	_top_coffee_btn.text = bell_text
	_top_coffee_btn.disabled = bell_cooling
	_dock_coffee_btn.text = bell_text
	_dock_coffee_btn.disabled = bell_cooling

	# Update top-right company summary card
	_last_goal = goal
	_company_stat_deliveries.text = "Entregas %d/%d" % [deliveries, goal]
	_company_stat_mood.text = "Clima %d%%" % clamped_mood
	_company_stat_mood.add_theme_color_override("font_color", mood_text_on_white)
	_company_stat_coffees.text = "Cafés %d" % coffees
	_company_stat_visits.text = "Visitas %d" % visits
	_refresh_company_goal_footer()


func _refresh_company_goal_footer() -> void:
	if _company_goal_title == null or _company_goal_desc == null:
		return
	if _connected_agent_count <= 0:
		_company_goal_title.text = "Aguardando agentes"
		_company_goal_desc.text = "Conecte via OpenBot (agents.json)"
	else:
		_company_goal_title.text = "Próxima meta"
		_company_goal_desc.text = "%d entregas no expediente" % _last_goal


func update_selected_agent(info: Dictionary) -> void:
	if info.is_empty():
		_has_selected_agent = false
		_agent_card_margin.visible = false
		if _is_playing:
			_bottom_dock_margin.visible = true
		return

	_has_selected_agent = true
	var agent_name: String = str(info.get("name", "Agente"))
	var role: String = str(info.get("role", ""))
	var sector_name: String = str(info.get("sector_name", ""))
	var sector_tag: String = str(info.get("tag", "")).strip_edges().to_upper()
	if sector_tag.is_empty():
		sector_tag = sector_name.left(3).to_upper() if not sector_name.is_empty() else "SET"
	var activity: String = str(info.get("activity", ""))
	var accent_val: Variant = info.get("accent", COLOR_BLUE)
	var accent: Color = accent_val as Color if accent_val is Color else COLOR_BLUE

	var raw_energy: float = float(info.get("energy", 0.0))
	var raw_social: float = float(info.get("social", 0.0))
	var raw_focus: float = float(info.get("focus", 0.0))
	var energy_pct: float = clampf(raw_energy, 0.0, 100.0)
	var social_pct: float = clampf(raw_social, 0.0, 100.0)
	var focus_pct: float = clampf(raw_focus, 0.0, 100.0)

	_agent_tag_style.bg_color = accent
	_agent_tag_label.text = sector_tag
	_agent_card_style.border_color = accent

	if sector_name.is_empty():
		_agent_name_label.text = agent_name
	else:
		_agent_name_label.text = "%s · %s" % [agent_name, sector_name]

	if role.is_empty():
		_agent_role_label.text = activity
	elif activity.is_empty():
		_agent_role_label.text = role
	else:
		_agent_role_label.text = "%s · %s" % [role, activity]

	_set_need_bar(_energy_bar, _energy_fill_style, _energy_val_label, energy_pct, COLOR_AMBER)
	_set_need_bar(_social_bar, _social_fill_style, _social_val_label, social_pct, COLOR_BLUE)
	_set_need_bar(_focus_bar, _focus_fill_style, _focus_val_label, focus_pct, COLOR_EMERALD)

	if _is_playing:
		_agent_card_margin.visible = true
		_bottom_dock_margin.visible = false
	else:
		_agent_card_margin.visible = false


func update_agent_badges(badges: Array[Dictionary]) -> void:
	_connected_agent_count = badges.size()
	_refresh_company_goal_footer()
	if not _is_playing or not _badges_layer.visible:
		_hide_all_badges()
		return

	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		vp_size = Vector2(1280.0, 720.0)

	var occupied: Array[Rect2] = _collect_hud_exclusion_rects()
	var safe_bounds: Rect2 = Rect2(Vector2(6.0, 6.0), vp_size - Vector2(12.0, 12.0))

	var sorted: Array[Dictionary] = badges.duplicate()
	sorted.sort_custom(_compare_badges)

	var full_w: float = roundf(118.0 * _badge_scale)
	var full_h: float = roundf(45.0 * _badge_scale)
	var bubble_reserve_h: float = roundf(22.0 * _badge_scale)
	var head_gap_full: float = roundf(10.0 * _badge_scale)
	var head_gap_pill: float = roundf(6.0 * _badge_scale)
	var lift_step: float = roundf(18.0 * _badge_scale)

	var full_idx: int = 0
	var pill_idx: int = 0
	var deferred: Array[Dictionary] = []

	# Pass 1: Place up to FULL_CARD_POOL_SIZE full white Startup-Company cards
	for badge: Dictionary in sorted:
		var screen_pos_val: Variant = badge.get("screen_pos", Vector2(-9999.0, -9999.0))
		if not (screen_pos_val is Vector2):
			continue
		var screen_pos: Vector2 = screen_pos_val as Vector2
		if screen_pos.x < -80.0 or screen_pos.x > vp_size.x + 80.0 or screen_pos.y < -60.0 or screen_pos.y > vp_size.y + 80.0:
			continue

		var is_selected: bool = bool(badge.get("is_selected", false))
		var bubble_text: String = str(badge.get("bubble_text", "")).strip_edges()
		var has_bubble: bool = not bubble_text.is_empty()

		if full_idx < FULL_CARD_POOL_SIZE:
			var base_x: float = clampf(screen_pos.x - full_w * 0.5, 8.0, maxf(8.0, vp_size.x - full_w - 8.0))
			var base_y: float = screen_pos.y - full_h - head_gap_full
			var placed: bool = false
			var chosen_x: float = base_x
			var chosen_y: float = base_y

			var offsets: Array[float] = [0.0, -lift_step]
			if is_selected:
				offsets = [0.0, -lift_step, lift_step]

			for dy: float in offsets:
				var try_y: float = base_y + dy
				var top_extra: float = bubble_reserve_h if has_bubble else 0.0
				if is_selected:
					try_y = clampf(try_y, 8.0 + top_extra, maxf(8.0 + top_extra, vp_size.y - full_h - 8.0))
				var test_rect: Rect2 = Rect2(base_x, try_y - top_extra, full_w, full_h + top_extra)
				if not is_selected and not safe_bounds.encloses(test_rect):
					continue
				if not _overlaps_any(test_rect, occupied):
					chosen_x = base_x
					chosen_y = try_y
					placed = true
					break

			if not placed and is_selected:
				var top_extra_sel: float = bubble_reserve_h if has_bubble else 0.0
				chosen_x = base_x
				chosen_y = clampf(base_y, 8.0 + top_extra_sel, maxf(8.0 + top_extra_sel, vp_size.y - full_h - 8.0))
				placed = true

			if placed:
				var actual_h: float = _apply_full_card(full_idx, badge, Vector2(chosen_x, chosen_y), full_w, full_h)
				var top_occ: float = bubble_reserve_h if has_bubble else 0.0
				occupied.append(Rect2(chosen_x, chosen_y - top_occ, full_w, actual_h + top_occ).grow(3.0))
				full_idx += 1
				continue

		deferred.append(badge)

	# Pass 2: Place remaining agents as compact white name pills where space allows
	for badge: Dictionary in deferred:
		if pill_idx >= COMPACT_PILL_POOL_SIZE:
			break
		var screen_pos: Vector2 = badge.get("screen_pos", Vector2(-9999.0, -9999.0)) as Vector2
		var agent_name: String = str(badge.get("name", "Agente"))
		var pill_h: float = roundf(21.0 * _badge_scale)
		var est_w: float = clampf(
			roundf((28.0 + float(agent_name.length()) * 6.4) * _badge_scale),
			roundf(62.0 * _badge_scale),
			roundf(118.0 * _badge_scale)
		)
		var px: float = clampf(screen_pos.x - est_w * 0.5, 8.0, maxf(8.0, vp_size.x - est_w - 8.0))
		var py: float = screen_pos.y - pill_h - head_gap_pill
		var pill_rect: Rect2 = Rect2(px, py, est_w, pill_h)
		if not safe_bounds.encloses(pill_rect):
			continue
		if _overlaps_any(pill_rect, occupied):
			continue

		_apply_compact_pill(pill_idx, badge, Vector2(px, py), est_w, pill_h)
		occupied.append(pill_rect.grow(2.0))
		pill_idx += 1

	# Hide unused pool slots
	for i: int in range(full_idx, FULL_CARD_POOL_SIZE):
		var slot_root: Control = _full_cards[i]["root"] as Control
		slot_root.visible = false
		_full_card_ids[i] = ""

	for j: int in range(pill_idx, COMPACT_PILL_POOL_SIZE):
		var pill_panel: PanelContainer = _compact_pills[j]["panel"] as PanelContainer
		pill_panel.visible = false
		_compact_pill_ids[j] = ""


func _compare_badges(a: Dictionary, b: Dictionary) -> bool:
	var a_sel: bool = bool(a.get("is_selected", false))
	var b_sel: bool = bool(b.get("is_selected", false))
	if a_sel != b_sel:
		return a_sel
	var a_hov: bool = bool(a.get("is_hovered", false))
	var b_hov: bool = bool(b.get("is_hovered", false))
	if a_hov != b_hov:
		return a_hov
	var a_pri: int = int(a.get("priority", 0))
	var b_pri: int = int(b.get("priority", 0))
	if a_pri != b_pri:
		return a_pri > b_pri
	var a_pos: Vector2 = a.get("screen_pos", Vector2.ZERO) as Vector2
	var b_pos: Vector2 = b.get("screen_pos", Vector2.ZERO) as Vector2
	if not is_equal_approx(a_pos.y, b_pos.y):
		return a_pos.y > b_pos.y
	return str(a.get("id", "")) < str(b.get("id", ""))


func _collect_hud_exclusion_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	if _top_bar_margin.visible and _top_bar_panel.size.x > 1.0:
		rects.append(_top_bar_panel.get_global_rect().grow(6.0))
	if _company_wrap.visible and _company_vbox.size.x > 1.0:
		rects.append(_company_vbox.get_global_rect().grow(6.0))
	if _agent_card_margin.visible and _agent_card.size.x > 1.0:
		rects.append(_agent_card.get_global_rect().grow(6.0))
	if _bottom_dock_margin.visible and _bottom_dock_row.size.x > 1.0:
		rects.append(_bottom_dock_row.get_global_rect().grow(6.0))
	return rects


func _overlaps_any(candidate: Rect2, occupied: Array[Rect2]) -> bool:
	for rect: Rect2 in occupied:
		if candidate.intersects(rect):
			return true
	return false


func _hide_all_badges() -> void:
	for i: int in range(_full_cards.size()):
		var slot_root: Control = _full_cards[i]["root"] as Control
		slot_root.visible = false
		_full_card_ids[i] = ""
	for j: int in range(_compact_pills.size()):
		var pill_panel: PanelContainer = _compact_pills[j]["panel"] as PanelContainer
		pill_panel.visible = false
		_compact_pill_ids[j] = ""


func _apply_full_card(idx: int, badge: Dictionary, pos: Vector2, full_w: float, full_h: float) -> float:
	var slot: Dictionary = _full_cards[idx]
	var slot_root: Control = slot["root"] as Control
	var card_panel: PanelContainer = slot["card"] as PanelContainer
	var card_style: StyleBoxFlat = slot["card_style"] as StyleBoxFlat
	var name_lbl: Label = slot["name_lbl"] as Label
	var tag_style: StyleBoxFlat = slot["tag_style"] as StyleBoxFlat
	var tag_lbl: Label = slot["tag_lbl"] as Label
	var energy_style: StyleBoxFlat = slot["energy_style"] as StyleBoxFlat
	var energy_lbl: Label = slot["energy_lbl"] as Label
	var status_lbl: Label = slot["status_lbl"] as Label
	var bubble_panel: PanelContainer = slot["bubble_panel"] as PanelContainer
	var bubble_style: StyleBoxFlat = slot["bubble_style"] as StyleBoxFlat
	var bubble_lbl: Label = slot["bubble_lbl"] as Label
	var popup_panel: PanelContainer = slot["popup_panel"] as PanelContainer
	var popup_lbl: Label = slot["popup_lbl"] as Label

	var agent_id: String = str(badge.get("id", ""))
	var agent_name: String = str(badge.get("name", "Agente")).to_upper()
	var tag: String = str(badge.get("tag", "SET")).to_upper()
	var accent_val: Variant = badge.get("accent", COLOR_BLUE)
	var accent: Color = accent_val as Color if accent_val is Color else COLOR_BLUE
	var raw_energy: float = float(badge.get("energy", 100.0))
	var energy_pct: int = clampi(int(roundf(raw_energy)), 0, 100)
	var status_text: String = str(badge.get("status_text", "")).to_upper()
	var bubble_text: String = str(badge.get("bubble_text", "")).strip_edges()
	var bubble_warn: bool = bool(badge.get("bubble_warn", false))
	var popup_text: String = str(badge.get("popup_text", "")).strip_edges()
	var is_selected: bool = bool(badge.get("is_selected", false))
	var is_hovered: bool = bool(badge.get("is_hovered", false))

	_full_card_ids[idx] = agent_id
	slot_root.position = pos
	slot_root.visible = true

	if is_selected:
		card_style.border_color = COLOR_BLUE
		card_style.border_width_left = 2
		card_style.border_width_right = 2
		card_style.border_width_top = 2
		card_style.border_width_bottom = 2
	elif is_hovered:
		card_style.border_color = Color("#74baf5")
		card_style.border_width_left = 2
		card_style.border_width_right = 2
		card_style.border_width_top = 2
		card_style.border_width_bottom = 2
	else:
		card_style.border_color = COLOR_CARD_BORDER
		card_style.border_width_left = 1
		card_style.border_width_right = 1
		card_style.border_width_top = 1
		card_style.border_width_bottom = 1

	name_lbl.text = agent_name
	tag_style.bg_color = accent
	tag_lbl.text = tag

	var energy_color: Color = COLOR_EMERALD
	if energy_pct < 32:
		energy_color = COLOR_CORAL_WARN
	elif energy_pct < 60:
		energy_color = COLOR_AMBER
	energy_style.bg_color = energy_color
	energy_lbl.text = "%d%%" % energy_pct

	status_lbl.text = status_text

	card_panel.custom_minimum_size = Vector2(full_w, full_h)
	var actual_h: float = maxf(full_h, card_panel.get_combined_minimum_size().y)
	card_panel.size = Vector2(full_w, actual_h)

	var popup_shown: bool = false
	var popup_rect_local: Rect2 = Rect2()
	if not popup_text.is_empty():
		popup_lbl.text = popup_text
		var p_size: Vector2 = popup_panel.get_combined_minimum_size()
		popup_panel.size = p_size
		popup_panel.position = Vector2(
			roundf(full_w - p_size.x + 6.0 * _badge_scale),
			roundf(-p_size.y * 0.58)
		)
		popup_panel.visible = true
		popup_shown = true
		popup_rect_local = Rect2(popup_panel.position, p_size)
	else:
		popup_panel.visible = false

	if not bubble_text.is_empty():
		bubble_lbl.text = bubble_text
		bubble_style.bg_color = COLOR_CORAL_WARN if bubble_warn else COLOR_CHARCOAL_BAR
		var b_size: Vector2 = bubble_panel.get_combined_minimum_size()
		bubble_panel.size = b_size
		var bx: float = roundf((full_w - b_size.x) * 0.5)
		var by: float = roundf(-b_size.y - 4.0 * _badge_scale)
		if popup_shown and Rect2(Vector2(bx, by), b_size).intersects(popup_rect_local):
			by = roundf(popup_rect_local.position.y - b_size.y - 3.0 * _badge_scale)
		bubble_panel.position = Vector2(bx, by)
		bubble_panel.visible = true
	else:
		bubble_panel.visible = false

	return actual_h


func _apply_compact_pill(idx: int, badge: Dictionary, pos: Vector2, pill_w: float, pill_h: float) -> void:
	var slot: Dictionary = _compact_pills[idx]
	var pill_panel: PanelContainer = slot["panel"] as PanelContainer
	var pill_style: StyleBoxFlat = slot["pill_style"] as StyleBoxFlat
	var dot_style: StyleBoxFlat = slot["dot_style"] as StyleBoxFlat
	var name_lbl: Label = slot["name_lbl"] as Label

	var agent_id: String = str(badge.get("id", ""))
	var agent_name: String = str(badge.get("name", "Agente"))
	var accent_val: Variant = badge.get("accent", COLOR_BLUE)
	var accent: Color = accent_val as Color if accent_val is Color else COLOR_BLUE
	var is_hovered: bool = bool(badge.get("is_hovered", false))

	_compact_pill_ids[idx] = agent_id
	dot_style.bg_color = accent
	name_lbl.text = agent_name
	pill_style.border_color = COLOR_BLUE if is_hovered else COLOR_CARD_BORDER

	pill_panel.custom_minimum_size = Vector2(pill_w, pill_h)
	pill_panel.size = Vector2(pill_w, pill_h)
	pill_panel.position = pos
	pill_panel.visible = true


func _build_badge_pools() -> void:
	_full_cards.clear()
	_full_card_ids.clear()
	_compact_pills.clear()
	_compact_pill_ids.clear()

	for i: int in range(FULL_CARD_POOL_SIZE):
		var slot_root: Control = Control.new()
		slot_root.name = "FullBadge_%d" % i
		slot_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_root.visible = false
		_badges_layer.add_child(slot_root)

		var card_style: StyleBoxFlat = _make_white_card_style(COLOR_WHITE_CARD, 9, COLOR_CARD_BORDER, 1, 7, 4, 6)
		var card_panel: PanelContainer = PanelContainer.new()
		card_panel.mouse_filter = Control.MOUSE_FILTER_STOP
		card_panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card_panel.add_theme_stylebox_override("panel", card_style)
		card_panel.gui_input.connect(_on_full_card_gui_input.bind(i))
		slot_root.add_child(card_panel)

		var vbox: VBoxContainer = VBoxContainer.new()
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_theme_constant_override("separation", 2)
		card_panel.add_child(vbox)

		var name_lbl: Label = _make_label("AGENTE", 10, COLOR_TEXT_DARK, true)
		name_lbl.clip_text = true
		name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		vbox.add_child(name_lbl)

		var pills_row: HBoxContainer = HBoxContainer.new()
		pills_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pills_row.add_theme_constant_override("separation", 4)
		vbox.add_child(pills_row)

		var tag_style: StyleBoxFlat = _make_style(COLOR_BLUE, 4, Color.TRANSPARENT, 0, 5, 1)
		var tag_pill: PanelContainer = PanelContainer.new()
		tag_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag_pill.add_theme_stylebox_override("panel", tag_style)
		pills_row.add_child(tag_pill)

		var tag_lbl: Label = _make_label("TI", 9, Color.WHITE, true)
		tag_pill.add_child(tag_lbl)

		var energy_style: StyleBoxFlat = _make_style(COLOR_EMERALD, 4, Color.TRANSPARENT, 0, 5, 1)
		var energy_pill: PanelContainer = PanelContainer.new()
		energy_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		energy_pill.add_theme_stylebox_override("panel", energy_style)
		pills_row.add_child(energy_pill)

		var energy_lbl: Label = _make_label("100%", 9, Color.WHITE, true)
		energy_pill.add_child(energy_lbl)

		var status_lbl: Label = _make_label("TRABALHANDO", 9, COLOR_TEXT_MUTED, true)
		status_lbl.clip_text = true
		status_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		vbox.add_child(status_lbl)

		var bubble_style: StyleBoxFlat = _make_style(COLOR_CHARCOAL_BAR, 999, Color.TRANSPARENT, 0, 8, 2)
		bubble_style.shadow_color = Color(0.04, 0.06, 0.10, 0.22)
		bubble_style.shadow_size = 4
		bubble_style.shadow_offset = Vector2(0.0, 2.0)
		var bubble_panel: PanelContainer = PanelContainer.new()
		bubble_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bubble_panel.add_theme_stylebox_override("panel", bubble_style)
		bubble_panel.visible = false
		slot_root.add_child(bubble_panel)

		var bubble_lbl: Label = _make_label("", 9, Color.WHITE, true)
		bubble_panel.add_child(bubble_lbl)

		var popup_style: StyleBoxFlat = _make_style(COLOR_EMERALD, 999, Color.WHITE, 1, 7, 2)
		popup_style.shadow_color = Color(0.04, 0.10, 0.08, 0.24)
		popup_style.shadow_size = 4
		popup_style.shadow_offset = Vector2(0.0, 2.0)
		var popup_panel: PanelContainer = PanelContainer.new()
		popup_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		popup_panel.add_theme_stylebox_override("panel", popup_style)
		popup_panel.visible = false
		slot_root.add_child(popup_panel)

		var popup_lbl: Label = _make_label("", 9, Color.WHITE, true)
		popup_panel.add_child(popup_lbl)

		_full_cards.append({
			"root": slot_root,
			"card": card_panel,
			"card_style": card_style,
			"vbox": vbox,
			"name_lbl": name_lbl,
			"tag_style": tag_style,
			"tag_lbl": tag_lbl,
			"energy_style": energy_style,
			"energy_lbl": energy_lbl,
			"status_lbl": status_lbl,
			"bubble_panel": bubble_panel,
			"bubble_style": bubble_style,
			"bubble_lbl": bubble_lbl,
			"popup_panel": popup_panel,
			"popup_style": popup_style,
			"popup_lbl": popup_lbl,
		})
		_full_card_ids.append("")

	for j: int in range(COMPACT_PILL_POOL_SIZE):
		var pill_style: StyleBoxFlat = _make_white_card_style(Color(1.0, 1.0, 1.0, 0.94), 999, COLOR_CARD_BORDER, 1, 7, 2, 4)
		var pill_panel: PanelContainer = PanelContainer.new()
		pill_panel.name = "CompactPill_%d" % j
		pill_panel.mouse_filter = Control.MOUSE_FILTER_STOP
		pill_panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		pill_panel.add_theme_stylebox_override("panel", pill_style)
		pill_panel.gui_input.connect(_on_compact_pill_gui_input.bind(j))
		pill_panel.visible = false
		_badges_layer.add_child(pill_panel)

		var hbox: HBoxContainer = HBoxContainer.new()
		hbox.alignment = BoxContainer.ALIGNMENT_CENTER
		hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_theme_constant_override("separation", 5)
		pill_panel.add_child(hbox)

		var dot_wrap: CenterContainer = CenterContainer.new()
		dot_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_child(dot_wrap)

		var dot_style: StyleBoxFlat = _make_style(COLOR_BLUE, 999, Color.TRANSPARENT, 0, 0, 0)
		var dot: Panel = Panel.new()
		dot.custom_minimum_size = Vector2(7.0, 7.0)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.add_theme_stylebox_override("panel", dot_style)
		dot_wrap.add_child(dot)

		var name_lbl: Label = _make_label("Agente", 10, COLOR_TEXT_DARK, true)
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.clip_text = true
		name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		hbox.add_child(name_lbl)

		_compact_pills.append({
			"panel": pill_panel,
			"pill_style": pill_style,
			"dot": dot,
			"dot_style": dot_style,
			"name_lbl": name_lbl,
		})
		_compact_pill_ids.append("")


func _on_full_card_gui_input(event: InputEvent, idx: int) -> void:
	if _is_primary_press(event) and idx >= 0 and idx < _full_card_ids.size():
		var aid: String = _full_card_ids[idx]
		if not aid.is_empty():
			var card_panel: PanelContainer = _full_cards[idx]["card"] as PanelContainer
			card_panel.accept_event()
			agent_badge_clicked.emit(aid)


func _on_compact_pill_gui_input(event: InputEvent, idx: int) -> void:
	if _is_primary_press(event) and idx >= 0 and idx < _compact_pill_ids.size():
		var aid: String = _compact_pill_ids[idx]
		if not aid.is_empty():
			var pill_panel: PanelContainer = _compact_pills[idx]["panel"] as PanelContainer
			pill_panel.accept_event()
			agent_badge_clicked.emit(aid)


func _is_primary_press(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		return mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		return st.pressed
	return false


func _build_top_bar() -> void:
	_top_bar_margin = MarginContainer.new()
	_top_bar_margin.name = "TopBarMargin"
	_top_bar_margin.anchor_left = 0.0
	_top_bar_margin.anchor_top = 0.0
	_top_bar_margin.anchor_right = 1.0
	_top_bar_margin.anchor_bottom = 0.0
	_top_bar_margin.offset_left = 0.0
	_top_bar_margin.offset_top = 0.0
	_top_bar_margin.offset_right = 0.0
	_top_bar_margin.offset_bottom = 0.0
	_top_bar_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar_margin.add_theme_constant_override("margin_left", 10)
	_top_bar_margin.add_theme_constant_override("margin_right", 10)
	_top_bar_margin.add_theme_constant_override("margin_top", 0)
	_top_bar_margin.add_theme_constant_override("margin_bottom", 0)
	_root.add_child(_top_bar_margin)

	var center: CenterContainer = CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar_margin.add_child(center)

	_top_bar_style = StyleBoxFlat.new()
	_top_bar_style.bg_color = COLOR_CHARCOAL_BAR
	_top_bar_style.corner_radius_top_left = 0
	_top_bar_style.corner_radius_top_right = 0
	_top_bar_style.corner_radius_bottom_left = 14
	_top_bar_style.corner_radius_bottom_right = 14
	_top_bar_style.border_color = COLOR_CHARCOAL_BORDER
	_top_bar_style.border_width_left = 1
	_top_bar_style.border_width_right = 1
	_top_bar_style.border_width_top = 0
	_top_bar_style.border_width_bottom = 1
	_top_bar_style.content_margin_left = 16.0
	_top_bar_style.content_margin_right = 16.0
	_top_bar_style.content_margin_top = 8.0
	_top_bar_style.content_margin_bottom = 9.0
	_top_bar_style.shadow_color = COLOR_SHADOW_DARK
	_top_bar_style.shadow_size = 12
	_top_bar_style.shadow_offset = Vector2(0.0, 4.0)
	_top_bar_style.anti_aliasing = true

	_top_bar_panel = PanelContainer.new()
	_top_bar_panel.name = "TopCharcoalBar"
	_top_bar_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_top_bar_panel.add_theme_stylebox_override("panel", _top_bar_style)
	center.add_child(_top_bar_panel)

	_top_content_box = BoxContainer.new()
	_top_content_box.vertical = false
	_top_content_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_top_content_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_content_box.add_theme_constant_override("separation", 12)
	_top_bar_panel.add_child(_top_content_box)

	# Left section: Day & Time + Playback Speed buttons
	_top_left_row = HBoxContainer.new()
	_top_left_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_top_left_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_left_row.add_theme_constant_override("separation", 10)
	_top_content_box.add_child(_top_left_row)

	_clock_label = _make_label("Dia 1 · 09:00", 14, COLOR_TEXT_LIGHT, true)
	_top_left_row.add_child(_clock_label)

	var speed_row: HBoxContainer = HBoxContainer.new()
	speed_row.alignment = BoxContainer.ALIGNMENT_CENTER
	speed_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speed_row.add_theme_constant_override("separation", 4)
	_top_left_row.add_child(speed_row)

	var speed_labels: Array[String] = ["||", "1x", "2x", "3x"]
	_speed_buttons.clear()
	for i: int in range(speed_labels.size()):
		var btn: Button = _make_button(speed_labels[i], 12, true)
		btn.custom_minimum_size = Vector2(34.0, 26.0)
		var speed_val: float = _speed_values[i]
		btn.pressed.connect(func() -> void: speed_selected.emit(speed_val))
		speed_row.add_child(btn)
		_speed_buttons.append(btn)

	# Subtle divider between left & right sections
	_top_divider = Panel.new()
	_top_divider.custom_minimum_size = Vector2(1.0, 22.0)
	_top_divider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_top_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_divider.add_theme_stylebox_override("panel", _make_style(Color(1.0, 1.0, 1.0, 0.16), 1, Color.TRANSPARENT, 0, 0, 0))
	_top_content_box.add_child(_top_divider)

	# Right section: Deliveries + Team Mood
	_top_right_row = HBoxContainer.new()
	_top_right_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_top_right_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_right_row.add_theme_constant_override("separation", 8)
	_top_content_box.add_child(_top_right_row)

	_deliveries_pill = PanelContainer.new()
	_deliveries_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_deliveries_pill.add_theme_stylebox_override(
		"panel",
		_make_style(
			Color(COLOR_GOLD.r, COLOR_GOLD.g, COLOR_GOLD.b, 0.14),
			999,
			Color(COLOR_GOLD.r, COLOR_GOLD.g, COLOR_GOLD.b, 0.34),
			1,
			10,
			4
		)
	)
	_top_right_row.add_child(_deliveries_pill)

	_deliveries_label = _make_label("Entregas 0/%d" % OfficeData.GOAL_DELIVERIES, 13, COLOR_GOLD, true)
	_deliveries_pill.add_child(_deliveries_label)

	_mood_pill_style = _make_style(
		Color(COLOR_MINT.r, COLOR_MINT.g, COLOR_MINT.b, 0.14),
		999,
		Color(COLOR_MINT.r, COLOR_MINT.g, COLOR_MINT.b, 0.36),
		1,
		10,
		4
	)
	_mood_pill = PanelContainer.new()
	_mood_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mood_pill.add_theme_stylebox_override("panel", _mood_pill_style)
	_top_right_row.add_child(_mood_pill)

	var mood_hbox: HBoxContainer = HBoxContainer.new()
	mood_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	mood_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mood_hbox.add_theme_constant_override("separation", 6)
	_mood_pill.add_child(mood_hbox)

	var dot_wrap: CenterContainer = CenterContainer.new()
	dot_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mood_hbox.add_child(dot_wrap)

	_mood_dot_style = _make_style(COLOR_MINT, 999, Color.TRANSPARENT, 0, 0, 0)
	_mood_dot = Panel.new()
	_mood_dot.custom_minimum_size = Vector2(8.0, 8.0)
	_mood_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mood_dot.add_theme_stylebox_override("panel", _mood_dot_style)
	dot_wrap.add_child(_mood_dot)

	_mood_label = _make_label("Clima 92%", 13, COLOR_MINT, true)
	mood_hbox.add_child(_mood_label)

	_active_speed_idx = 1
	_refresh_speed_button_styles()


func _refresh_speed_button_styles() -> void:
	var pad_x: int = int(roundf(8.0 * _ui_boost))
	var pad_y: int = int(roundf(3.0 * _ui_boost))
	var rad: int = int(roundf(8.0 * _ui_boost))
	for i: int in range(_speed_buttons.size()):
		var btn: Button = _speed_buttons[i]
		if i == _active_speed_idx:
			_apply_button_theme(
				btn,
				COLOR_CORAL_ACTIVE,
				COLOR_CORAL_HOVER,
				COLOR_CORAL_PRESSED,
				Color.WHITE,
				rad,
				pad_x,
				pad_y,
				Color(1.0, 1.0, 1.0, 0.22)
			)
		else:
			_apply_button_theme(
				btn,
				COLOR_CHARCOAL_BTN,
				COLOR_CHARCOAL_BTN_HOVER,
				COLOR_CHARCOAL_BTN_PRESSED,
				COLOR_TEXT_LIGHT_MUTED,
				rad,
				pad_x,
				pad_y,
				Color(1.0, 1.0, 1.0, 0.08)
			)


func _build_company_summary_card() -> void:
	_company_wrap = MarginContainer.new()
	_company_wrap.name = "CompanySummaryWrap"
	_company_wrap.anchor_left = 1.0
	_company_wrap.anchor_top = 0.0
	_company_wrap.anchor_right = 1.0
	_company_wrap.anchor_bottom = 0.0
	_company_wrap.offset_left = 0.0
	_company_wrap.offset_top = 0.0
	_company_wrap.offset_right = 0.0
	_company_wrap.offset_bottom = 0.0
	_company_wrap.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_company_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_company_wrap.add_theme_constant_override("margin_right", 14)
	_company_wrap.add_theme_constant_override("margin_top", 12)
	_root.add_child(_company_wrap)

	_company_vbox = VBoxContainer.new()
	_company_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_company_vbox.add_theme_constant_override("separation", 8)
	_company_wrap.add_child(_company_vbox)

	# White pill Coffee Bell button above the card
	var btn_align: HBoxContainer = HBoxContainer.new()
	btn_align.alignment = BoxContainer.ALIGNMENT_END
	btn_align.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_company_vbox.add_child(btn_align)

	_top_coffee_btn = _make_button("%sCafé geral" % _coffee_glyph, 13, true)
	_top_coffee_btn.custom_minimum_size = Vector2(130.0, 34.0)
	_apply_white_pill_button(_top_coffee_btn, COLOR_TERRACOTTA, Color("#b84f14"), 999, 14, 6)
	_top_coffee_btn.pressed.connect(func() -> void: coffee_bell_pressed.emit())
	btn_align.add_child(_top_coffee_btn)

	# Crisp White Company Summary Card
	_company_card_style = _make_white_card_style(COLOR_WHITE_CARD, 14, COLOR_CARD_BORDER, 1, 14, 12, 10)
	_company_card = PanelContainer.new()
	_company_card.name = "CompanySummaryCard"
	_company_card.custom_minimum_size = Vector2(218.0, 0.0)
	_company_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_company_card.add_theme_stylebox_override("panel", _company_card_style)
	_company_vbox.add_child(_company_card)

	var card_vbox: VBoxContainer = VBoxContainer.new()
	card_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_vbox.add_theme_constant_override("separation", 8)
	_company_card.add_child(card_vbox)

	# Header: colored accent dot + bold dark "Escritório AI Native"
	var header: HBoxContainer = HBoxContainer.new()
	header.alignment = BoxContainer.ALIGNMENT_BEGIN
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 7)
	card_vbox.add_child(header)

	var dot_wrap: CenterContainer = CenterContainer.new()
	dot_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(dot_wrap)

	var brand_dot: Panel = Panel.new()
	brand_dot.custom_minimum_size = Vector2(9.0, 9.0)
	brand_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand_dot.add_theme_stylebox_override("panel", _make_style(COLOR_EMERALD, 999, Color.TRANSPARENT, 0, 0, 0))
	dot_wrap.add_child(brand_dot)

	_company_title_label = _make_label("Escritório AI Native", 13, COLOR_TEXT_DARK, true)
	header.add_child(_company_title_label)

	# Compact 2x2 stats grid
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	card_vbox.add_child(grid)

	_company_stat_deliveries = _add_company_stat_chip(grid, "Entregas 0/%d" % OfficeData.GOAL_DELIVERIES, COLOR_AMBER)
	_company_stat_mood = _add_company_stat_chip(grid, "Clima 92%", COLOR_EMERALD)
	_company_stat_coffees = _add_company_stat_chip(grid, "Cafés 0", COLOR_TEXT_DARK)
	_company_stat_visits = _add_company_stat_chip(grid, "Visitas 0", COLOR_BLUE)

	# Subtle divider
	var div: Panel = Panel.new()
	div.custom_minimum_size = Vector2(0.0, 1.0)
	div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	div.add_theme_stylebox_override("panel", _make_style(COLOR_SUBTLE_DIVIDER, 0, Color.TRANSPARENT, 0, 0, 0))
	card_vbox.add_child(div)

	# Next goal footer
	var goal_col: VBoxContainer = VBoxContainer.new()
	goal_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goal_col.add_theme_constant_override("separation", 1)
	card_vbox.add_child(goal_col)

	_company_goal_title = _make_label("Aguardando agentes", 10, COLOR_TEXT_MUTED, true)
	goal_col.add_child(_company_goal_title)

	_company_goal_desc = _make_label("Conecte via OpenBot (agents.json)", 12, COLOR_TEXT_DARK, true)
	_company_goal_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal_col.add_child(_company_goal_desc)


func _add_company_stat_chip(parent: GridContainer, initial_text: String, text_color: Color) -> Label:
	var chip: PanelContainer = PanelContainer.new()
	chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_theme_stylebox_override("panel", _make_style(COLOR_SOFT_GRAY, 8, COLOR_SUBTLE_DIVIDER, 1, 8, 4))
	parent.add_child(chip)

	var lbl: Label = _make_label(initial_text, 11, text_color, true)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chip.add_child(lbl)
	return lbl


func _build_bottom_dock() -> void:
	_bottom_dock_margin = MarginContainer.new()
	_bottom_dock_margin.name = "BottomActionDockMargin"
	_bottom_dock_margin.anchor_left = 0.0
	_bottom_dock_margin.anchor_top = 1.0
	_bottom_dock_margin.anchor_right = 1.0
	_bottom_dock_margin.anchor_bottom = 1.0
	_bottom_dock_margin.offset_left = 0.0
	_bottom_dock_margin.offset_top = 0.0
	_bottom_dock_margin.offset_right = 0.0
	_bottom_dock_margin.offset_bottom = 0.0
	_bottom_dock_margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bottom_dock_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_dock_margin.add_theme_constant_override("margin_left", 10)
	_bottom_dock_margin.add_theme_constant_override("margin_right", 10)
	_bottom_dock_margin.add_theme_constant_override("margin_bottom", 14)
	_root.add_child(_bottom_dock_margin)

	var center: CenterContainer = CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_dock_margin.add_child(center)

	_bottom_dock_row = HBoxContainer.new()
	_bottom_dock_row.name = "BottomActionDock"
	_bottom_dock_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_bottom_dock_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_dock_row.add_theme_constant_override("separation", 10)
	center.add_child(_bottom_dock_row)

	_dock_coffee_btn = _make_button("%sCafé geral" % _coffee_glyph, 13, true)
	_dock_coffee_btn.custom_minimum_size = Vector2(124.0, 40.0)
	_apply_button_theme(
		_dock_coffee_btn,
		COLOR_TERRACOTTA,
		COLOR_TERRACOTTA_HOVER,
		COLOR_TERRACOTTA_PRESSED,
		Color.WHITE,
		999,
		16,
		8,
		Color(1.0, 1.0, 1.0, 0.35),
		true
	)
	_dock_coffee_btn.pressed.connect(func() -> void: coffee_bell_pressed.emit())
	_bottom_dock_row.add_child(_dock_coffee_btn)

	_dock_zoom_out_btn = _make_button("−", 18, true)
	_dock_zoom_out_btn.custom_minimum_size = Vector2(40.0, 40.0)
	_apply_white_pill_button(_dock_zoom_out_btn, COLOR_CARD_BORDER, COLOR_TEXT_DARK, 999, 0, 0)
	_dock_zoom_out_btn.pressed.connect(func() -> void: zoom_out_pressed.emit())
	_bottom_dock_row.add_child(_dock_zoom_out_btn)

	_dock_zoom_in_btn = _make_button("+", 18, true)
	_dock_zoom_in_btn.custom_minimum_size = Vector2(40.0, 40.0)
	_apply_white_pill_button(_dock_zoom_in_btn, COLOR_CARD_BORDER, COLOR_TEXT_DARK, 999, 0, 0)
	_dock_zoom_in_btn.pressed.connect(func() -> void: zoom_in_pressed.emit())
	_bottom_dock_row.add_child(_dock_zoom_in_btn)

	_dock_center_btn = _make_button("1:1", 13, true)
	_dock_center_btn.custom_minimum_size = Vector2(46.0, 40.0)
	_apply_white_pill_button(_dock_center_btn, COLOR_CARD_BORDER, COLOR_TEXT_DARK, 999, 0, 0)
	_dock_center_btn.pressed.connect(func() -> void: reset_camera_pressed.emit())
	_bottom_dock_row.add_child(_dock_center_btn)


func _build_agent_inspector_card() -> void:
	_agent_card_margin = MarginContainer.new()
	_agent_card_margin.name = "AgentInspectorMargin"
	_agent_card_margin.anchor_left = 0.0
	_agent_card_margin.anchor_top = 1.0
	_agent_card_margin.anchor_right = 1.0
	_agent_card_margin.anchor_bottom = 1.0
	_agent_card_margin.offset_left = 0.0
	_agent_card_margin.offset_top = 0.0
	_agent_card_margin.offset_right = 0.0
	_agent_card_margin.offset_bottom = 0.0
	_agent_card_margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_agent_card_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_agent_card_margin.add_theme_constant_override("margin_left", 10)
	_agent_card_margin.add_theme_constant_override("margin_right", 10)
	_agent_card_margin.add_theme_constant_override("margin_bottom", 14)
	_root.add_child(_agent_card_margin)

	var center: CenterContainer = CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_agent_card_margin.add_child(center)

	_agent_card_style = _make_white_card_style(COLOR_WHITE_INSPECTOR, 16, COLOR_BLUE, 1, 16, 14, 14)
	_agent_card_style.border_width_left = 5
	_agent_card_style.border_width_top = 1
	_agent_card_style.border_width_right = 1
	_agent_card_style.border_width_bottom = 1

	_agent_card = PanelContainer.new()
	_agent_card.name = "AgentInspectorCard"
	_agent_card.custom_minimum_size = Vector2(360.0, 0.0)
	_agent_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_agent_card.add_theme_stylebox_override("panel", _agent_card_style)
	center.add_child(_agent_card)

	_agent_vbox = VBoxContainer.new()
	_agent_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_agent_vbox.add_theme_constant_override("separation", 10)
	_agent_card.add_child(_agent_vbox)

	# Header: Sector Tag Pill + Bold Dark "Name · Setor" + Subtitle + Round "×" Close
	var header: HBoxContainer = HBoxContainer.new()
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 10)
	_agent_vbox.add_child(header)

	_agent_tag_style = _make_style(COLOR_BLUE, 7, Color.TRANSPARENT, 0, 9, 4)
	_agent_tag_pill = PanelContainer.new()
	_agent_tag_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_agent_tag_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_agent_tag_pill.add_theme_stylebox_override("panel", _agent_tag_style)
	header.add_child(_agent_tag_pill)

	_agent_tag_label = _make_label("TI", 11, Color.WHITE, true)
	_agent_tag_pill.add_child(_agent_tag_label)

	var title_col: VBoxContainer = VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_col.add_theme_constant_override("separation", 1)
	header.add_child(title_col)

	_agent_name_label = _make_label("Agente · Setor", 15, COLOR_TEXT_DARK, true)
	_agent_name_label.clip_text = true
	_agent_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_col.add_child(_agent_name_label)

	_agent_role_label = _make_label("Função · Trabalhando", 12, COLOR_TEXT_MUTED, false)
	_agent_role_label.clip_text = true
	_agent_role_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_col.add_child(_agent_role_label)

	_agent_close_btn = _make_button("×", 16, true)
	_agent_close_btn.custom_minimum_size = Vector2(30.0, 30.0)
	_agent_close_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_apply_button_theme(
		_agent_close_btn,
		COLOR_SOFT_GRAY,
		Color("#e4eaf2"),
		Color("#d6dee9"),
		COLOR_TEXT_DARK,
		999,
		0,
		0,
		COLOR_CARD_BORDER
	)
	_agent_close_btn.pressed.connect(func() -> void: close_selection_pressed.emit())
	header.add_child(_agent_close_btn)

	# Needs Row: Energia, Social, Foco
	_agent_needs_row = HBoxContainer.new()
	_agent_needs_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_agent_needs_row.add_theme_constant_override("separation", 10)
	_agent_vbox.add_child(_agent_needs_row)

	var energy_refs: Dictionary = _create_need_column("Energia")
	_energy_title_label = energy_refs["title"] as Label
	_energy_val_label = energy_refs["value"] as Label
	_energy_bar = energy_refs["bar"] as ProgressBar
	_energy_fill_style = energy_refs["fill"] as StyleBoxFlat
	_agent_needs_row.add_child(energy_refs["root"] as Control)

	var social_refs: Dictionary = _create_need_column("Social")
	_social_title_label = social_refs["title"] as Label
	_social_val_label = social_refs["value"] as Label
	_social_bar = social_refs["bar"] as ProgressBar
	_social_fill_style = social_refs["fill"] as StyleBoxFlat
	_agent_needs_row.add_child(social_refs["root"] as Control)

	var focus_refs: Dictionary = _create_need_column("Foco")
	_focus_title_label = focus_refs["title"] as Label
	_focus_val_label = focus_refs["value"] as Label
	_focus_bar = focus_refs["bar"] as ProgressBar
	_focus_fill_style = focus_refs["fill"] as StyleBoxFlat
	_agent_needs_row.add_child(focus_refs["root"] as Control)

	# Action buttons row
	_agent_actions_row = HBoxContainer.new()
	_agent_actions_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_agent_actions_row.add_theme_constant_override("separation", 8)
	_agent_vbox.add_child(_agent_actions_row)

	_btn_coffee = _make_button("Pausa café", 13, true)
	_btn_coffee.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_coffee.custom_minimum_size = Vector2(0.0, 34.0)
	_apply_button_theme(_btn_coffee, COLOR_TERRACOTTA, COLOR_TERRACOTTA_HOVER, COLOR_TERRACOTTA_PRESSED, Color.WHITE, 10, 8, 6)
	_btn_coffee.pressed.connect(func() -> void: action_coffee_pressed.emit())
	_agent_actions_row.add_child(_btn_coffee)

	_btn_visit = _make_button("Visitar colega", 13, true)
	_btn_visit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_visit.custom_minimum_size = Vector2(0.0, 34.0)
	_apply_button_theme(_btn_visit, COLOR_BLUE, COLOR_BLUE_HOVER, COLOR_BLUE_PRESSED, Color.WHITE, 10, 8, 6)
	_btn_visit.pressed.connect(func() -> void: action_visit_pressed.emit())
	_agent_actions_row.add_child(_btn_visit)

	_btn_work = _make_button("Voltar à mesa", 13, true)
	_btn_work.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_work.custom_minimum_size = Vector2(0.0, 34.0)
	_apply_button_theme(_btn_work, COLOR_EMERALD, COLOR_EMERALD_HOVER, COLOR_EMERALD_PRESSED, Color.WHITE, 10, 8, 6)
	_btn_work.pressed.connect(func() -> void: action_work_pressed.emit())
	_agent_actions_row.add_child(_btn_work)


func _create_need_column(label_text: String) -> Dictionary:
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 4)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top_row)

	var title_lbl: Label = _make_label(label_text, 11, COLOR_TEXT_MUTED, true)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(title_lbl)

	var val_lbl: Label = _make_label("100%", 11, COLOR_TEXT_DARK, true)
	top_row.add_child(val_lbl)

	var fill_style: StyleBoxFlat = _make_style(COLOR_EMERALD, 5, Color.TRANSPARENT, 0, 0, 0)
	var bar: ProgressBar = ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = 100.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0.0, 8.0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", _make_style(COLOR_TRACK_BG, 5, COLOR_SUBTLE_DIVIDER, 1, 0, 0))
	bar.add_theme_stylebox_override("fill", fill_style)
	col.add_child(bar)

	return {
		"root": col,
		"title": title_lbl,
		"value": val_lbl,
		"bar": bar,
		"fill": fill_style,
	}


func _set_need_bar(bar: ProgressBar, fill_style: StyleBoxFlat, val_label: Label, pct: float, healthy_color: Color) -> void:
	bar.value = pct
	var int_pct: int = int(roundf(pct))
	val_label.text = "%d%%" % int_pct
	var fill_color: Color = healthy_color
	if pct < 28.0:
		fill_color = COLOR_CORAL_WARN
	elif pct < 52.0:
		fill_color = COLOR_AMBER
	fill_style.bg_color = fill_color
	val_label.add_theme_color_override("font_color", COLOR_CORAL_WARN if pct < 28.0 else COLOR_TEXT_DARK)


func _build_start_overlay() -> void:
	_start_overlay = ColorRect.new()
	_start_overlay.name = "StartOverlay"
	_start_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_start_overlay.color = Color(0.12, 0.16, 0.22, 0.48)
	_start_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_start_overlay)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_start_overlay.add_child(center)

	_start_card = PanelContainer.new()
	_start_card.name = "StartCard"
	_start_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_start_card.add_theme_stylebox_override("panel", _make_white_card_style(COLOR_WHITE_MODAL, 20, COLOR_CARD_BORDER, 1, 30, 26, 22))
	center.add_child(_start_card)

	_start_vbox = VBoxContainer.new()
	_start_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_start_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_start_vbox.add_theme_constant_override("separation", 14)
	_start_card.add_child(_start_vbox)

	var eyebrow_center: CenterContainer = CenterContainer.new()
	eyebrow_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_start_vbox.add_child(eyebrow_center)

	var eyebrow_pill: PanelContainer = PanelContainer.new()
	eyebrow_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eyebrow_pill.add_theme_stylebox_override(
		"panel",
		_make_style(Color(COLOR_BLUE.r, COLOR_BLUE.g, COLOR_BLUE.b, 0.12), 999, Color(COLOR_BLUE.r, COLOR_BLUE.g, COLOR_BLUE.b, 0.32), 1, 12, 4)
	)
	eyebrow_center.add_child(eyebrow_pill)

	_start_eyebrow_label = _make_label("ROTINA AI-NATIVE", 11, COLOR_BLUE, true)
	eyebrow_pill.add_child(_start_eyebrow_label)

	_start_title_label = _make_label("Escritório AI Native", 30, COLOR_TEXT_DARK, true)
	_start_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_start_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_start_vbox.add_child(_start_title_label)

	_start_subtitle_label = _make_label(
		"Acompanhe seus agentes de IA trabalhando nos setores, tomando café e visitando mesas. Pronto para conectar ao OpenBot via agents.json.",
		15,
		COLOR_TEXT_MUTED,
		false
	)
	_start_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_start_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_start_vbox.add_child(_start_subtitle_label)

	var hint_box: PanelContainer = PanelContainer.new()
	hint_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_box.add_theme_stylebox_override("panel", _make_style(COLOR_SOFT_GRAY, 12, COLOR_SUBTLE_DIVIDER, 1, 16, 12))
	_start_vbox.add_child(hint_box)

	_start_hint_label = _make_label(
		"Inicia zerado até conectar seus agentes via agents.json (OpenBot).\nMeta: %d entregas · Clique num agente · Espaço: café geral · Setas ou arraste: câmera" % OfficeData.GOAL_DELIVERIES,
		13,
		COLOR_TEXT_DARK,
		false
	)
	_start_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_start_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_box.add_child(_start_hint_label)

	var btn_wrap: CenterContainer = CenterContainer.new()
	btn_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_start_vbox.add_child(btn_wrap)

	_start_button = _make_button("Abrir Escritório", 16, true)
	_start_button.custom_minimum_size = Vector2(230.0, 46.0)
	_apply_button_theme(_start_button, COLOR_EMERALD, COLOR_EMERALD_HOVER, COLOR_EMERALD_PRESSED, Color.WHITE, 12, 26, 10, Color.TRANSPARENT, true)
	_start_button.pressed.connect(func() -> void: start_pressed.emit())
	btn_wrap.add_child(_start_button)


func _build_end_overlay() -> void:
	_end_overlay = ColorRect.new()
	_end_overlay.name = "EndOverlay"
	_end_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_end_overlay.color = Color(0.12, 0.16, 0.22, 0.50)
	_end_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_end_overlay)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_overlay.add_child(center)

	_end_card = PanelContainer.new()
	_end_card.name = "EndCard"
	_end_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_end_card.add_theme_stylebox_override("panel", _make_white_card_style(COLOR_WHITE_MODAL, 20, COLOR_CARD_BORDER, 2, 28, 24, 22))
	center.add_child(_end_card)

	_end_vbox = VBoxContainer.new()
	_end_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_end_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_vbox.add_theme_constant_override("separation", 14)
	_end_card.add_child(_end_vbox)

	var badge_center: CenterContainer = CenterContainer.new()
	badge_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_vbox.add_child(badge_center)

	_end_badge_panel = PanelContainer.new()
	_end_badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_badge_panel.add_theme_stylebox_override(
		"panel",
		_make_style(Color(COLOR_EMERALD.r, COLOR_EMERALD.g, COLOR_EMERALD.b, 0.14), 999, Color(COLOR_EMERALD.r, COLOR_EMERALD.g, COLOR_EMERALD.b, 0.42), 1, 12, 4)
	)
	badge_center.add_child(_end_badge_panel)

	_end_badge_label = _make_label("EXPEDIENTE FECHADO", 11, COLOR_EMERALD, true)
	_end_badge_panel.add_child(_end_badge_label)

	_end_title_label = _make_label("Expediente concluído!", 26, COLOR_TEXT_DARK, true)
	_end_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_vbox.add_child(_end_title_label)

	_end_reason_label = _make_label("", 15, COLOR_TEXT_MUTED, false)
	_end_reason_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_reason_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_vbox.add_child(_end_reason_label)

	var stats_box: PanelContainer = PanelContainer.new()
	stats_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats_box.add_theme_stylebox_override("panel", _make_style(COLOR_SOFT_GRAY, 12, COLOR_SUBTLE_DIVIDER, 1, 16, 10))
	_end_vbox.add_child(stats_box)

	_end_stats_label = _make_label("Entregas: 0  ·  Cafés: 0  ·  Visitas: 0", 14, COLOR_TEXT_DARK, true)
	_end_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_box.add_child(_end_stats_label)

	var btn_wrap: CenterContainer = CenterContainer.new()
	btn_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_vbox.add_child(btn_wrap)

	_restart_button = _make_button("Jogar de novo", 16, true)
	_restart_button.custom_minimum_size = Vector2(220.0, 44.0)
	_apply_button_theme(_restart_button, COLOR_BLUE, COLOR_BLUE_HOVER, COLOR_BLUE_PRESSED, Color.WHITE, 12, 26, 10, Color.TRANSPARENT, true)
	_restart_button.pressed.connect(func() -> void: restart_pressed.emit())
	btn_wrap.add_child(_restart_button)


func _on_viewport_resized() -> void:
	_apply_responsive_layout()


func _apply_responsive_layout() -> void:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		vp_size = Vector2(1280.0, 720.0)

	var portrait: bool = vp_size.y > vp_size.x * 1.15
	var narrow: bool = vp_size.x < 680.0 or portrait
	var short_screen: bool = vp_size.y < 520.0

	if portrait and vp_size.x >= 900.0:
		_ui_boost = 1.75
		_badge_scale = 1.35
	elif vp_size.x < 500.0:
		_ui_boost = 0.88
		_badge_scale = 0.84
	elif short_screen:
		_ui_boost = 0.92
		_badge_scale = 0.92
	else:
		_ui_boost = 1.0
		_badge_scale = 1.0

	_show_company_card = (not portrait) and (vp_size.x >= 680.0)
	if _is_playing:
		_company_wrap.visible = _show_company_card
	else:
		_company_wrap.visible = false

	var ub: float = _ui_boost

	# 1. Top-Center Dark Charcoal Bar
	_top_content_box.vertical = narrow
	_top_divider.visible = not narrow
	_top_content_box.add_theme_constant_override("separation", int(roundf((6.0 if narrow else 12.0) * ub)))
	_top_left_row.add_theme_constant_override("separation", int(roundf(8.0 * ub)))
	_top_right_row.add_theme_constant_override("separation", int(roundf(8.0 * ub)))
	_top_bar_style.corner_radius_bottom_left = int(roundf(14.0 * ub))
	_top_bar_style.corner_radius_bottom_right = int(roundf(14.0 * ub))
	_top_bar_style.content_margin_left = 14.0 * ub
	_top_bar_style.content_margin_right = 14.0 * ub
	_top_bar_style.content_margin_top = (6.0 if short_screen else 8.0) * ub
	_top_bar_style.content_margin_bottom = (7.0 if short_screen else 9.0) * ub

	_clock_label.add_theme_font_size_override("font_size", int(roundf(14.0 * ub)))
	_deliveries_label.add_theme_font_size_override("font_size", int(roundf(13.0 * ub)))
	_mood_label.add_theme_font_size_override("font_size", int(roundf(13.0 * ub)))
	_mood_dot.custom_minimum_size = Vector2(8.0 * ub, 8.0 * ub)
	for btn: Button in _speed_buttons:
		btn.add_theme_font_size_override("font_size", int(roundf(12.0 * ub)))
		btn.custom_minimum_size = Vector2(34.0 * ub, 26.0 * ub)
	_refresh_speed_button_styles()

	# 2. Top-Right Company Summary Card
	_company_wrap.add_theme_constant_override("margin_right", int(roundf(14.0 * ub)))
	_company_wrap.add_theme_constant_override("margin_top", int(roundf(10.0 * ub)))
	_company_card.custom_minimum_size = Vector2(216.0 * ub, 0.0)
	_top_coffee_btn.add_theme_font_size_override("font_size", int(roundf(13.0 * ub)))
	_top_coffee_btn.custom_minimum_size = Vector2(132.0 * ub, 34.0 * ub)
	_company_title_label.add_theme_font_size_override("font_size", int(roundf(13.0 * ub)))
	_company_stat_deliveries.add_theme_font_size_override("font_size", int(roundf(11.0 * ub)))
	_company_stat_mood.add_theme_font_size_override("font_size", int(roundf(11.0 * ub)))
	_company_stat_coffees.add_theme_font_size_override("font_size", int(roundf(11.0 * ub)))
	_company_stat_visits.add_theme_font_size_override("font_size", int(roundf(11.0 * ub)))
	_company_goal_title.add_theme_font_size_override("font_size", int(roundf(10.0 * ub)))
	_company_goal_desc.add_theme_font_size_override("font_size", int(roundf(12.0 * ub)))

	# 3. Bottom Center Circular White Action Dock
	_bottom_dock_margin.add_theme_constant_override("margin_bottom", int(roundf((10.0 if short_screen else 16.0) * ub)))
	_bottom_dock_row.add_theme_constant_override("separation", int(roundf(10.0 * ub)))
	var circle_sz: float = roundf((36.0 if short_screen else 42.0) * ub)
	_dock_coffee_btn.custom_minimum_size = Vector2(roundf(126.0 * ub), circle_sz)
	_dock_coffee_btn.add_theme_font_size_override("font_size", int(roundf(13.0 * ub)))
	_dock_zoom_out_btn.custom_minimum_size = Vector2(circle_sz, circle_sz)
	_dock_zoom_out_btn.add_theme_font_size_override("font_size", int(roundf(18.0 * ub)))
	_dock_zoom_in_btn.custom_minimum_size = Vector2(circle_sz, circle_sz)
	_dock_zoom_in_btn.add_theme_font_size_override("font_size", int(roundf(18.0 * ub)))
	_dock_center_btn.custom_minimum_size = Vector2(circle_sz, circle_sz)
	_dock_center_btn.add_theme_font_size_override("font_size", int(roundf(16.0 * ub)))

	# 4. Bottom Center White Agent Inspector Card
	var card_w: float = minf(520.0 * ub, maxf(310.0, vp_size.x - 24.0))
	_agent_card.custom_minimum_size = Vector2(card_w, 0.0)
	_agent_card_style.content_margin_left = 15.0 * ub
	_agent_card_style.content_margin_right = 15.0 * ub
	_agent_card_style.content_margin_top = 12.0 * ub
	_agent_card_style.content_margin_bottom = 12.0 * ub
	_agent_card_style.border_width_left = maxi(4, int(roundf(5.0 * ub)))
	_agent_vbox.add_theme_constant_override("separation", int(roundf((8.0 if short_screen else 10.0) * ub)))
	_agent_needs_row.add_theme_constant_override("separation", int(roundf(10.0 * ub)))
	_agent_actions_row.add_theme_constant_override("separation", int(roundf(8.0 * ub)))
	_agent_card_margin.add_theme_constant_override("margin_bottom", int(roundf((8.0 if short_screen else 14.0) * ub)))

	_agent_tag_label.add_theme_font_size_override("font_size", int(roundf(11.0 * ub)))
	_agent_name_label.add_theme_font_size_override("font_size", int(roundf(15.0 * ub)))
	_agent_role_label.add_theme_font_size_override("font_size", int(roundf(12.0 * ub)))
	_agent_close_btn.custom_minimum_size = Vector2(roundf(30.0 * ub), roundf(30.0 * ub))
	_agent_close_btn.add_theme_font_size_override("font_size", int(roundf(16.0 * ub)))

	var need_font: int = int(roundf(11.0 * ub))
	var bar_h: float = roundf(8.0 * ub)
	_energy_title_label.add_theme_font_size_override("font_size", need_font)
	_social_title_label.add_theme_font_size_override("font_size", need_font)
	_focus_title_label.add_theme_font_size_override("font_size", need_font)
	_energy_val_label.add_theme_font_size_override("font_size", need_font)
	_social_val_label.add_theme_font_size_override("font_size", need_font)
	_focus_val_label.add_theme_font_size_override("font_size", need_font)
	_energy_bar.custom_minimum_size = Vector2(0.0, bar_h)
	_social_bar.custom_minimum_size = Vector2(0.0, bar_h)
	_focus_bar.custom_minimum_size = Vector2(0.0, bar_h)

	var action_font: int = int(roundf(12.5 * ub))
	var action_h: float = roundf((30.0 if short_screen else 34.0) * ub)
	_btn_coffee.add_theme_font_size_override("font_size", action_font)
	_btn_visit.add_theme_font_size_override("font_size", action_font)
	_btn_work.add_theme_font_size_override("font_size", action_font)
	_btn_coffee.custom_minimum_size = Vector2(0.0, action_h)
	_btn_visit.custom_minimum_size = Vector2(0.0, action_h)
	_btn_work.custom_minimum_size = Vector2(0.0, action_h)

	# 5. Start & End Modal Cards
	var start_w: float = minf(520.0 * ub, maxf(300.0, vp_size.x - 36.0))
	_start_card.custom_minimum_size = Vector2(start_w, 0.0)
	_start_vbox.add_theme_constant_override("separation", int(roundf((10.0 if short_screen else 14.0) * ub)))
	_start_card.add_theme_stylebox_override(
		"panel",
		_make_white_card_style(
			COLOR_WHITE_MODAL,
			int(roundf(20.0 * ub)),
			COLOR_CARD_BORDER,
			1,
			int(roundf(28.0 * ub)),
			int(roundf((18.0 if short_screen else 26.0) * ub)),
			22
		)
	)
	_start_eyebrow_label.add_theme_font_size_override("font_size", int(roundf(11.0 * ub)))
	_start_title_label.add_theme_font_size_override("font_size", int(roundf((26.0 if short_screen else 30.0) * ub)))
	_start_subtitle_label.add_theme_font_size_override("font_size", int(roundf(15.0 * ub)))
	_start_hint_label.add_theme_font_size_override("font_size", int(roundf(13.0 * ub)))
	_start_button.add_theme_font_size_override("font_size", int(roundf(16.0 * ub)))
	_start_button.custom_minimum_size = Vector2(minf(240.0 * ub, start_w - 40.0), roundf((40.0 if short_screen else 46.0) * ub))

	var end_w: float = minf(480.0 * ub, maxf(300.0, vp_size.x - 36.0))
	_end_card.custom_minimum_size = Vector2(end_w, 0.0)
	_end_vbox.add_theme_constant_override("separation", int(roundf((10.0 if short_screen else 14.0) * ub)))
	_end_badge_label.add_theme_font_size_override("font_size", int(roundf(11.0 * ub)))
	_end_title_label.add_theme_font_size_override("font_size", int(roundf(26.0 * ub)))
	_end_reason_label.add_theme_font_size_override("font_size", int(roundf(15.0 * ub)))
	_end_stats_label.add_theme_font_size_override("font_size", int(roundf(14.0 * ub)))
	_restart_button.add_theme_font_size_override("font_size", int(roundf(16.0 * ub)))
	_restart_button.custom_minimum_size = Vector2(minf(230.0 * ub, end_w - 40.0), roundf(44.0 * ub))

	# 6. Pooled Floating Agent Badges typography & padding
	var bs: float = _badge_scale
	var full_name_sz: int = int(roundf(10.0 * bs))
	var full_pill_sz: int = int(roundf(9.0 * bs))
	var full_status_sz: int = int(roundf(9.0 * bs))
	var full_pad_x: float = roundf(7.0 * bs)
	var full_pad_y: float = roundf(4.0 * bs)
	var full_rad: int = int(roundf(9.0 * bs))
	var mini_pad_x: float = roundf(5.0 * bs)
	var mini_pad_y: float = maxf(1.0, roundf(1.5 * bs))

	for slot: Dictionary in _full_cards:
		var c_style: StyleBoxFlat = slot["card_style"] as StyleBoxFlat
		c_style.content_margin_left = full_pad_x
		c_style.content_margin_right = full_pad_x
		c_style.content_margin_top = full_pad_y
		c_style.content_margin_bottom = full_pad_y
		c_style.corner_radius_top_left = full_rad
		c_style.corner_radius_top_right = full_rad
		c_style.corner_radius_bottom_left = full_rad
		c_style.corner_radius_bottom_right = full_rad
		var t_style: StyleBoxFlat = slot["tag_style"] as StyleBoxFlat
		t_style.content_margin_left = mini_pad_x
		t_style.content_margin_right = mini_pad_x
		t_style.content_margin_top = mini_pad_y
		t_style.content_margin_bottom = mini_pad_y
		var e_style: StyleBoxFlat = slot["energy_style"] as StyleBoxFlat
		e_style.content_margin_left = mini_pad_x
		e_style.content_margin_right = mini_pad_x
		e_style.content_margin_top = mini_pad_y
		e_style.content_margin_bottom = mini_pad_y
		(slot["vbox"] as VBoxContainer).add_theme_constant_override("separation", maxi(2, int(roundf(2.0 * bs))))
		(slot["name_lbl"] as Label).add_theme_font_size_override("font_size", full_name_sz)
		(slot["tag_lbl"] as Label).add_theme_font_size_override("font_size", full_pill_sz)
		(slot["energy_lbl"] as Label).add_theme_font_size_override("font_size", full_pill_sz)
		(slot["status_lbl"] as Label).add_theme_font_size_override("font_size", full_status_sz)
		(slot["bubble_lbl"] as Label).add_theme_font_size_override("font_size", full_pill_sz)
		(slot["popup_lbl"] as Label).add_theme_font_size_override("font_size", full_pill_sz)

	var compact_font_sz: int = int(roundf(10.0 * bs))
	var dot_sz: float = roundf(7.0 * bs)
	var pill_pad_x: float = roundf(7.0 * bs)
	var pill_pad_y: float = roundf(2.0 * bs)
	for p_slot: Dictionary in _compact_pills:
		var p_style: StyleBoxFlat = p_slot["pill_style"] as StyleBoxFlat
		p_style.content_margin_left = pill_pad_x
		p_style.content_margin_right = pill_pad_x
		p_style.content_margin_top = pill_pad_y
		p_style.content_margin_bottom = pill_pad_y
		(p_slot["dot"] as Panel).custom_minimum_size = Vector2(dot_sz, dot_sz)
		(p_slot["name_lbl"] as Label).add_theme_font_size_override("font_size", compact_font_sz)


func _make_label(text: String, font_size: int, color: Color, bold: bool) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	if bold and _bold_font != null:
		lbl.add_theme_font_override("font", _bold_font)
	return lbl


func _make_button(text: String, font_size: int, bold: bool) -> Button:
	var btn: Button = Button.new()
	btn.text = text
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", font_size)
	if bold and _bold_font != null:
		btn.add_theme_font_override("font", _bold_font)
	return btn


func _apply_white_pill_button(
	btn: Button,
	border_color: Color,
	text_color: Color,
	radius: int,
	pad_x: int,
	pad_y: int
) -> void:
	var normal_sb: StyleBoxFlat = _make_white_card_style(COLOR_WHITE_CARD, radius, border_color, 1, pad_x, pad_y, 8)
	var hover_sb: StyleBoxFlat = _make_white_card_style(COLOR_WHITE_HOVER, radius, border_color, 1, pad_x, pad_y, 9)
	var pressed_sb: StyleBoxFlat = _make_white_card_style(COLOR_WHITE_PRESSED, radius, border_color, 1, pad_x, pad_y, 4)
	var disabled_sb: StyleBoxFlat = _make_style(Color(0.95, 0.96, 0.98, 0.85), radius, COLOR_SUBTLE_DIVIDER, 1, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", pressed_sb)
	btn.add_theme_stylebox_override("disabled", disabled_sb)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	btn.add_theme_color_override("font_color", text_color)
	btn.add_theme_color_override("font_hover_color", text_color)
	btn.add_theme_color_override("font_pressed_color", text_color)
	btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.60, 0.68, 0.80))


func _apply_button_theme(
	btn: Button,
	normal_bg: Color,
	hover_bg: Color,
	pressed_bg: Color,
	text_color: Color,
	radius: int,
	pad_x: int,
	pad_y: int,
	border_color: Color = Color.TRANSPARENT,
	with_shadow: bool = false
) -> void:
	var border_w: int = 1 if border_color.a > 0.01 else 0
	var disabled_bg: Color = Color(0.76, 0.80, 0.86, 0.82)
	var disabled_text: Color = Color(0.42, 0.48, 0.56, 0.88)

	var normal_sb: StyleBoxFlat = _make_style(normal_bg, radius, border_color, border_w, pad_x, pad_y)
	var hover_sb: StyleBoxFlat = _make_style(hover_bg, radius, border_color, border_w, pad_x, pad_y)
	var pressed_sb: StyleBoxFlat = _make_style(pressed_bg, radius, border_color, border_w, pad_x, pad_y)
	var disabled_sb: StyleBoxFlat = _make_style(disabled_bg, radius, COLOR_SUBTLE_DIVIDER, 1, pad_x, pad_y)

	if with_shadow:
		normal_sb.shadow_color = COLOR_SHADOW_LIGHT
		normal_sb.shadow_size = 8
		normal_sb.shadow_offset = Vector2(0.0, 3.0)
		hover_sb.shadow_color = COLOR_SHADOW_LIGHT
		hover_sb.shadow_size = 10
		hover_sb.shadow_offset = Vector2(0.0, 4.0)
		pressed_sb.shadow_color = COLOR_SHADOW_LIGHT
		pressed_sb.shadow_size = 4
		pressed_sb.shadow_offset = Vector2(0.0, 1.0)

	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", pressed_sb)
	btn.add_theme_stylebox_override("disabled", disabled_sb)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	btn.add_theme_color_override("font_color", text_color)
	btn.add_theme_color_override("font_hover_color", text_color)
	btn.add_theme_color_override("font_pressed_color", text_color)
	btn.add_theme_color_override("font_disabled_color", disabled_text)


func _make_style(
	bg_color: Color,
	radius: int,
	border_color: Color,
	border_width: int,
	pad_x: int,
	pad_y: int
) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.border_color = border_color
	sb.border_width_left = border_width
	sb.border_width_right = border_width
	sb.border_width_top = border_width
	sb.border_width_bottom = border_width
	sb.content_margin_left = float(pad_x)
	sb.content_margin_right = float(pad_x)
	sb.content_margin_top = float(pad_y)
	sb.content_margin_bottom = float(pad_y)
	sb.anti_aliasing = true
	return sb


func _make_white_card_style(
	bg_color: Color,
	radius: int,
	border_color: Color,
	border_width: int,
	pad_x: int,
	pad_y: int,
	shadow_px: int
) -> StyleBoxFlat:
	var sb: StyleBoxFlat = _make_style(bg_color, radius, border_color, border_width, pad_x, pad_y)
	sb.shadow_color = COLOR_SHADOW_LIGHT
	sb.shadow_size = shadow_px
	sb.shadow_offset = Vector2(0.0, float(maxi(2, shadow_px / 3)))
	return sb
