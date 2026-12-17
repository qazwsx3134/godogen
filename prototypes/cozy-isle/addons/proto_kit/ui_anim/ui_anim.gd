class_name UiAnim
## 共用出場動畫：只動 modulate:a 與 offset_transform_*（visual only），
## 不碰 visible／scale／position，Container 不重排、點擊範圍不變。
##
## 動畫語氣與速度是全域設定，元件每次播放時才讀，遊戲的設定畫面改了立刻生效：
##   UiAnim.profile = UiAnim.Profile.PREMIUM   # 休閒彈跳 → 克制俐落
##   UiAnim.motion_scale = 0.0                 # 減少動態：時長歸零，直接到終點
## 時長用 FAST／NORMAL／SLOW 再經 dur() 換算，不要在元件裡寫死秒數。

enum Type { SCALE, SLIDE_IN_LEFT, SLIDE_IN_RIGHT }
## CASUAL：從 0 長大、TRANS_BACK 回彈、hover 帶旋轉（休閒手遊）。
## PREMIUM：0.94→1 淡入、小位移、TRANS_QUINT 無回彈、hover 不旋轉（主機／商業大作）。
enum Profile { CASUAL, PREMIUM }

const FAST := 0.12    ## hover、按下回彈、遮罩淡入
const NORMAL := 0.18  ## 元件出場、面板開關
const SLOW := 0.28    ## 大面板、獎勵演出
const SLIDE_DISTANCE := 80.0
const MAX_STAGGER := 0.3  ## 依序出場的總延遲上限：格子再多，最後一個也在這之內開始

static var profile: Profile = Profile.CASUAL
static var motion_scale := 1.0


## 換算成實際秒數（乘上 motion_scale）。
static func dur(seconds: float) -> float:
	return seconds * maxf(motion_scale, 0.0)


## 動作幅度倍率：PREMIUM 只留約三分之一的擠壓與位移。
static func amp() -> float:
	return 1.0 if profile == Profile.CASUAL else 0.35


## 出場曲線：CASUAL 回彈，PREMIUM 平滑減速。
static func trans() -> Tween.TransitionType:
	return Tween.TRANS_BACK if profile == Profile.CASUAL else Tween.TRANS_QUINT


## 依序出場時每個元素的延遲（換算前的秒數）：n 個元素的總延遲不超過 MAX_STAGGER。
static func stagger(step: float, count: int) -> float:
	if count <= 1:
		return step
	return minf(step, MAX_STAGGER / (count - 1))


## 開啟 visual-only 的 offset transform，pivot 在中心。
static func enable(c: Control) -> void:
	c.offset_transform_enabled = true
	c.offset_transform_visual_only = true
	c.offset_transform_pivot_ratio = Vector2(0.5, 0.5)


static func hide_for_anim(c: CanvasItem) -> void:
	c.modulate.a = 0.0


## 把 c 的出場動畫排進 tween（tween 需已 set_parallel）。duration、delay 傳原始秒數，這裡會換算。
static func appear(tween: Tween, c: Control, type: Type, duration: float, delay: float) -> void:
	enable(c)
	var d := dur(duration)
	var wait := dur(delay)
	var premium := profile == Profile.PREMIUM
	match type:
		Type.SCALE:
			var from := Vector2.ONE * 0.94 if premium else Vector2.ZERO
			tween.tween_property(c, "offset_transform_scale", Vector2.ONE, d).from(from) \
				.set_delay(wait).set_trans(trans()).set_ease(Tween.EASE_OUT)
			if premium:
				tween.tween_property(c, "offset_transform_position", Vector2.ZERO, d).from(Vector2(0, 12)) \
					.set_delay(wait).set_trans(trans()).set_ease(Tween.EASE_OUT)
		Type.SLIDE_IN_LEFT, Type.SLIDE_IN_RIGHT:
			var dir := -1.0 if type == Type.SLIDE_IN_LEFT else 1.0
			tween.tween_property(c, "offset_transform_position", Vector2.ZERO, d) \
				.from(Vector2(dir * SLIDE_DISTANCE * amp(), 0)).set_delay(wait) \
				.set_trans(trans()).set_ease(Tween.EASE_OUT)
	# CASUAL 直接現形讓彈跳當主角；PREMIUM 用淡入帶出質感
	var fade := d * 0.8 if premium else minf(d, 0.01)
	tween.tween_property(c, "modulate:a", 1.0, fade).set_delay(wait)


## 消失：CASUAL 微微放大再縮到 0（TRANS_BACK＋EASE_IN）；PREMIUM 縮到 0.96 淡出。呼叫端在 tween 結束後再隱藏。
static func disappear(tween: Tween, c: Control, duration: float) -> void:
	enable(c)
	var d := dur(duration)
	if profile == Profile.PREMIUM:
		tween.tween_property(c, "offset_transform_scale", Vector2.ONE * 0.96, d * 0.8) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_property(c, "modulate:a", 0.0, d * 0.8)
		return
	tween.tween_property(c, "offset_transform_scale", Vector2.ZERO, d) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(c, "modulate:a", 0.0, d)


## 獎勵 Burst：在 c 中心放射爆開一圈方塊粒子，並讓 c 彈一下。粒子播完自動釋放。
static func burst(c: Control, color := Color(1.0, 0.85, 0.3), amount := 16, speed := 220.0) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = c.size / 2
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = 0.35
	p.spread = 180.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.damping_min = speed * 1.5
	p.damping_max = speed * 2.0
	p.scale_amount_min = 3.0
	p.scale_amount_max = 6.0
	p.color = color
	p.finished.connect(p.queue_free)
	c.add_child(p)
	p.emitting = true
	enable(c)
	var k := amp()
	c.create_tween().tween_property(c, "offset_transform_scale", Vector2.ONE, dur(NORMAL)) \
		.from(Vector2(1.0 + 0.4 * k, 1.0 - 0.25 * k)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return p


## 一次性 UI 音效：音高隨機 ±jitter 避免死板。播完自動釋放；stream 為 null 時不做事。
static func play_sfx(from: Node, stream: AudioStream, pitch := 1.0, jitter := 0.08, bus := &"Master") -> AudioStreamPlayer:
	if stream == null or not from.is_inside_tree():
		return null
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = bus
	p.pitch_scale = pitch * randf_range(1.0 - jitter, 1.0 + jitter)
	p.finished.connect(p.queue_free)
	p.autoplay = true
	# 掛在 tree root，不污染呼叫端（例如手牌 Container）的子 node；deferred 避免 _ready 期間 root 忙碌
	from.get_tree().root.add_child.call_deferred(p)
	return p
