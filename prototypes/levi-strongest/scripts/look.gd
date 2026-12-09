extends RefCounted
## Presentation switches. `bodies_2d` draws Levi, titans, trees and the boss as plain 2D shapes; the battle views turn
## it off because they draw the bodies themselves: the default Isometric Miniature sprites (scripts/iso_view.gd) or
## the 2.5D camera (scripts/view3d.gd). Ground marks (telegraph circles, the aim arrow and path, the gate, flight trail,
## armour arc, weak-point rings) always draw in 2D; the 2.5D view lays them on its 3D ground through a SubViewport.

static var bodies_2d := true
## True while the 2.5D camera view runs (drops are 3D models there, so their 2D drawing shrinks to a ground ring).
static var in_3d := false
## 2D world pixels per metre in the 2.5D view (the 540x960 arena is 13.5 x 24 m).
const PX_PER_M := 40.0
## Character heights in metres (scenes/actors/*.tscn use the same values), also used to lift damage numbers above a body.
const HEIGHT := {&"levi": 1.7, &"normal": 2.5, &"abnormal": 2.9, &"armored": 2.7, &"boss": 5.2, &"weak": 1.5, &"nape": 1.7}
