@tool
@abstract
extends Control

class_name InventoryInterfaceTemplate

const INTERFACE_CURSOR_ENTERED := &"plugin_interface_cursor_entered"


func init_interface() -> void:
	mouse_entered.connect(func(): add_to_group(INTERFACE_CURSOR_ENTERED))
	mouse_exited.connect(func(): remove_from_group(INTERFACE_CURSOR_ENTERED))
	
	
