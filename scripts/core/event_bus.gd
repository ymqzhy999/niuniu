extends Node
## 全局事件总线：底层只发信号，UI/主控监听后决定怎么表现。
## 不在这里存业务状态，避免变成第二个 main.gd。

signal pet_state_changed(old_state: int, new_state: int)
signal pet_affinity_changed(value: int)
signal show_bubble(text: String, duration: float)

signal ai_response_received(action: String, args: Dictionary)
signal ai_request_failed(error_msg: String)
signal tool_call_requested(tool_name: String, params: Dictionary)
signal trigger_ai_request(prompt: String)

signal chat_message_added(role: String, content: String)
signal chat_typing_status(is_typing: bool)
signal passthrough_dirty()
signal data_dir_ready(path: String)
