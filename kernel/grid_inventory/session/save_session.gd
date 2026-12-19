extends RefCounted

class_name _SaveSession

var kernel_ref: GridInventoryKernel

func _init(get_kernel: GridInventoryKernel) -> void:
	kernel_ref = get_kernel

func create_snapshot() -> Array:
	var save_timeshift = []
	if kernel_ref.get_child_count() > 0:
		for item: GridTemplateItem in kernel_ref.get_children():
			if item.item_database == null:
				continue
			var create_config = {}
			create_config["data"] = item.item_database.data
			create_config["quantity"] = item.item_database.quantity
			create_config["position"] = item.position
			create_config["is_rotated"] = item.is_rotated
			create_config["cache_storage"] = item.item_database.cache
			save_timeshift.append(create_config)

	return save_timeshift



func read_snapshot(read_resource: Array) -> void:
	if not read_resource.is_empty():
		for sav_config in read_resource:
			var port_data: GridItemData = sav_config.get("data")
			var port_quantity = sav_config.get("quantity")
			var port_position = sav_config.get("position")
			var port_is_rotated = sav_config.get("is_rotated")
			var port_cache = sav_config.get("cache_storage")
			
			if port_data == null:
				continue
			if port_cache == null:
				continue
			kernel_ref._create_grid_item_base(port_data, port_position, port_quantity, port_is_rotated, port_cache)
