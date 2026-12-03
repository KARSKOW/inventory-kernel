@tool
extends EditorPlugin

const inventory_tools = preload("uid://crladll77hhap")

const set_plugin_settings := {
	"inventory-kernel/mouse_grab_action": {
		"value": 1,
		"type": TYPE_INT,
		"hint": PROPERTY_HINT_ENUM,
		"hint_string": "Drag,Take",

	},
	# 项目设置中只保存场景路径，避免把 PackedScene/Resource 写入 project.godot。
	# Godot 解析 project.godot 时场景加载器尚未注册，保存资源对象会导致整个项目无法启动。
	"inventory-kernel/describes_example": {
		"value": "",
		"type": TYPE_STRING,
		"hint": PROPERTY_HINT_FILE,
		"hint_string": "*.tscn"
	},
	
	"inventory-kernel/item_example": {
		"value": "",
		"type": TYPE_STRING,
		"hint": PROPERTY_HINT_FILE,
		"hint_string": "*.tscn"
	}
}

const set_plugin_input := [
	"interface_grab_and_drop_item",
	"interface_grabbing_cancel_item",
	"interface_grabbing_half_item",
	"interface_grabbing_rotated_item",
	"interface_item_options",
]


var driver_theme: Control


func _enter_tree() -> void:
	driver_theme = inventory_tools.instantiate()
	driver_theme.name = "InventoryKernelScreen"
	driver_theme.size_flags_vertical = Control.SIZE_EXPAND_FILL
	driver_theme.hide()
	
	
	EditorInterface.get_editor_main_screen().add_child(driver_theme)

	# 默认值统一由 _init_settings() 按各设置的 value 写入。
	# 不要在这里给所有设置写输入事件字典，否则字符串/整数类型会被污染。

	_init_settings()
	_init_input_actions()


func _exit_tree() -> void:
	if is_instance_valid(driver_theme):
		driver_theme.queue_free()
		driver_theme = null


func _enable_plugin() -> void:
	ProjectSettings.save()


func _disable_plugin() -> void:
	
	_clear_settings()
	ProjectSettings.save()


func _clear_settings():
	for key in set_plugin_settings:
		ProjectSettings.clear(key)
	# 输入动作只增不删：保留用户在输入映射中绑定的键位。



func _init_settings() -> void:
	for key in set_plugin_settings:
		var data: Dictionary = set_plugin_settings[key]
		# 不覆盖用户已经保存过的值
		if not ProjectSettings.has_setting(key):
			ProjectSettings.set_setting(key, data["value"])
		
		# 注册“重置”按钮恢复到的默认值。
		# 不调用时 initial 为 null，点重置会把自定义设置整个删除。
		ProjectSettings.set_initial_value(key, data["value"])
		
		ProjectSettings.add_property_info({
			"name": key,
			"type": data["type"],
			"hint": data["hint"],
			"hint_string": data["hint_string"],
		})


func _init_input_actions() -> void:
	var added := false
	for action_name: String in set_plugin_input:
		var key: String = "input/" + action_name
		# 已存在就跳过，绝不覆盖用户已经绑定的键位。
		if ProjectSettings.has_setting(key):
			continue
		
		# 只创建空动作，按键由用户在 项目设置 > 输入映射 中自行绑定。
		# 就地构造字典，避免多个动作共享同一个 Dictionary 引用。
		ProjectSettings.set_setting(key, {
			"deadzone": 0.2,
			"events": [],
		})
		ProjectSettings.add_property_info({
			"name": key,
			"type": TYPE_DICTIONARY,
		})
		added = true
	
	# 只有确实新增动作时才保存并刷新 InputMap。
	# 无条件 load_from_project_settings() 会把别处动态注册的动作一起清掉。
	if added:
		ProjectSettings.save()
		InputMap.load_from_project_settings()


func _make_visible(visible: bool) -> void:
	if is_instance_valid(driver_theme):
		driver_theme.visible = visible
		if visible:
			var data_creater := driver_theme.get_node_or_null("theme/TabContainer/ItemData")
			if data_creater != null and data_creater.has_method("refresh_resource_selecter"):
				data_creater.refresh_resource_selecter()


func _has_main_screen() -> bool:
	return true


func _get_plugin_name() -> String:
	return "Inventory-Kernel"


func _get_plugin_icon() -> Texture2D:
	return EditorInterface.get_editor_theme().get_icon("Grid", "EditorIcons")
