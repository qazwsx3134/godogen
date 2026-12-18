extends "res://scripts/juicy_button.gd"
## One legacy offer of a fallen life (Game.legacy_offers), picked in town. A card with a `kind` gets a coloured
## stripe and a kind label (遺物 / 武器記憶 / 遺產 / 血脈); the monument's upgrade cards have none.

const KINDS: Dictionary = {
	"relic": {"name": "遺物", "color": Color("c9a0ff")},
	"memory": {"name": "武器記憶", "color": Color("8ab4ff")},
	"estate": {"name": "遺產", "color": Color("f0d060")},
	"bloodline": {"name": "血脈", "color": Color("ff8c8c")},
}


func show_offer(offer: Dictionary) -> void:
	%Title.text = offer.title
	%Text.text = offer.text
	var kind: Dictionary = KINDS.get(offer.get("kind", ""), {})
	%Kind.visible = not kind.is_empty()
	%Stripe.visible = not kind.is_empty()
	if not kind.is_empty():
		%Kind.text = kind.name
		%Kind.modulate = kind.color
		%Stripe.color = kind.color
