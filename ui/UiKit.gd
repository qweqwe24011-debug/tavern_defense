class_name UiKit
extends RefCounted
## Shared pixel-style UI helpers (panels, labels, buttons).

const C_BG := Color("#1a140e")
const C_PANEL := Color("#2e2318")
const C_PANEL_DARK := Color("#241a10")
const C_BORDER := Color("#8a6a3a")
const C_GOLD := Color("#e8c05a")
const C_TEXT := Color("#efe6d0")
const C_DIM := Color("#b0a48a")
const C_RED := Color("#c84a3a")
const C_GREEN := Color("#6a9a4a")
const C_BLUE := Color("#7ac8c8")


static func panel_style(bg: Color, border: Color, border_w: int = 4, margin: int = 14) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(0)
	sb.content_margin_left = margin
	sb.content_margin_right = margin
	sb.content_margin_top = margin
	sb.content_margin_bottom = margin
	return sb


static func label(text: String, size: int = 26, color: Color = C_TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.06))
	l.add_theme_constant_override("outline_size", maxi(2, int(round(float(size) * 0.14))))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func button(text: String, size: int = 26, min_size: Vector2 = Vector2.ZERO) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", C_TEXT)
	b.add_theme_color_override("font_hover_color", C_GOLD)
	b.add_theme_color_override("font_pressed_color", C_GOLD)
	b.add_theme_color_override("font_disabled_color", C_DIM)
	b.add_theme_stylebox_override("normal", panel_style(Color("#3e2f1e"), C_BORDER, 3, 10))
	b.add_theme_stylebox_override("hover", panel_style(Color("#55402a"), C_GOLD, 3, 10))
	b.add_theme_stylebox_override("pressed", panel_style(Color("#2e2318"), C_GOLD, 3, 10))
	b.add_theme_stylebox_override("disabled", panel_style(Color("#241a10"), Color("#5a4a32"), 3, 10))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b
