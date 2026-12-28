class_name HudUI
extends CanvasLayer

signal sync_requested()
signal connect_openbot_requested()
signal demo_mode_toggled(enabled: bool)
signal command_submitted(agent_id: String, command_text: String)
signal agent_selected_from_ui(agent_id: String)
signal focus_agent_requested(agent_id: String)
signal close_selection_pressed()
signal zoom_in_pressed()
signal zoom_out_pressed()
signal reset_camera_pressed()

const FULL_CARD_POOL_SIZE: int = 10
const COMPACT_PILL_POOL_SIZE: int = 16
const TOAST_DURATION_SEC: float = 3.6

# Operational AI-Native Control Center palette
const COLOR_CHARCOAL_BAR: Color = Color(0.118, 0.141, 0.180, 0.95)
const COLOR_CHARCOAL_BORDER: Color = Color(0.220, 0.263, 0.329, 0.92)
const COLOR_CHARCOAL_BTN: Color = Color(0.184, 0.220, 0.278, 0.96)
const COLOR_CHARCOAL_BTN_HOVER: Color = Color(0.247, 0.294, 0.369, 0.98)
const COLOR_CHARCOAL_BTN_PRESSED: Color = Color(0.145, 0.173, 0.220, 0.98)

const COLOR_WHITE_CARD: Color = Color(1.0, 1.0, 1.0, 0.96)
const COLOR_WHITE_INSPECTOR: Color = Color(1.0, 1.0, 1.0, 0.97)
const COLOR_WHITE_HOVER: Color = Color("#f3f6fb")
const COLOR_WHITE_PRESSED: Color = Color("#e6edf6")
const COLOR_CARD_BORDER: Color = Color("#d5dde8")
const COLOR_SUBTLE_DIVIDER: Color = Color("#e5ebf3")
const COLOR_SOFT_GRAY: Color = Color("#f2f5fa")

const COLOR_TEXT_DARK: Color = Color("#1b2230")
const COLOR_TEXT_MUTED: Color = Color("#5b687c")
const COLOR_TEXT_LIGHT: Color = Color("#f4f7fb")
const COLOR_TEXT_LIGHT_MUTED: Color = Color("#b9c4d4")

const COLOR_EMERALD: Color = Color("#24b473")
const COLOR_EMERALD_HOVER: Color = Color("#2ec982")
const COLOR_EMERALD_PRESSED: Color = Color("#1c955e")
const COLOR_BLUE: Color = Color("#2a93f0")
const COLOR_BLUE_HOVER: Color = Color("#45a4f7")
const COLOR_BLUE_PRESSED: Color = Color("#1c79cc")
const COLOR_AMBER: Color = Color("#e59d24")
const COLOR_ERROR: Color = Color("#e04f5f")
const COLOR_STATUS_IDLE: Color = Color("#6c85a3")
const COLOR_STATUS_OFFLINE: Color = Color("#485261")

const COLOR_SHADOW_LIGHT: Color = Color(0.07, 0.11, 0.18, 0.15)
const COLOR_SHADOW_DARK: Color = Color(0.03, 0.05, 0.09, 0.30)

var _root: Control
var _badges_layer: Control
var _bold_font: FontVariation
var _center_glyph: String = "○"

# Section 1: Top Control Center Bar
var _top_bar_margin: MarginContainer
var _top_bar_panel: PanelContainer
var _top_bar_style: StyleBoxFlat
var _top_content_box: BoxContainer
var _top_left_row: HBoxContainer
var _top_right_row: HBoxContainer
var _top_divider: Panel
var _brand_dot: Panel
var _brand_title_label: Label
var _conn_pill: PanelContainer
var _conn_pill_style: StyleBoxFlat
var _conn_dot: Panel
var _conn_dot_style: StyleBoxFlat
var _conn_label: Label
var _active_count_label: Label
var _clock_label: Label
var _connect_btn: Button
var _sync_btn: Button
var _demo_btn: Button

# Section 2: Left Collapsible Roster Panel
var _roster_margin: MarginContainer
var _roster_panel: PanelContainer
var _roster_style: StyleBoxFlat
var _roster_header_label: Label
var _roster_toggle_btn: Button
var _roster_scroll: ScrollContainer
var _roster_list_vbox: VBoxContainer
var _roster_collapsed: bool = false
var _last_roster_sig: String = ""

# Section 3: Empty State Banner (non-blocking)
var _empty_margin: MarginContainer
var _empty_card: PanelContainer
var _empty_title_label: Label
var _empty_desc_label: Label
var _empty_path_label: Label
var _empty_connect_btn: Button
var _empty_demo_btn: Button

# Section 4: Selected Agent Inspector Card (bottom-right above camera dock)
var _inspector_margin: MarginContainer
var _inspector_card: PanelContainer
var _inspector_style: StyleBoxFlat
var _inspector_tag_pill: PanelContainer
var _inspector_tag_style: StyleBoxFlat
var _inspector_tag_label: Label
var _inspector_name_label: Label
var _inspector_role_label: Label
var _inspector_close_btn: Button
var _inspector_status_pill: PanelContainer
var _inspector_status_pill_style: StyleBoxFlat
var _inspector_status_dot: Panel
var _inspector_status_dot_style: StyleBoxFlat
var _inspector_status_label: Label
var _inspector_meta_label: Label
var _inspector_task_label: Label
var _inspector_logs_vbox: VBoxContainer
var _inspector_cmd_input: LineEdit
var _inspector_send_btn: Button
var _inspector_focus_btn: Button

# Section 5: Bottom-Right Camera Controls
var _cam_dock_margin: MarginContainer
var _cam_dock_row: HBoxContainer
var _cam_zoom_out_btn: Button
var _cam_zoom_in_btn: Button
var _cam_reset_btn: Button

# Section 6: Floating Toast Notification
var _toast_margin: MarginContainer
var _toast_panel: PanelContainer
var _toast_style: StyleBoxFlat
var _toast_label: Label
var _toast_timer: float = 0.0

# Pooled floating 3D agent badges & compact pills
var _full_cards: Array[Dictionary] = []
var _full_card_ids: Array[String] = []
var _compact_pills: Array[Dictionary] = []
var _compact_pill_ids: Array[String] = []

# UI State
var _demo_enabled: bool = false
var _selected_agent_id: String = ""
var _ui_boost: float = 1.0
var _badge_scale: float = 1.0


func _ready() -> void:
	layer = 10
	if ThemeDB.fallback_font != null:
		_bold_font = FontVariation.new()
		_bold_font.base_font = ThemeDB.fallback_font
		_bold_font.variation_embolden = 0.42
		if ThemeDB.fallback_font.has_char(0x25CE):
			_center_glyph = "◎"

	_root = Control.new()
	_root.name = "HudRoot"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_badges_layer = Control.new()
	_badges_layer.name = "FloatingAgentBadges"
	_badges_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_badges_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_badges_layer)

	_build_badge_pools()
	_build_control_bar()
	_build_roster_panel()
	_build_empty_state_banner()
	_build_inspector_card()
	_build_camera_dock()
	_build_toast()

	get_viewport().size_changed.connect(_on_viewport_resized)
	_apply_responsive_layout()


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_timer = 0.0
			_toast_margin.visible = false


