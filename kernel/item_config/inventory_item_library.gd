extends Resource
class_name InventoryItemLibrary

@export var item_library: Dictionary

func get_library_item(name: String):
	return item_library.get(name)
