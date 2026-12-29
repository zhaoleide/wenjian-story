extends RefCounted
## Install native motions without mutating the cached GLB library. Both the
## gallery and combat can keep addressing the original clips by name.
const CLIPS = [
	"Cut",
	"Return",
	"Cleave",
	"Thrust",
	"Sweep",
	"Raise",
	"Dodge",
	"Ward",
	"Vermilion",
	"Frost",
	"Starfall",
	"Thunderbolt",
	"Relay",
	"Flash",
	"Storm",
	"Judgment"
]


static func bind(player: AnimationPlayer, source: AnimationPlayer):
	var edition = AnimationLibrary.new()
	for title in player.get_animation_list():
		if title not in CLIPS:
			edition.add_animation(title, player.get_animation(title))
	for title in CLIPS:
		edition.add_animation(title, source.get_animation("Forms_" + title))
	player.remove_animation_library("")
	player.add_animation_library("", edition)