# ==============================================================================
# PUBLIC API CONTRACT
# ==============================================================================
func update_control_bar(
	connection: Dictionary,
	active_count: int,
	total_count: int,
	clock_str: String,
	demo_enabled: bool
) -> void:
	_demo_enabled = demo_enabled

	var connected: bool = bool(connection.get("connected", false))
	var provider_label: String = str(connection.get("label", connection.get("provider", connection.get("source", "")))).strip_edges()
	if provider_label.is_empty():
		if demo_enabled:
			provider_label = "Modo Exemplo"
		elif connected:
			provider_label = "OpenBot Local"
		else:
			provider_label = "Desconectado"

	var dot_color: Color = COLOR_ERROR
	if demo_enabled:
		dot_color = COLOR_BLUE
	elif connected:
		dot_color = COLOR_EMERALD

	_conn_label.text = provider_label
	_conn_dot_style.bg_color = dot_color
	_conn_pill_style.bg_color = Color(dot_color.r, dot_color.g, dot_color.b, 0.16)
	_conn_pill_style.border_color = Color(dot_color.r, dot_color.g, dot_color.b, 0.44)
	_conn_label.add_theme_color_override("font_color", dot_color.lightened(0.28))

	_active_count_label.text = "Ativos: %d/%d" % [maxi(0, active_count), maxi(0, total_count)]
	_clock_label.text = clock_str if not clock_str.strip_edges().is_empty() else "--:--"

	_refresh_demo_button_style()


func update_roster(agents: Array[Dictionary], selected_id: String) -> void:
	_roster_header_label.text = "Agentes (%d)" % agents.size()

	var sig_parts: PackedStringArray = PackedStringArray()
	sig_parts.append(selected_id)
	for a: Dictionary in agents:
		sig_parts.append("%s|%s|%s|%s" % [
			str(a.get("id", "")),
			str(a.get("name", "")),
			str(a.get("status", "idle")),
			str(a.get("tag", a.get("sector_name", ""))),
		])
	var next_sig: String = ";".join(sig_parts)
	if next_sig == _last_roster_sig:
		return
	_last_roster_sig = next_sig

	for child: Node in _roster_list_vbox.get_children():
		child.queue_free()

	if agents.is_empty():
		var empty_lbl: Label = _make_label("Nenhum agente conectado", 11, COLOR_TEXT_MUTED, false)
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_roster_list_vbox.add_child(empty_lbl)
		return

	for a: Dictionary in agents:
		var aid: String = str(a.get("id", ""))
		var aname: String = str(a.get("name", "Agente"))
		var status: String = str(a.get("status", "idle")).strip_edges().to_lower()
		var sector_tag: String = str(a.get("tag", "")).strip_edges().to_upper()
		if sector_tag.is_empty():
			var sname: String = str(a.get("sector_name", "")).strip_edges()
			sector_tag = sname.left(4).to_upper() if not sname.is_empty() else ""

		var is_sel: bool = (aid != "" and aid == selected_id)
		var row_btn: Button = _make_button("", 12, false)
		row_btn.custom_minimum_size = Vector2(0.0, roundf(34.0 * _ui_boost))
		row_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		var bg_norm: Color = Color(COLOR_BLUE.r, COLOR_BLUE.g, COLOR_BLUE.b, 0.14) if is_sel else COLOR_SOFT_GRAY
		var bg_hov: Color = Color(COLOR_BLUE.r, COLOR_BLUE.g, COLOR_BLUE.b, 0.22) if is_sel else COLOR_WHITE_HOVER
		var bg_pre: Color = Color(COLOR_BLUE.r, COLOR_BLUE.g, COLOR_BLUE.b, 0.28) if is_sel else COLOR_WHITE_PRESSED
		var border_col: Color = COLOR_BLUE if is_sel else COLOR_SUBTLE_DIVIDER
		_apply_button_theme(row_btn, bg_norm, bg_hov, bg_pre, COLOR_TEXT_DARK, 8, 8, 5, border_col, false)
		row_btn.pressed.connect(func() -> void:
			if aid != "":
				agent_selected_from_ui.emit(aid)
		)

		var row_hbox: HBoxContainer = HBoxContainer.new()
		row_hbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row_hbox.offset_left = 8.0
		row_hbox.offset_right = -8.0
		row_hbox.alignment = BoxContainer.ALIGNMENT_BEGIN
		row_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_hbox.add_theme_constant_override("separation", 7)
		row_btn.add_child(row_hbox)

		var dot_wrap: CenterContainer = CenterContainer.new()
		dot_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_hbox.add_child(dot_wrap)

		var dot: Panel = Panel.new()
		var dot_sz: float = roundf(8.0 * _ui_boost)
		dot.custom_minimum_size = Vector2(dot_sz, dot_sz)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.add_theme_stylebox_override("panel", _make_style(_status_color(status), 999, Color.TRANSPARENT, 0, 0, 0))
		dot_wrap.add_child(dot)

		var name_lbl: Label = _make_label(aname, int(roundf(12.0 * _ui_boost)), COLOR_TEXT_DARK, is_sel)
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.clip_text = true
		name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row_hbox.add_child(name_lbl)

		if not sector_tag.is_empty():
			var tag_lbl: Label = _make_label(sector_tag, int(roundf(9.0 * _ui_boost)), COLOR_TEXT_MUTED, true)
			row_hbox.add_child(tag_lbl)

		_roster_list_vbox.add_child(row_btn)


func update_selected_agent(info: Dictionary) -> void:
	if info.is_empty():
		_selected_agent_id = ""
		_inspector_margin.visible = false
		return

	var next_id: String = str(info.get("id", ""))
	var switched_agent: bool = (next_id != _selected_agent_id)
	_selected_agent_id = next_id
	if switched_agent and _inspector_cmd_input != null:
		_inspector_cmd_input.text = ""

	var agent_name: String = str(info.get("name", "Agente"))
	var role: String = str(info.get("role", ""))
	var sector_name: String = str(info.get("sector_name", ""))
	var sector_tag: String = str(info.get("tag", "")).strip_edges().to_upper()
	if sector_tag.is_empty():
		sector_tag = sector_name.left(3).to_upper() if not sector_name.is_empty() else "SET"
	var provider: String = str(info.get("provider", "")).strip_edges()
	var status: String = str(info.get("status", "idle")).strip_edges().to_lower()
	var current_task: String = str(info.get("current_task", "")).strip_edges()
	var last_update: String = str(info.get("last_update", "")).strip_edges()
	var accent_val: Variant = info.get("accent", COLOR_BLUE)
	var accent: Color = accent_val as Color if accent_val is Color else COLOR_BLUE

	var st_color: Color = _status_color(status)
	var st_label: String = _status_label(status)

	_inspector_tag_style.bg_color = accent
	_inspector_tag_label.text = sector_tag
	_inspector_style.border_color = accent

	_inspector_name_label.text = agent_name
	_inspector_role_label.text = role if not role.is_empty() else sector_name

	_inspector_status_dot_style.bg_color = st_color
	_inspector_status_pill_style.bg_color = Color(st_color.r, st_color.g, st_color.b, 0.14)
	_inspector_status_pill_style.border_color = Color(st_color.r, st_color.g, st_color.b, 0.42)
	_inspector_status_label.text = st_label
	_inspector_status_label.add_theme_color_override("font_color", st_color.darkened(0.10))

	var meta_parts: PackedStringArray = PackedStringArray()
	if not sector_name.is_empty():
		meta_parts.append(sector_name)
	if not provider.is_empty():
		meta_parts.append(provider)
	if not last_update.is_empty():
		meta_parts.append("Atualizado %s" % last_update)
	_inspector_meta_label.text = " · ".join(meta_parts)

	_inspector_task_label.text = current_task if not current_task.is_empty() else "Sem tarefa ativa no momento"

	for child: Node in _inspector_logs_vbox.get_children():
		child.queue_free()

	var logs_val: Variant = info.get("recent_logs", [])
	var logs_arr: Array = logs_val as Array if logs_val is Array else []
	if logs_arr.is_empty():
		var no_log: Label = _make_label("Sem registros recentes.", int(roundf(11.0 * _ui_boost)), COLOR_TEXT_MUTED, false)
		_inspector_logs_vbox.add_child(no_log)
	else:
		var max_logs: int = mini(logs_arr.size(), 5)
		var start_idx: int = maxi(0, logs_arr.size() - max_logs)
		for i: int in range(start_idx, logs_arr.size()):
			var entry: Variant = logs_arr[i]
			var line_text: String = ""
			if entry is Dictionary:
				var d: Dictionary = entry as Dictionary
				var ts: String = str(d.get("time", d.get("timestamp", ""))).strip_edges()
				var msg: String = str(d.get("text", d.get("message", d.get("command", "")))).strip_edges()
				line_text = ("[%s] %s" % [ts, msg]) if not ts.is_empty() else msg
			else:
				line_text = str(entry).strip_edges()
			if line_text.is_empty():
				continue
			var log_lbl: Label = _make_label("• %s" % line_text, int(roundf(11.0 * _ui_boost)), COLOR_TEXT_DARK, false)
			log_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_inspector_logs_vbox.add_child(log_lbl)

	_inspector_margin.visible = true


