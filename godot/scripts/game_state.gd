extends Node

## Tiny cross-scene state: which stage the player is in. It survives the scene
## reload that "المرحلة التالية" does on the victory screen, and it comes back
## from the save on launch, so closing the game does not drop him back to the
## first stage.

const STAGE_COUNT := 3

var stage := 1

## When the shelf sends the player into the arena for a chapter, the battle
## clears that chapter on victory. Empty when the arena was opened on its own.
var chapter_nid := ""
var chapter_num := 0
var chapter_total := 0

func _ready() -> void:
	stage = _saved_stage()

func _saved_stage() -> int:
	# the same file the victory screen pays into; a bad or missing file means
	# he starts at the first stage as before
	for p in ["user://save.json", "user://save.json.bak"]:
		var f := FileAccess.open(p, FileAccess.READ)
		if f == null:
			continue
		var parsed = JSON.parse_string(f.get_as_text())
		f.close()
		if typeof(parsed) == TYPE_DICTIONARY and parsed.has("battle_stage"):
			return clampi(int(parsed["battle_stage"]), 1, STAGE_COUNT)
	return 1
