extends SceneTree
## 製作工具：把 panel-000 的外形填成「不透明」深色，疊上 panel-border-000，存成 panel-dark-solid.png。
## 給 FantasyModalPanel 用：彈窗面板不能透出背後畫面的字（panel-dark-000 的填色 alpha 0.9）。
## 填色與 tools/build_fantasy.gd 的 PANEL_FILL 相同，只有 alpha 是 1。
## godot --headless --path . -s tools/bake_modal_panel.gd，接著 godot --headless --path . --editor --import 一次。

const DIR := "res://assets/kenney/fantasy/"
const FILL := Color(0.075, 0.09, 0.1, 1.0)


func _init() -> void:
	var base := Image.load_from_file(ProjectSettings.globalize_path(DIR + "panel-000.png"))
	var edge := Image.load_from_file(ProjectSettings.globalize_path(DIR + "panel-border-000.png"))
	base.convert(Image.FORMAT_RGBA8)
	edge.convert(Image.FORMAT_RGBA8)
	for y in base.get_height():
		for x in base.get_width():
			base.set_pixel(x, y, Color(FILL, FILL.a * base.get_pixel(x, y).a))
	base.blend_rect(edge, Rect2i(Vector2i.ZERO, edge.get_size()), Vector2i.ZERO)
	print("saved ", DIR + "panel-dark-solid.png", " err=", base.save_png(ProjectSettings.globalize_path(DIR + "panel-dark-solid.png")))
	quit()