func update_agent_badges(badges: Array[Dictionary]) -> void:
	if not _badges_layer.visible:
		_hide_all_badges()
		return

	if badges.is_empty():
		_hide_all_badges()
		return

	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		vp_size = Vector2(1280.0, 720.0)

	var occupied: Array[Rect2] = _collect_hud_exclusion_rects()
	var safe_bounds: Rect2 = Rect2(Vector2(6.0, 6.0), vp_size - Vector2(12.0, 12.0))

	var sorted: Array[Dictionary] = badges.duplicate()
	sorted.sort_custom(_compare_badges)

	var full_w: float = roundf(132.0 * _badge_scale)
	var full_h: float = roundf(42.0 * _badge_scale)
	var bubble_reserve_h: float = roundf(22.0 * _badge_scale)
	var head_gap_full: float = roundf(10.0 * _badge_scale)
	var head_gap_pill: float = roundf(6.0 * _badge_scale)
	var lift_step: float = roundf(18.0 * _badge_scale)

	var full_idx: int = 0
	var pill_idx: int = 0
	var deferred: Array[Dictionary] = []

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

	for badge: Dictionary in deferred:
		if pill_idx >= COMPACT_PILL_POOL_SIZE:
			break
		var screen_pos: Vector2 = badge.get("screen_pos", Vector2(-9999.0, -9999.0)) as Vector2
		var agent_name: String = str(badge.get("name", "Agente"))
		var pill_h: float = roundf(22.0 * _badge_scale)
		var est_w: float = clampf(
			roundf((28.0 + float(agent_name.length()) * 6.4) * _badge_scale),
			roundf(64.0 * _badge_scale),
			roundf(124.0 * _badge_scale)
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

	for i: int in range(full_idx, FULL_CARD_POOL_SIZE):
		var slot_root: Control = _full_cards[i]["root"] as Control
		slot_root.visible = false
		_full_card_ids[i] = ""

	for j: int in range(pill_idx, COMPACT_PILL_POOL_SIZE):
		var pill_panel: PanelContainer = _compact_pills[j]["panel"] as PanelContainer
		pill_panel.visible = false
		_compact_pill_ids[j] = ""


func show_toast(message: String, is_error: bool = false) -> void:
	if message.strip_edges().is_empty():
		return
	_toast_label.text = message
	if is_error:
		_toast_style.bg_color = Color(0.28, 0.10, 0.13, 0.96)
		_toast_style.border_color = COLOR_ERROR
		_toast_label.add_theme_color_override("font_color", Color("#ffd8dc"))
	else:
		_toast_style.bg_color = COLOR_CHARCOAL_BAR
		_toast_style.border_color = COLOR_EMERALD
		_toast_label.add_theme_color_override("font_color", COLOR_TEXT_LIGHT)
	_toast_margin.visible = true
	_toast_timer = TOAST_DURATION_SEC


func set_empty_state_visible(visible: bool, connection: Dictionary) -> void:
	_empty_margin.visible = visible
	if not visible:
		return

	var configured_path: String = str(connection.get("path", "")).strip_edges()
	var err_msg: String = str(connection.get("error", connection.get("hint", ""))).strip_edges()

	_empty_title_label.text = "Nenhum agente conectado ao Escritório AI Native"
	if not err_msg.is_empty():
		_empty_desc_label.text = err_msg
	else:
		_empty_desc_label.text = "Conecte seus agentes do OpenBot exportando o arquivo JSON de estado ou ative o Modo Exemplo para explorar o painel agora."

	if not configured_path.is_empty():
		_empty_path_label.text = "Caminho configurado: %s\nOu defina a variável de ambiente OPENBOT_AGENTS_PATH." % configured_path
	else:
		_empty_path_label.text = "Padrão: ~/OpenBot/Shared/office-agents.json\nVariável opcional: OPENBOT_AGENTS_PATH"


# ==============================================================================
# FLOATING BADGE HELPERS
# ==============================================================================
func _compare_badges(a: Dictionary, b: Dictionary) -> bool:
	var a_sel: bool = bool(a.get("is_selected", false))
	var b_sel: bool = bool(b.get("is_selected", false))
	if a_sel != b_sel:
		return a_sel
	var a_hov: bool = bool(a.get("is_hovered", false))
	var b_hov: bool = bool(b.get("is_hovered", false))
	if a_hov != b_hov:
		return a_hov
	var a_pri: float = float(a.get("priority", 0.0))
	var b_pri: float = float(b.get("priority", 0.0))
	if not is_equal_approx(a_pri, b_pri):
		return a_pri > b_pri
	return str(a.get("id", "")) < str(b.get("id", ""))


func _collect_hud_exclusion_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	if _top_bar_panel != null and _top_bar_panel.visible:
		rects.append(_top_bar_panel.get_global_rect().grow(6.0))
	if _roster_panel != null and _roster_margin.visible:
		rects.append(_roster_panel.get_global_rect().grow(6.0))
	if _empty_card != null and _empty_margin.visible:
		rects.append(_empty_card.get_global_rect().grow(6.0))
	if _inspector_card != null and _inspector_margin.visible:
		rects.append(_inspector_card.get_global_rect().grow(6.0))
	if _cam_dock_row != null and _cam_dock_margin.visible:
		rects.append(_cam_dock_row.get_global_rect().grow(6.0))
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
	var card: PanelContainer = slot["card"] as PanelContainer
	var card_style: StyleBoxFlat = slot["card_style"] as StyleBoxFlat
	var dot_style: StyleBoxFlat = slot["dot_style"] as StyleBoxFlat
	var name_lbl: Label = slot["name_lbl"] as Label
	var tag_style: StyleBoxFlat = slot["tag_style"] as StyleBoxFlat
	var tag_lbl: Label = slot["tag_lbl"] as Label
	var status_lbl: Label = slot["status_lbl"] as Label
	var bubble_panel: PanelContainer = slot["bubble_panel"] as PanelContainer
	var bubble_style: StyleBoxFlat = slot["bubble_style"] as StyleBoxFlat
	var bubble_lbl: Label = slot["bubble_lbl"] as Label

	var aid: String = str(badge.get("id", ""))
	var agent_name: String = str(badge.get("name", "Agente"))
	var tag: String = str(badge.get("tag", "SET")).strip_edges().to_upper()
	var accent_val: Variant = badge.get("accent", COLOR_BLUE)
	var accent: Color = accent_val as Color if accent_val is Color else COLOR_BLUE
	var status: String = str(badge.get("status", "idle")).strip_edges().to_lower()
	var status_text: String = str(badge.get("status_text", "")).strip_edges()
	if status_text.is_empty():
		status_text = _status_label(status)
	var is_selected: bool = bool(badge.get("is_selected", false))
	var is_hovered: bool = bool(badge.get("is_hovered", false))
	var bubble_text: String = str(badge.get("bubble_text", "")).strip_edges()
	var bubble_warn: bool = bool(badge.get("bubble_warn", false))

	var st_col: Color = _status_color(status)
	_full_card_ids[idx] = aid

	dot_style.bg_color = st_col
	name_lbl.text = agent_name
	tag_lbl.text = tag
	tag_style.bg_color = accent
	status_lbl.text = status_text

	if is_selected:
		card_style.border_color = accent
		card_style.border_width_left = 2
		card_style.border_width_right = 2
		card_style.border_width_top = 2
		card_style.border_width_bottom = 2
	elif is_hovered:
		card_style.border_color = COLOR_BLUE
		card_style.border_width_left = 2
		card_style.border_width_right = 2
		card_style.border_width_top = 2
		card_style.border_width_bottom = 2
	elif status == "error":
		card_style.border_color = COLOR_ERROR
		card_style.border_width_left = 1
		card_style.border_width_right = 1
		card_style.border_width_top = 1
		card_style.border_width_bottom = 1
	else:
		card_style.border_color = COLOR_CARD_BORDER
		card_style.border_width_left = 1
		card_style.border_width_right = 1
		card_style.border_width_top = 1
		card_style.border_width_bottom = 1

	card.custom_minimum_size = Vector2(full_w, 0.0)
	card.size = Vector2(full_w, full_h)
	card.position = Vector2.ZERO

	if not bubble_text.is_empty():
		bubble_lbl.text = bubble_text
		if bubble_warn or status == "error":
			bubble_style.bg_color = Color(1.0, 0.94, 0.94, 0.98)
			bubble_style.border_color = COLOR_ERROR
			bubble_lbl.add_theme_color_override("font_color", Color("#9a2433"))
		elif status == "waiting":
			bubble_style.bg_color = Color(1.0, 0.97, 0.90, 0.98)
			bubble_style.border_color = COLOR_AMBER
			bubble_lbl.add_theme_color_override("font_color", Color("#8a5708"))
		else:
			bubble_style.bg_color = Color(1.0, 1.0, 1.0, 0.97)
			bubble_style.border_color = Color(accent.r, accent.g, accent.b, 0.55)
			bubble_lbl.add_theme_color_override("font_color", COLOR_TEXT_DARK)
		bubble_panel.visible = true
		var b_size: Vector2 = bubble_panel.get_combined_minimum_size()
		bubble_panel.size = b_size
		bubble_panel.position = Vector2((full_w - b_size.x) * 0.5, -b_size.y - roundf(4.0 * _badge_scale))
	else:
		bubble_panel.visible = false

	slot_root.position = pos
	slot_root.visible = true
	return maxf(full_h, card.get_combined_minimum_size().y)


func _apply_compact_pill(idx: int, badge: Dictionary, pos: Vector2, pill_w: float, pill_h: float) -> void:
	var slot: Dictionary = _compact_pills[idx]
	var panel: PanelContainer = slot["panel"] as PanelContainer
	var dot_style: StyleBoxFlat = slot["dot_style"] as StyleBoxFlat
	var name_lbl: Label = slot["name_lbl"] as Label

	var aid: String = str(badge.get("id", ""))
	var agent_name: String = str(badge.get("name", "Agente"))
	var status: String = str(badge.get("status", "idle")).strip_edges().to_lower()

	_compact_pill_ids[idx] = aid
	dot_style.bg_color = _status_color(status)
	name_lbl.text = agent_name
	panel.custom_minimum_size = Vector2(pill_w, pill_h)
	panel.size = Vector2(pill_w, pill_h)
	panel.position = pos
	panel.visible = true


func _build_badge_pools() -> void:
	_full_cards.clear()
	_full_card_ids.clear()
	for i: int in range(FULL_CARD_POOL_SIZE):
		var slot_root: Control = Control.new()
		slot_root.name = "AgentBadge_%d" % i
		slot_root.visible = false
		slot_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_badges_layer.add_child(slot_root)

		var card: PanelContainer = PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var card_style: StyleBoxFlat = _make_white_card_style(COLOR_WHITE_CARD, 9, COLOR_CARD_BORDER, 1, 7, 5, 8)
		card.add_theme_stylebox_override("panel", card_style)
		card.gui_input.connect(_on_full_card_gui_input.bind(i))
		slot_root.add_child(card)

		var vbox: VBoxContainer = VBoxContainer.new()
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_theme_constant_override("separation", 2)
		card.add_child(vbox)

		var top_row: HBoxContainer = HBoxContainer.new()
		top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_row.add_theme_constant_override("separation", 5)
		vbox.add_child(top_row)

		var dot_wrap: CenterContainer = CenterContainer.new()
		dot_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_row.add_child(dot_wrap)

		var dot: Panel = Panel.new()
		dot.custom_minimum_size = Vector2(7.0, 7.0)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var dot_style: StyleBoxFlat = _make_style(COLOR_EMERALD, 999, Color.TRANSPARENT, 0, 0, 0)
		dot.add_theme_stylebox_override("panel", dot_style)
		dot_wrap.add_child(dot)

		var name_lbl: Label = _make_label("Agente", 10, COLOR_TEXT_DARK, true)
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.clip_text = true
		name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		top_row.add_child(name_lbl)

		var tag_pill: PanelContainer = PanelContainer.new()
		tag_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tag_style: StyleBoxFlat = _make_style(COLOR_BLUE, 4, Color.TRANSPARENT, 0, 4, 1)
		tag_pill.add_theme_stylebox_override("panel", tag_style)
		top_row.add_child(tag_pill)

		var tag_lbl: Label = _make_label("SET", 8, Color.WHITE, true)
		tag_pill.add_child(tag_lbl)

		var status_lbl: Label = _make_label("Ocioso", 9, COLOR_TEXT_MUTED, false)
		status_lbl.clip_text = true
		status_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		vbox.add_child(status_lbl)

		var bubble_panel: PanelContainer = PanelContainer.new()
		bubble_panel.visible = false
		bubble_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bubble_style: StyleBoxFlat = _make_white_card_style(Color(1.0, 1.0, 1.0, 0.97), 8, COLOR_CARD_BORDER, 1, 7, 3, 6)
		bubble_panel.add_theme_stylebox_override("panel", bubble_style)
		slot_root.add_child(bubble_panel)

		var bubble_lbl: Label = _make_label("", 9, COLOR_TEXT_DARK, true)
		bubble_panel.add_child(bubble_lbl)

		_full_cards.append({
			"root": slot_root,
			"card": card,
			"card_style": card_style,
			"dot": dot,
			"dot_style": dot_style,
			"name_lbl": name_lbl,
			"tag_style": tag_style,
			"tag_lbl": tag_lbl,
			"status_lbl": status_lbl,
			"bubble_panel": bubble_panel,
			"bubble_style": bubble_style,
			"bubble_lbl": bubble_lbl,
		})
		_full_card_ids.append("")

	_compact_pills.clear()
	_compact_pill_ids.clear()
	for j: int in range(COMPACT_PILL_POOL_SIZE):
		var pill: PanelContainer = PanelContainer.new()
		pill.name = "AgentCompactPill_%d" % j
		pill.visible = false
		pill.mouse_filter = Control.MOUSE_FILTER_STOP
		pill.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var p_style: StyleBoxFlat = _make_white_card_style(COLOR_WHITE_CARD, 999, COLOR_CARD_BORDER, 1, 7, 3, 6)
		pill.add_theme_stylebox_override("panel", p_style)
		pill.gui_input.connect(_on_compact_pill_gui_input.bind(j))
		_badges_layer.add_child(pill)

		var hbox: HBoxContainer = HBoxContainer.new()
		hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.alignment = BoxContainer.ALIGNMENT_CENTER
		hbox.add_theme_constant_override("separation", 5)
		pill.add_child(hbox)

		var dot_wrap: CenterContainer = CenterContainer.new()
		dot_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_child(dot_wrap)

		var dot: Panel = Panel.new()
		dot.custom_minimum_size = Vector2(7.0, 7.0)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var dot_style: StyleBoxFlat = _make_style(COLOR_STATUS_IDLE, 999, Color.TRANSPARENT, 0, 0, 0)
		dot.add_theme_stylebox_override("panel", dot_style)
		dot_wrap.add_child(dot)

		var name_lbl: Label = _make_label("Agente", 10, COLOR_TEXT_DARK, true)
		name_lbl.clip_text = true
		name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		hbox.add_child(name_lbl)

		_compact_pills.append({
			"panel": pill,
			"style": p_style,
			"dot": dot,
			"dot_style": dot_style,
			"name_lbl": name_lbl,
		})
		_compact_pill_ids.append("")


func _on_full_card_gui_input(event: InputEvent, idx: int) -> void:
	if _is_primary_press(event):
		var aid: String = _full_card_ids[idx]
		if not aid.is_empty():
			agent_selected_from_ui.emit(aid)
			get_viewport().set_input_as_handled()


func _on_compact_pill_gui_input(event: InputEvent, idx: int) -> void:
	if _is_primary_press(event):
		var aid: String = _compact_pill_ids[idx]
		if not aid.is_empty():
			agent_selected_from_ui.emit(aid)
			get_viewport().set_input_as_handled()


func _is_primary_press(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		return mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		return touch.pressed
	return false


# ==============================================================================
# SECTION 1: TOP CONTROL CENTER BAR
# ==============================================================================
func _build_control_bar() -> void:
	_top_bar_margin = MarginContainer.new()
	_top_bar_margin.name = "ControlBarMargin"
	_top_bar_margin.anchor_left = 0.0
	_top_bar_margin.anchor_top = 0.0
	_top_bar_margin.anchor_right = 1.0
	_top_bar_margin.anchor_bottom = 0.0
	_top_bar_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar_margin.add_theme_constant_override("margin_left", 12)
	_top_bar_margin.add_theme_constant_override("margin_right", 12)
	_top_bar_margin.add_theme_constant_override("margin_top", 0)
	_root.add_child(_top_bar_margin)

	var center: CenterContainer = CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar_margin.add_child(center)

	_top_bar_style = _make_style(COLOR_CHARCOAL_BAR, 0, COLOR_CHARCOAL_BORDER, 1, 16, 8)
	_top_bar_style.corner_radius_bottom_left = 14
	_top_bar_style.corner_radius_bottom_right = 14
	_top_bar_style.border_width_top = 0
	_top_bar_style.shadow_color = COLOR_SHADOW_DARK
	_top_bar_style.shadow_size = 12
	_top_bar_style.shadow_offset = Vector2(0.0, 4.0)

	_top_bar_panel = PanelContainer.new()
	_top_bar_panel.name = "ControlCenterBar"
	_top_bar_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_top_bar_panel.add_theme_stylebox_override("panel", _top_bar_style)
	center.add_child(_top_bar_panel)

	_top_content_box = BoxContainer.new()
	_top_content_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_top_content_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_content_box.add_theme_constant_override("separation", 12)
	_top_bar_panel.add_child(_top_content_box)

	# Left group: Brand + Connection Badge + Active Counter
	_top_left_row = HBoxContainer.new()
	_top_left_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_top_left_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_left_row.add_theme_constant_override("separation", 10)
	_top_content_box.add_child(_top_left_row)

	var brand_box: HBoxContainer = HBoxContainer.new()
	brand_box.alignment = BoxContainer.ALIGNMENT_CENTER
	brand_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand_box.add_theme_constant_override("separation", 7)
	_top_left_row.add_child(brand_box)

	var bdot_wrap: CenterContainer = CenterContainer.new()
	bdot_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand_box.add_child(bdot_wrap)

	_brand_dot = Panel.new()
	_brand_dot.custom_minimum_size = Vector2(9.0, 9.0)
	_brand_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_brand_dot.add_theme_stylebox_override("panel", _make_style(COLOR_EMERALD, 999, Color.TRANSPARENT, 0, 0, 0))
	bdot_wrap.add_child(_brand_dot)

	_brand_title_label = _make_label("Escritório AI Native", 14, COLOR_TEXT_LIGHT, true)
	brand_box.add_child(_brand_title_label)

	_conn_pill = PanelContainer.new()
	_conn_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_conn_pill_style = _make_style(Color(COLOR_ERROR.r, COLOR_ERROR.g, COLOR_ERROR.b, 0.16), 999, Color(COLOR_ERROR.r, COLOR_ERROR.g, COLOR_ERROR.b, 0.44), 1, 10, 4)
	_conn_pill.add_theme_stylebox_override("panel", _conn_pill_style)
	_top_left_row.add_child(_conn_pill)

	var conn_hbox: HBoxContainer = HBoxContainer.new()
	conn_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	conn_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	conn_hbox.add_theme_constant_override("separation", 6)
	_conn_pill.add_child(conn_hbox)

	var cdot_wrap: CenterContainer = CenterContainer.new()
	cdot_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	conn_hbox.add_child(cdot_wrap)

	_conn_dot = Panel.new()
	_conn_dot.custom_minimum_size = Vector2(8.0, 8.0)
	_conn_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_conn_dot_style = _make_style(COLOR_ERROR, 999, Color.TRANSPARENT, 0, 0, 0)
	_conn_dot.add_theme_stylebox_override("panel", _conn_dot_style)
	cdot_wrap.add_child(_conn_dot)

	_conn_label = _make_label("Desconectado", 12, COLOR_TEXT_LIGHT, true)
	conn_hbox.add_child(_conn_label)

	var active_pill: PanelContainer = PanelContainer.new()
	active_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	active_pill.add_theme_stylebox_override("panel", _make_style(COLOR_CHARCOAL_BTN, 999, COLOR_CHARCOAL_BORDER, 1, 10, 4))
	_top_left_row.add_child(active_pill)

	_active_count_label = _make_label("Ativos: 0/0", 12, COLOR_TEXT_LIGHT, true)
	active_pill.add_child(_active_count_label)

	_top_divider = Panel.new()
	_top_divider.custom_minimum_size = Vector2(1.0, 22.0)
	_top_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_divider.add_theme_stylebox_override("panel", _make_style(COLOR_CHARCOAL_BORDER, 0, Color.TRANSPARENT, 0, 0, 0))
	_top_content_box.add_child(_top_divider)

	# Right group: Real Clock + Sync + Demo Toggle
	_top_right_row = HBoxContainer.new()
	_top_right_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_top_right_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_right_row.add_theme_constant_override("separation", 8)
	_top_content_box.add_child(_top_right_row)

	_clock_label = _make_label("--:--", 13, COLOR_TEXT_LIGHT_MUTED, true)
	_top_right_row.add_child(_clock_label)

	_connect_btn = _make_button("Conectar OpenBot", 12, true)
	_apply_button_theme(_connect_btn, COLOR_EMERALD, COLOR_EMERALD_HOVER, COLOR_EMERALD_PRESSED, Color.WHITE, 8, 12, 5, COLOR_EMERALD_HOVER, false)
	_connect_btn.pressed.connect(func() -> void: connect_openbot_requested.emit())
	_top_right_row.add_child(_connect_btn)

	_sync_btn = _make_button("Sincronizar", 12, true)
	_apply_button_theme(_sync_btn, COLOR_CHARCOAL_BTN, COLOR_CHARCOAL_BTN_HOVER, COLOR_CHARCOAL_BTN_PRESSED, COLOR_TEXT_LIGHT, 8, 12, 5, COLOR_CHARCOAL_BORDER, false)
	_sync_btn.pressed.connect(func() -> void: sync_requested.emit())
	_top_right_row.add_child(_sync_btn)

	_demo_btn = _make_button("Modo Exemplo", 12, true)
	_demo_btn.pressed.connect(func() -> void: demo_mode_toggled.emit(not _demo_enabled))
	_top_right_row.add_child(_demo_btn)
	_refresh_demo_button_style()


func _refresh_demo_button_style() -> void:
	if _demo_btn == null:
		return
	var pad_x: int = int(roundf(12.0 * _ui_boost))
	var pad_y: int = int(roundf(5.0 * _ui_boost))
	if _demo_enabled:
		_demo_btn.text = "Modo Exemplo: ON"
		_apply_button_theme(_demo_btn, COLOR_BLUE, COLOR_BLUE_HOVER, COLOR_BLUE_PRESSED, Color.WHITE, 8, pad_x, pad_y, COLOR_BLUE_HOVER, false)
	else:
		_demo_btn.text = "Modo Exemplo"
		_apply_button_theme(_demo_btn, COLOR_CHARCOAL_BTN, COLOR_CHARCOAL_BTN_HOVER, COLOR_CHARCOAL_BTN_PRESSED, COLOR_TEXT_LIGHT_MUTED, 8, pad_x, pad_y, COLOR_CHARCOAL_BORDER, false)


# ==============================================================================
# SECTION 2: LEFT COLLAPSIBLE ROSTER PANEL
# ==============================================================================
func _build_roster_panel() -> void:
	_roster_margin = MarginContainer.new()
	_roster_margin.name = "RosterMargin"
	_roster_margin.anchor_left = 0.0
	_roster_margin.anchor_top = 0.0
	_roster_margin.anchor_right = 0.0
	_roster_margin.anchor_bottom = 0.0
	_roster_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_roster_margin.add_theme_constant_override("margin_left", 14)
	_roster_margin.add_theme_constant_override("margin_top", 62)
	_root.add_child(_roster_margin)

	_roster_style = _make_white_card_style(COLOR_WHITE_CARD, 14, COLOR_CARD_BORDER, 1, 12, 10, 12)
	_roster_panel = PanelContainer.new()
	_roster_panel.name = "AgentRosterPanel"
	_roster_panel.custom_minimum_size = Vector2(220.0, 0.0)
	_roster_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_roster_panel.add_theme_stylebox_override("panel", _roster_style)
	_roster_margin.add_child(_roster_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 8)
	_roster_panel.add_child(vbox)

	var header: HBoxContainer = HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 6)
	vbox.add_child(header)

	_roster_header_label = _make_label("Agentes (0)", 13, COLOR_TEXT_DARK, true)
	_roster_header_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_roster_header_label)

	_roster_toggle_btn = _make_button("−", 12, true)
	_roster_toggle_btn.custom_minimum_size = Vector2(26.0, 24.0)
	_apply_button_theme(_roster_toggle_btn, COLOR_SOFT_GRAY, COLOR_WHITE_HOVER, COLOR_WHITE_PRESSED, COLOR_TEXT_DARK, 6, 4, 2, COLOR_SUBTLE_DIVIDER, false)
	_roster_toggle_btn.pressed.connect(_on_roster_toggle_pressed)
	header.add_child(_roster_toggle_btn)

	_roster_scroll = ScrollContainer.new()
	_roster_scroll.custom_minimum_size = Vector2(196.0, 260.0)
	_roster_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_roster_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	vbox.add_child(_roster_scroll)

	_roster_list_vbox = VBoxContainer.new()
	_roster_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_roster_list_vbox.add_theme_constant_override("separation", 5)
	_roster_scroll.add_child(_roster_list_vbox)

	var init_lbl: Label = _make_label("Nenhum agente conectado", 11, COLOR_TEXT_MUTED, false)
	_roster_list_vbox.add_child(init_lbl)


