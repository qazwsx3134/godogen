extends Node2D
## Short-lived, world-space flourishes. Damage and target selection remain in HuntField.
const PALETTE := {
	"power_strike": Color("ff9850"), "cleave": Color("8cfbfa"),
	"twin_slash": Color("ff5767"), "holy_smite": Color("ffdd72"),
	"piercing_arrow": Color("86fd99"), "wind_volley": Color("79efff"),
	"arc_bolt": Color("b493ff"), "starfall_burst": Color("ff97e0"),
}
var events: Array[Dictionary] = []


var _strike: Texture2D


func _ready() -> void:
	var base := "res://art/placeholder_har/combat_"
	if ResourceLoader.exists(base + "strike.webp"):
		_strike = load(base + "strike.webp")


func emit(skill: String, at: Vector2, dir: float, color: Color, family: int, contact: bool, radius := 0.0) -> void:
	if events.size() >= 36:
		events.pop_front()
	events.append({"id": skill, "at": to_local(at), "dir": dir, "color": PALETTE.get(skill, color),
		"family": family, "hit": contact, "radius": radius, "age": 0.0, "life": 0.32 if contact else 0.22})
	queue_redraw()


func _process(delta: float) -> void:
	if events.is_empty():
		return
	for i in range(events.size() - 1, -1, -1):
		events[i].age += delta
		if events[i].age >= events[i].life:
			events.remove_at(i)
	queue_redraw()


func _draw() -> void:
	for event in events:
		var t: float = event.age / event.life
		var reach := 1.0 - pow(1.0 - t, 3.0)
		var ink := Color(event.color, 1.0 - t * t)
		var core := Color(1, 1, 0.93, ink.a)
		draw_set_transform(event.at, 0.0, Vector2(event.dir, 1))
		if not event.hit:
			match event.family:
				1:
					draw_arc(Vector2(-9, 0), 23, -1.1, 1.1, 16, ink, 2.0)
					draw_polyline(PackedVector2Array([Vector2(1,-20),Vector2(-9 + 21 * reach,0),Vector2(1,20)]),core,1)
				2:
					for j in 5:
						var p := Vector2.from_angle(TAU * j / 5.0 + t * 2.0) * (22.0 - 18.0 * reach)
						draw_rect(Rect2(p.round(), Vector2.ONE * 3), ink)
			continue
		if _strike:
			# Three successive streaks, from the thin leading edge to a flared impact.
			var frame := mini(2, int(t * 5.0))
			var width := 21.0 + reach * 11.0
			draw_texture_rect_region(_strike, Rect2(-width * 0.5, -23, width, 43),
				Rect2((2 - frame) * 54, 0, 54, 88), Color(1, 1, 1, ink.a))
		if float(event.get("radius", 0.0)) > 0.0:
			var r: float = float(event.radius) * (0.35 + 0.65 * reach)
			draw_arc(Vector2.ZERO, r, -PI * 0.48, PI * 0.48, 28, ink, 5.0 * (1.0 - t))
			draw_arc(Vector2.ZERO, r * 0.78, -PI * 0.42, PI * 0.42, 24, core, 2.5 * (1.0 - t))
		var length := 7.0 + 21.0 * reach
		match event.id:
			"holy_smite":
				draw_line(Vector2(0,-75), Vector2(0,10), ink, 10.0 * (1.0 - t))
				draw_line(Vector2(-16,-14),Vector2(16,-14),core,3)
			"twin_slash", "cleave":
				for sign_y in [-1, 1]:
					draw_line(Vector2(-length, sign_y * length * 0.65), Vector2(length, -sign_y * length * 0.65), ink, 3)
			"piercing_arrow", "wind_volley":
				for y in [-6, 0, 6]:
					draw_line(Vector2(-26 + t * 40, y), Vector2(length, y * (1.0 - reach)), ink, 2)
			"starfall_burst":
				for j in 3:
					var star := Vector2((j - 1) * 15, -12 * (j % 2))
					draw_line(star + Vector2(29, -65) * (1.0-t), star, ink, 3)
					draw_circle(star, 4.0 * (1.0 - t), core)
			"arc_bolt":
				draw_polyline(PackedVector2Array([Vector2(11,-52),Vector2(-9,-21),Vector2(6,-23),Vector2.ZERO]), ink, 4)
			_:
				draw_arc(Vector2.ZERO, length, 0, TAU, 24, ink, 2)
		for j in 8:
			var ray := Vector2.from_angle(j * TAU / 8.0 + 0.26)
			var tip := ray * length * (0.65 if j % 2 else 1.0)
			draw_line(tip * (0.4 + t * 0.6), tip, core if j % 2 else ink, 2)
