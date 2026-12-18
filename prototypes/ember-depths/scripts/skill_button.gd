extends "res://scripts/juicy_button.gd"
## Sword skill button on the battle HUD. The touch pad fires `pressed`; this only shows name, lock and cooldown.


func refresh(skill: Dictionary, cooldown_left: float, unlocked: bool) -> void:
	disabled = not unlocked or cooldown_left > 0.0
	%Cooldown.value = cooldown_left / skill.cd * 100.0 if unlocked else 100.0
	%SkillLabel.text = skill.name if unlocked else "%s\n熟練 %d" % [skill.name, skill.need]
	%TimeLabel.text = ("%.1f" % cooldown_left) if unlocked and cooldown_left > 0.0 else ""