func _on_roster_toggle_pressed() -> void:
	_roster_collapsed = not _roster_collapsed
	_roster_scroll.visible = not _roster_collapsed
	_roster_toggle_btn.text = "+" if _roster_collapsed else "−"


# ==============================================================================
# SECTION 3: NON-BLOCKING EMPTY STATE BANNER
# ==============================================================================
func _build_empty_state_banner() -> void:
	_empty_margin = MarginContainer.new()
	_empty_margin.name = "EmptyStateBannerMargin"
	_empty_margin.anchor_left = 0.0
	_empty_margin.anchor_top = 1.0
	_empty_margin.anchor_right = 1.0
	_empty_margin.anchor_bottom = 1.0
	_empty_margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_empty_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_empty_margin.visible = false
	_empty_margin.add_theme_constant_override("margin_left", 16)
	_empty_margin.add_theme_constant_override("margin_right", 16)
	_empty_margin.add_theme_constant_override("margin_bottom", 20)
	_root.add_child(_empty_margin)

	var center: CenterContainer = CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_empty_margin.add_child(center)

	_empty_card = PanelContainer.new()
	_empty_card.name = "EmptyStateCard"
	_empty_card.custom_minimum_size = Vector2(460.0, 0.0)
	_empty_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_empty_card.add_theme_stylebox_override("panel", _make_white_card_style(COLOR_WHITE_INSPECTOR, 16, COLOR_CARD_BORDER, 2, 20, 16, 16))
	center.add_child(_empty_card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 8)
	_empty_card.add_child(vbox)

	_empty_title_label = _make_label("Nenhum agente conectado ao Escritório AI Native", 15, COLOR_TEXT_DARK, true)
	_empty_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_empty_title_label)

	_empty_desc_label = _make_label(
		"Conecte seus agentes do OpenBot exportando o arquivo JSON de estado ou ative o Modo Exemplo para explorar o painel agora.",
		12,
		COLOR_TEXT_MUTED,
		false
	)
	_empty_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_empty_desc_label)

	var path_box: PanelContainer = PanelContainer.new()
	path_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	path_box.add_theme_stylebox_override("panel", _make_style(COLOR_SOFT_GRAY, 8, COLOR_SUBTLE_DIVIDER, 1, 10, 7))
	vbox.add_child(path_box)

	_empty_path_label = _make_label("Padrão: ~/OpenBot/Shared/office-agents.json\nVariável opcional: OPENBOT_AGENTS_PATH", 11, COLOR_TEXT_DARK, false)
	_empty_path_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	path_box.add_child(_empty_path_label)

	var actions_row: HBoxContainer = HBoxContainer.new()
	actions_row.alignment = BoxContainer.ALIGNMENT_END
	actions_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actions_row.add_theme_constant_override("separation", 8)
	vbox.add_child(actions_row)

	_empty_connect_btn = _make_button("Conectar OpenBot", 13, true)
	_empty_connect_btn.custom_minimum_size = Vector2(170.0, 36.0)
	_apply_button_theme(_empty_connect_btn, COLOR_EMERALD, COLOR_EMERALD_HOVER, COLOR_EMERALD_PRESSED, Color.WHITE, 10, 16, 7, Color.TRANSPARENT, true)
	_empty_connect_btn.pressed.connect(func() -> void: connect_openbot_requested.emit())
	actions_row.add_child(_empty_connect_btn)

	_empty_demo_btn = _make_button("Ativar Modo Exemplo", 13, true)
	_empty_demo_btn.custom_minimum_size = Vector2(184.0, 36.0)
	_apply_button_theme(_empty_demo_btn, COLOR_BLUE, COLOR_BLUE_HOVER, COLOR_BLUE_PRESSED, Color.WHITE, 10, 16, 7, Color.TRANSPARENT, true)
	_empty_demo_btn.pressed.connect(func() -> void: demo_mode_toggled.emit(true))
	actions_row.add_child(_empty_demo_btn)


