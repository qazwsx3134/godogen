extends Button
## One legacy offer of a fallen life (Game.legacy_offers), picked in town.


func show_offer(offer: Dictionary) -> void:
	%Title.text = offer.title
	%Text.text = offer.text
