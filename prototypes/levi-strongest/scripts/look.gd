extends RefCounted
## Presentation switches. `bodies_2d` draws Levi, titans, trees and the boss as plain 2D shapes; the battle views turn
## it off because they draw the bodies themselves: the default Isometric Miniature sprites (scripts/iso_view.gd) or
## the 2.5D camera (scripts/view3d.gd). Ground marks (telegraph circles, the aim arrow and path, the gate, flight trail,
## armour arc, weak-point rings) always draw in 2D; the 2.5D view lays them on its 3D ground through a SubViewport.

static var bodies_2d := true
## True while the 2.5D camera view runs (drops are 3D models there, so their 2D drawing shrinks to a ground ring).
static var in_3d := false
## 2D world pixels per metre in the 3D view: the 540x960 px arena is 67.5 x 120 m. Sizes follow Attack on Titan
## (user 2026-12-11): Levi 160 cm, titans 7-15 m, walls 50 m (view3d.tscn), giant trees (view3d.gd tree_height);
## at 8 px/m a titan's 20 px circle is about the body of a 7 m titan.
const PX_PER_M := 8.0
## Character heights in metres (scenes/actors/*.tscn use the same values), also used to lift damage numbers above a body.
const HEIGHT := {&"levi": 1.6, &"normal": 7.0, &"abnormal": 9.0, &"armored": 10.0, &"boss": 15.0, &"weak": 6.0, &"nape": 12.0}
const FIELD_SKINS := ["titan_plain_textured", "titan_odd_textured", "titan_small_textured"]