# ==============================================================================
# SECTION 4: SELECTED AGENT INSPECTOR CARD (BOTTOM-RIGHT)
# ==============================================================================
func _build_inspector_card() -> void:
	_inspector_margin = MarginContainer.new()
	_inspector_margin.name = "AgentInspectorMargin"
	_inspector_margin.anchor_left = 1.0
	_inspector_margin.anchor_top = 1.0
	_inspector_margin.anchor_right = 1.0
	_inspector_margin.anchor_bottom = 1.0
	_inspector_margin.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_inspector_margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_inspector_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inspector_margin.visible = false
	_inspector_margin.add_theme_constant_override("margin_right", 14)
	_inspector_margin.add_theme_constant_override("margin_bottom", 64)
	_root.add_child(_inspector_margin)

	_inspector_style = _make_white_card_style(COLOR_WHITE_INSPECTOR, 16, COLOR_BLUE, 2, 16, 14, 16)
	_inspector_card = PanelContainer.new()
	_inspector_card.name = "AgentInspectorCard"
	_inspector_card.custom_minimum_size = Vector2(348.0, 0.0)
	_inspector_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_inspector_card.add_theme_stylebox_override("panel", _inspector_style)
	_inspector_margin.add_child(_inspector_card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 9)
	_inspector_card.add_child(vbox)

	# Header: tag + name/role + close
	var header: HBoxContainer = HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 8)
	vbox.add_child(header)

	_inspector_tag_pill = PanelContainer.new()
	_inspector_tag_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inspector_tag_style = _make_style(COLOR_BLUE, 7, Color.TRANSPARENT, 0, 8, 4)
	_inspector_tag_pill.add_theme_stylebox_override("panel", _inspector_tag_style)
	header.add_child(_inspector_tag_pill)

	_inspector_tag_label = _make_label("SET", 10, Color.WHITE, true)
	_inspector_tag_pill.add_child(_inspector_tag_label)

	var title_col: VBoxContainer = VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_col.add_theme_constant_override("separation", 1)
	header.add_child(title_col)

	_inspector_name_label = _make_label("Agente", 15, COLOR_TEXT_DARK, true)
	title_col.add_child(_inspector_name_label)

	_inspector_role_label = _make_label("Função", 11, COLOR_TEXT_MUTED, false)
	title_col.add_child(_inspector_role_label)

	_inspector_close_btn = _make_button("×", 14, true)
	_inspector_close_btn.custom_minimum_size = Vector2(28.0, 28.0)
	_apply_button_theme(_inspector_close_btn, COLOR_SOFT_GRAY, COLOR_WHITE_HOVER, COLOR_WHITE_PRESSED, COLOR_TEXT_MUTED, 999, 4, 2, COLOR_SUBTLE_DIVIDER, false)
	_inspector_close_btn.pressed.connect(func() -> void: close_selection_pressed.emit())
	header.add_child(_inspector_close_btn)

	# Status + Metadata row
	var status_row: HBoxContainer = HBoxContainer.new()
	status_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	status_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_row.add_theme_constant_override("separation", 8)
	vbox.add_child(status_row)

	_inspector_status_pill = PanelContainer.new()
	_inspector_status_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inspector_status_pill_style = _make_style(Color(COLOR_EMERALD.r, COLOR_EMERALD.g, COLOR_EMERALD.b, 0.14), 999, COLOR_EMERALD, 1, 9, 3)
	_inspector_status_pill.add_theme_stylebox_override("panel", _inspector_status_pill_style)
	status_row.add_child(_inspector_status_pill)

	var st_hbox: HBoxContainer = HBoxContainer.new()
	st_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	st_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	st_hbox.add_theme_constant_override("separation", 5)
	_inspector_status_pill.add_child(st_hbox)

	var st_dot_wrap: CenterContainer = CenterContainer.new()
	st_dot_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	st_hbox.add_child(st_dot_wrap)

	_inspector_status_dot = Panel.new()
	_inspector_status_dot.custom_minimum_size = Vector2(7.0, 7.0)
	_inspector_status_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inspector_status_dot_style = _make_style(COLOR_EMERALD, 999, Color.TRANSPARENT, 0, 0, 0)
	_inspector_status_dot.add_theme_stylebox_override("panel", _inspector_status_dot_style)
	st_dot_wrap.add_child(_inspector_status_dot)

	_inspector_status_label = _make_label("Ocioso", 11, COLOR_TEXT_DARK, true)
	st_hbox.add_child(_inspector_status_label)

	_inspector_meta_label = _make_label("", 11, COLOR_TEXT_MUTED, false)
	_inspector_meta_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inspector_meta_label.clip_text = true
	_inspector_meta_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	status_row.add_child(_inspector_meta_label)

	# Current task box
	var task_box: PanelContainer = PanelContainer.new()
	task_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	task_box.add_theme_stylebox_override("panel", _make_style(COLOR_SOFT_GRAY, 9, COLOR_SUBTLE_DIVIDER, 1, 10, 7))
	vbox.add_child(task_box)

	var task_col: VBoxContainer = VBoxContainer.new()
	task_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	task_col.add_theme_constant_override("separation", 2)
	task_box.add_child(task_col)

	var task_title: Label = _make_label("TAREFA ATUAL", 9, COLOR_TEXT_MUTED, true)
	task_col.add_child(task_title)

	_inspector_task_label = _make_label("Sem tarefa ativa no momento", 12, COLOR_TEXT_DARK, false)
	_inspector_task_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	task_col.add_child(_inspector_task_label)

	# Recent logs section
	var logs_title: Label = _make_label("LOGS RECENTES", 9, COLOR_TEXT_MUTED, true)
	vbox.add_child(logs_title)

	var logs_scroll: ScrollContainer = ScrollContainer.new()
	logs_scroll.custom_minimum_size = Vector2(0.0, 68.0)
	logs_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	logs_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	vbox.add_child(logs_scroll)

	_inspector_logs_vbox = VBoxContainer.new()
	_inspector_logs_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inspector_logs_vbox.add_theme_constant_override("separation", 3)
	logs_scroll.add_child(_inspector_logs_vbox)

	# Command input row
	var cmd_row: HBoxContainer = HBoxContainer.new()
	cmd_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cmd_row.add_theme_constant_override("separation", 6)
	vbox.add_child(cmd_row)

	_inspector_cmd_input = LineEdit.new()
	_inspector_cmd_input.placeholder_text = "Enviar tarefa ou comando..."
	_inspector_cmd_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inspector_cmd_input.custom_minimum_size = Vector2(0.0, 34.0)
	_inspector_cmd_input.add_theme_font_size_override("font_size", 12)
	_inspector_cmd_input.add_theme_color_override("font_color", COLOR_TEXT_DARK)
	_inspector_cmd_input.add_theme_color_override("font_placeholder_color", COLOR_TEXT_MUTED)
	_inspector_cmd_input.add_theme_stylebox_override("normal", _make_style(COLOR_SOFT_GRAY, 8, COLOR_CARD_BORDER, 1, 10, 6))
	_inspector_cmd_input.add_theme_stylebox_override("focus", _make_style(Color.WHITE, 8, COLOR_BLUE, 2, 10, 6))
	_inspector_cmd_input.text_submitted.connect(func(_txt: String) -> void: _submit_command())
	cmd_row.add_child(_inspector_cmd_input)

	_inspector_send_btn = _make_button("Enviar tarefa", 12, true)
	_inspector_send_btn.custom_minimum_size = Vector2(106.0, 34.0)
	_apply_button_theme(_inspector_send_btn, COLOR_EMERALD, COLOR_EMERALD_HOVER, COLOR_EMERALD_PRESSED, Color.WHITE, 8, 12, 6, Color.TRANSPARENT, false)
	_inspector_send_btn.pressed.connect(_submit_command)
	cmd_row.add_child(_inspector_send_btn)

	# Footer action: focus camera
	_inspector_focus_btn = _make_button("Focar câmera", 12, true)
	_inspector_focus_btn.custom_minimum_size = Vector2(0.0, 32.0)
	_apply_white_pill_button(_inspector_focus_btn, COLOR_CARD_BORDER, COLOR_TEXT_DARK, 8, 12, 5)
	_inspector_focus_btn.pressed.connect(func() -> void:
		if not _selected_agent_id.is_empty():
			focus_agent_requested.emit(_selected_agent_id)
	)
	vbox.add_child(_inspector_focus_btn)


