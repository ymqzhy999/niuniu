extends RefCounted
## 轻量状态机：只负责合法状态切换和当前值，不碰 UI、不碰动画。
## 主控通过 state 属性委托给它，后续可以逐步把 match state 拆成各状态模块。

enum State { IDLE, WALK, DRAG, FALL, SLEEP, HAPPY }

var current_state: int = State.IDLE

func change_state(next: int) -> bool:
	if current_state == next:
		return false
	current_state = next
	return true

func is_busy() -> bool:
	return current_state in [State.DRAG, State.FALL, State.SLEEP]
