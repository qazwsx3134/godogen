@tool
extends Parallax2D
## 遠景五層，各層的鐘樓在首勝後亮起。
const FLOORS := ["trail", "ridge", "mushwood", "ruins", "starfall"]
# Each floor passes a clue about the missing caravan to the next.
const TRACES := [
	"青草沾著銅屑，車轍停在半空。",
	"山風捲起一角車篷，上面縫著林道的路標。",
	"在發光的林間，車夫把斷橋畫在菌傘背面。",
	"橋索上拴著整隊人的名牌，少了一枚。",
	"星光照出最後一枚名牌。守鐘人還在等車。"
]
const VOICES := [
	"那晚城裡的鐘往上墜，帶走了五條街。林道上還聽得到第一聲。",
	"找回的鐘聲裡有腳步聲。有人正從山脊那頭往家裡跑。",
	"菇林裡每扇門都通往昨天。跟著敲門聲，別跟著自己的影子。",
	"廢墟的守鐘人留下字條，說他拆了吊橋，好讓城停在雲上。",
	"星落時，最後一座鐘會問你想回哪裡。替我們回答，回有燈的地方。",
	"五聲鐘響，失散的街道接回了廣場。今晚，家家都為守鐘人留了燈。"
]
var lit := 0


func sync(wins: Dictionary) -> int:
	var mask := 0
	var chapter := FLOORS.size()
	for i in FLOORS.size():
		if int(wins.get(FLOORS[i], 0)) > 0:
			mask |= 1 << i
		else:
			chapter = mini(chapter, i)
	if lit != mask:
		lit = mask
		queue_redraw()
	return chapter


func _draw() -> void:
	var ink := Color("405774")
	# 島底的斷岩與懸根在建築後面，中央鐘塔貫穿五層。
	for i in range(-65, 66, 3):
		var depth := int(17 * (1.0 - absf(i) / 66.0)) + posmod(i * 37, 9)
		draw_rect(Rect2(294+i,107,3,depth), ink.lerp(Color("86abb9"), float(posmod(i,7))/11.0))
	for spire in [-12, 0, 12]:
		var roof := 29 if spire else 19
		draw_rect(Rect2(296+spire,roof,11,32), ink)
		draw_rect(Rect2(297+spire,roof,6,32), Color("a0bac7"))
		draw_rect(Rect2(299+spire,roof+2,2,8), Color("48617f"))
		draw_colored_polygon(PackedVector2Array([Vector2(293+spire,roof),Vector2(301+spire,roof-15),Vector2(309+spire,roof)]),ink)
		draw_line(Vector2(301+spire,roof-15), Vector2(295+spire,roof), Color("f0c290"))
		draw_rect(Rect2(302+spire,roof-15,6,2),Color("d88d6c"))
	var slate := Color("64859b")
	var ivory := Color("ccdad2")
	var brass := Color("f1b77b")
	for level in 5:
		var width := 81 - 14 * level
		var y := 105 - 14 * level
		var x := 294 + level * 2
		var lamp := Color("fff6b0") if lit & (1 << level) else Color("7bbbc8")
		draw_colored_polygon(PackedVector2Array([Vector2(x-width,y),Vector2(x+width,y),
			Vector2(x+width-13,y+7),Vector2(x+6,y+13),Vector2(x-18,y+11),Vector2(x-width+11,y+6)]),ink)
		for i in range(-width+4,width-4,4):
			var y0 := y - 3 - posmod(i*23+level, 5)
			draw_rect(Rect2(x+i,y0,4,5), Color("427a79"))
			draw_rect(Rect2(x+i,y0,3,1), Color("95c7a7"))
		for i in range(-width+6,width-5,7):
			var h := 4 + posmod(i*i+level, 8)
			draw_rect(Rect2(x+i,y-h,6,h),slate)
			draw_rect(Rect2(x+i,y-h,3,h),ivory)
			draw_rect(Rect2(x+i+2,y-h+2,2,3),ink)
			draw_rect(Rect2(x+i+2,y-h+2,1,2),lamp)
			draw_line(Vector2(x+i-1,y-h), Vector2(x+i+5,y-h),ink)
		for side in [-1,1]:
			var tx: int = x + side * (width-6)
			draw_rect(Rect2(tx-3,y-14,7,14),ivory)
			draw_rect(Rect2(tx+1,y-14,3,14),slate)
			draw_rect(Rect2(tx-1,y-10,2,7),ink)
			draw_colored_polygon(PackedVector2Array([Vector2(tx-5,y-13),Vector2(tx,y-24),Vector2(tx+5,y-13)]),ink)
			draw_line(Vector2(tx,y-24),Vector2(tx-4,y-14),brass)
			draw_rect(Rect2(tx-1,y-26,2,2),lamp)
		draw_rect(Rect2(x-width,y-2,width*2,2), Color("4a837c"))
		draw_rect(Rect2(x-width,y,width*2,1),brass)
		for band in range(2,8,2):
			draw_line(Vector2(x-width+band*2,y+band),Vector2(x+width-band*2,y+band),slate.darkened(band*0.048))
		if lit & (1 << level):
			draw_circle(Vector2(x,y+3),8,Color("ffce652e"))
		draw_rect(Rect2(x-3,y+1,6,3),lamp)
	for ix in [246,247,250,327,328]:
		draw_line(Vector2(ix,106), Vector2(ix,140+ix%12), Color("9ce3ea99"))
	for cloud in [Vector2(220,92),Vector2(324,73),Vector2(271,119)]:
		for j in 4:
			draw_rect(Rect2(cloud.x+j*7,cloud.y+j*2,54-j*6,2),Color("dff7fa40"))