func _submit_command() -> void:
	if _selected_agent_id.is_empty() or _inspector_cmd_input == null:
		return
	var cmd_text: String = _inspector_cmd_input.text.strip_edges()
	if cmd_text.is_empty():
		return
	_inspector_cmd_input.text = ""
	command_submitted.emit(_selected_agent_id, cmd_text)


# ==============================================================================
# SECTION 5: BOTTOM-RIGHT CAMERA CONTROLS
# ==============================================================================
func _build_camera_dock() -> void:
	_cam_dock_margin = MarginContainer.new()
	_cam_dock_margin.name = "CameraDockMargin"
	_cam_dock_margin.anchor_left = 1.0
	_cam_dock_margin.anchor_top = 1.0
	_cam_dock_margin.anchor_right = 1.0
	_cam_dock_margin.anchor_bottom = 1.0
	_cam_dock_margin.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_cam_dock_margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_cam_dock_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cam_dock_margin.add_theme_constant_override("margin_right", 14)
	_cam_dock_margin.add_theme_constant_override("margin_bottom", 14)
	_root.add_child(_cam_dock_margin)

	_cam_dock_row = HBoxContainer.new()
	_cam_dock_row.name = "CameraDock"
	_cam_dock_row.alignment = BoxContainer.ALIGNMENT_END
	_cam_dock_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cam_dock_row.add_theme_constant_override("separation", 8)
	_cam_dock_margin.add_child(_cam_dock_row)

	_cam_zoom_out_btn = _make_button("−", 18, true)
	_cam_zoom_out_btn.custom_minimum_size = Vector2(38.0, 38.0)
	_apply_white_pill_button(_cam_zoom_out_btn, COLOR_CARD_BORDER, COLOR_TEXT_DARK, 999, 0, 0)
	_cam_zoom_out_btn.pressed.connect(func() -> void: zoom_out_pressed.emit())
	_cam_dock_row.add_child(_cam_zoom_out_btn)

	_cam_zoom_in_btn = _make_button("+", 18, true)
	_cam_zoom_in_btn.custom_minimum_size = Vector2(38.0, 38.0)
	_apply_white_pill_button(_cam_zoom_in_btn, COLOR_CARD_BORDER, COLOR_TEXT_DARK, 999, 0, 0)
	_cam_zoom_in_btn.pressed.connect(func() -> void: zoom_in_pressed.emit())
	_cam_dock_row.add_child(_cam_zoom_in_btn)

	_cam_reset_btn = _make_button(_center_glyph, 16, true)
	_cam_reset_btn.custom_minimum_size = Vector2(38.0, 38.0)
	_apply_white_pill_button(_cam_reset_btn, COLOR_CARD_BORDER, COLOR_TEXT_DARK, 999, 0, 0)
	_cam_reset_btn.pressed.connect(func() -> void: reset_camera_pressed.emit())
	_cam_dock_row.add_child(_cam_reset_btn)


