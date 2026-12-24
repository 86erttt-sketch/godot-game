class_name Session
extends RefCounted

enum State { BOOT, MAIN_MENU, LOADING, PLAYING, PAUSED }
enum Layer { SILENCE, MEMORY, NOWHERE }
const DISTRICT := "SEVERNY_17_TEST_DISTRICT"
const VERSION := "0.1.3"
const TRANSITIONS := {
	State.BOOT: [State.MAIN_MENU],
	State.MAIN_MENU: [State.LOADING],
	State.LOADING: [State.PLAYING, State.MAIN_MENU],
	State.PLAYING: [State.PAUSED],
	State.PAUSED: [State.LOADING, State.MAIN_MENU, State.PLAYING]
}

signal changed(state: State)
var state := State.BOOT
var layer := Layer.SILENCE

func enter(next: State) -> bool:
	if next not in TRANSITIONS[state]:
		return false
	state = next
	print("[NBZ] ", State.keys()[state])
	changed.emit(state)
	return true
