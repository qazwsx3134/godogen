extends RefCounted
## The two showcases share the same runtime preferences.
static func connect_buttons(profile: Button, reduced: Button) -> void:
	profile.pressed.connect(func():
		UiAnim.profile = UiAnim.Profile.PREMIUM if UiAnim.profile == UiAnim.Profile.CASUAL else UiAnim.Profile.CASUAL
		refresh(profile, reduced))
	reduced.pressed.connect(func():
		UiAnim.motion_scale = 1.0 if UiAnim.motion_scale == 0.0 else 0.0
		refresh(profile, reduced))
	refresh(profile, reduced)


static func refresh(profile: Button, reduced: Button) -> void:
	profile.text = "Motion: Casual" if UiAnim.profile == UiAnim.Profile.CASUAL else "Motion: Premium"
	reduced.text = "Reduce motion: On" if UiAnim.motion_scale == 0.0 else "Reduce motion: Off"