# ==============================================================================
# SECTION 6: TOAST NOTIFICATION
# ==============================================================================
func _build_toast() -> void:
	_toast_margin = MarginContainer.new()
	_toast_margin.name = "ToastMargin"
	_toast_margin.anchor_left = 0.0
	_toast_margin.anchor_top = 0.0
	_toast_margin.anchor_right = 1.0
	_toast_margin.anchor_bottom = 0.0
	_toast_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_margin.visible = false
	_toast_margin.add_theme_constant_override("margin_top", 56)
	_root.add_child(_toast_margin)

	var center: CenterContainer = CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_margin.add_child(center)

	_toast_style = _make_style(COLOR_CHARCOAL_BAR, 10, COLOR_EMERALD, 1, 14, 8)
	_toast_style.shadow_color = COLOR_SHADOW_DARK
	_toast_style.shadow_size = 10
	_toast_style.shadow_offset = Vector2(0.0, 3.0)

	_toast_panel = PanelContainer.new()
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_theme_stylebox_override("panel", _toast_style)
	center.add_child(_toast_panel)

	_toast_label = _make_label("", 12, COLOR_TEXT_LIGHT, true)
	_toast_panel.add_child(_toast_label)


# ==============================================================================
# RESPONSIVE LAYOUT & STATUS HELPERS
# ==============================================================================
func _on_viewport_resized() -> void:
	_apply_responsive_layout()


