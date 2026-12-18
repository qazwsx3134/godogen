class_name ScreenFit
extends Node
## 依視窗短邊換算 UI 縮放，取代「16:9 固定比例」：直式手機不再縮成 0.3 倍。
##   縮放（像素／單位）= max(視窗短邊 ÷ 720, 0.9 × 螢幕像素密度)
## - 桌機與大視窗：短邊 = 720 單位並等比放大，和原本 1280×720 的基準一樣。
## - 手機：1 單位 ≥ 0.9 dp，最小按鈕（52 單位）≥ 46 dp，過 44 dp 的觸控下限。
## 以 autoload `UiScale` 常駐；project.godot 的 stretch 維持 canvas_items＋expand，這裡只調 content_scale_factor。
## 版面不用知道裝置：Container、HFlowContainer 與 custom_maximum_size 依可用寬度自己重排。

const REF_SHORT := 720.0    ## 桌機的邏輯短邊
const MIN_UNIT_DP := 0.9    ## 手機：1 單位至少是多少 dp


## 像素／單位。win 是視窗像素，dpr 是像素／dp（螢幕縮放）。
static func scale_for(win: Vector2, dpr: float) -> float:
	return maxf(minf(win.x, win.y) / REF_SHORT, MIN_UNIT_DP * maxf(dpr, 1.0))


## 瀏海、圓角、手勢列的內縮（左、上、右、下，單位同 UI 單位）。safe 與 screen 是螢幕像素，unit_px 是像素／單位。
static func insets_from(safe: Rect2, screen: Vector2, unit_px: float) -> Vector4:
	if safe.size == Vector2.ZERO or unit_px <= 0.0:
		return Vector4.ZERO
	var raw := Vector4(safe.position.x, safe.position.y, screen.x - safe.end.x, screen.y - safe.end.y)
	return Vector4(maxf(raw.x, 0.0), maxf(raw.y, 0.0), maxf(raw.z, 0.0), maxf(raw.w, 0.0)) / unit_px


## 桌機回傳 0：桌機的 safe area 是「螢幕可用區」，不是視窗，不能直接換算。
static func safe_insets(w: Window) -> Vector4:
	if not OS.has_feature("mobile"):
		return Vector4.ZERO
	var unit_px := w.get_final_transform().get_scale().x
	return insets_from(Rect2(DisplayServer.get_display_safe_area()), Vector2(DisplayServer.screen_get_size()), unit_px)


func _ready() -> void:
	get_window().size_changed.connect(_apply)
	_apply()


func _apply() -> void:
	var w := get_window()
	var base := w.content_scale_size
	if base.x <= 0 or base.y <= 0 or w.size.x <= 0 or w.size.y <= 0:
		return
	# project.godot 的 canvas_items＋expand 本來就會縮放 b；content_scale_factor 補成想要的總縮放
	var b := minf(w.size.x / float(base.x), w.size.y / float(base.y))
	var f := scale_for(Vector2(w.size), DisplayServer.screen_get_scale()) / b
	if not is_equal_approx(w.content_scale_factor, f):
		w.content_scale_factor = f
