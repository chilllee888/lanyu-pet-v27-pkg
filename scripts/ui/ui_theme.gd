extends RefCounted
class_name UITheme

static func make_glass_panel(bg: Color = Color(0.08, 0.11, 0.16, 0.78), radius: int = 24, pad: int = 24) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	s.border_color = Color(1.0, 0.96, 0.90, 0.24)
	s.set_border_width_all(2)
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.28)
	s.shadow_size = 12
	return s

static func style_button(btn: Button, accent: bool = false, radius: int = 18) -> void:
	var normal := StyleBoxFlat.new()
	if accent:
		normal.bg_color = Color(0.84, 0.64, 0.34, 0.90)
		normal.border_color = Color(1.0, 0.92, 0.74, 0.65)
	else:
		normal.bg_color = Color(0.11, 0.15, 0.22, 0.74)
		normal.border_color = Color(1.0, 1.0, 1.0, 0.22)
	normal.set_corner_radius_all(radius)
	normal.set_border_width_all(2)
	normal.set_content_margin_all(12)

	var pressed := normal.duplicate()
	pressed.bg_color = normal.bg_color.lightened(0.16)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", pressed)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_color_override("font_color", Color(0.98, 0.97, 0.95))