func _apply_responsive_layout() -> void:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		vp_size = Vector2(1280.0, 720.0)

	var portrait: bool = vp_size.y > vp_size.x * 1.15
	var narrow: bool = vp_size.x < 780.0 or portrait
	var short_screen: bool = vp_size.y < 540.0

	if portrait and vp_size.x >= 900.0:
		_ui_boost = 1.50
		_badge_scale = 1.25
	elif vp_size.x < 560.0:
		_ui_boost = 0.88
		_badge_scale = 0.86
	elif short_screen:
		_ui_boost = 0.92
		_badge_scale = 0.92
	else:
		_ui_boost = 1.0
		_badge_scale = 1.0

	var ub: float = _ui_boost

	# Top Control Bar
	_top_content_box.vertical = narrow
	_top_divider.visible = not narrow
	_brand_title_label.add_theme_font_size_override("font_size", int(roundf(14.0 * ub)))
	_conn_label.add_theme_font_size_override("font_size", int(roundf(12.0 * ub)))
	_active_count_label.add_theme_font_size_override("font_size", int(roundf(12.0 * ub)))
	_clock_label.add_theme_font_size_override("font_size", int(roundf(13.0 * ub)))
	_connect_btn.add_theme_font_size_override("font_size", int(roundf(12.0 * ub)))
	_sync_btn.add_theme_font_size_override("font_size", int(roundf(12.0 * ub)))
	_demo_btn.add_theme_font_size_override("font_size", int(roundf(12.0 * ub)))
	_refresh_demo_button_style()

	# Left Roster
	var top_offset: int = int(roundf((96.0 if narrow else 62.0) * ub))
	_roster_margin.add_theme_constant_override("margin_top", top_offset)
	_roster_panel.custom_minimum_size = Vector2(roundf(214.0 * ub), 0.0)
	var roster_h: float = clampf(vp_size.y - float(top_offset) - 110.0, 140.0, 380.0)
	_roster_scroll.custom_minimum_size = Vector2(roundf(190.0 * ub), roster_h)

	# Inspector
	var insp_w: float = minf(roundf(352.0 * ub), vp_size.x - 28.0)
	_inspector_card.custom_minimum_size = Vector2(insp_w, 0.0)

	# Empty state banner
	var empty_w: float = minf(roundf(468.0 * ub), vp_size.x - 32.0)
	_empty_card.custom_minimum_size = Vector2(empty_w, 0.0)

	# Camera dock buttons
	var cam_sz: float = roundf(38.0 * ub)
	_cam_zoom_out_btn.custom_minimum_size = Vector2(cam_sz, cam_sz)
	_cam_zoom_in_btn.custom_minimum_size = Vector2(cam_sz, cam_sz)
	_cam_reset_btn.custom_minimum_size = Vector2(cam_sz, cam_sz)

	# Toast offset
	_toast_margin.add_theme_constant_override("margin_top", top_offset)


func _status_color(status: String) -> Color:
	match status:
		"working":
			return COLOR_EMERALD
		"waiting":
			return COLOR_AMBER
		"error":
			return COLOR_ERROR
		"offline":
			return COLOR_STATUS_OFFLINE
		_:
			return COLOR_STATUS_IDLE


func _status_label(status: String) -> String:
	match status:
		"working":
			return "Trabalhando"
		"waiting":
			return "Aguardando"
		"error":
			return "Erro"
		"offline":
			return "Offline"
		_:
			return "Ocioso"


# ==============================================================================
# STYLE & WIDGET FACTORIES
# ==============================================================================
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
	shadow_size: int
) -> StyleBoxFlat:
	var sb: StyleBoxFlat = _make_style(bg_color, radius, border_color, border_width, pad_x, pad_y)
	sb.shadow_color = COLOR_SHADOW_LIGHT
	sb.shadow_size = shadow_size
	sb.shadow_offset = Vector2(0.0, 3.0)
	return sb
