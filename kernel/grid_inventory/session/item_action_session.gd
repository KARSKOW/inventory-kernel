extends RefCounted

class_name _ItemActionSession

var kernel_ref: GridInventoryKernel

func _init(get_kernel: GridInventoryKernel) -> void:
	kernel_ref = get_kernel

func create_grid_item(item_name: String, set_quantity: int, write_cache: Dictionary = {}):
	var item_data: GridItemData = kernel_ref.item_library.get_library_item(item_name)
	if item_data == null:
		print_rich("[color=red] [ERROR][/color]", " Can't found this item: ", item_name)
		kernel_ref.inventory_overflow_item.emit([item_name, set_quantity])
		return


	var size_normal: Vector2i = item_data.item_size
	var size_rotated := Vector2i(item_data.item_size.y, item_data.item_size.x)
	var top_left = kernel_ref.scan_can_place_cells(size_normal)
	var top_left_rotated = kernel_ref.scan_can_place_cells(size_rotated)


	match kernel_ref._add_item_rules(top_left, top_left_rotated, set_quantity, item_data):
		0:
			print_rich("[color=yellow] [Kernel] [/color]", "[b] No area can place this item.[/b] this item: { ", item_data.item_name, " ", set_quantity, " } will [b][u]NOT[/u][/b] be generated. ")
	
		1:
			var set_top_left = Vector2(top_left) * kernel_ref.cell_size
			kernel_ref._add_item_to_grid(set_top_left, set_quantity, item_data, false, write_cache)
		2:
			var set_top_left_rotate = Vector2(top_left_rotated) * kernel_ref.cell_size
			kernel_ref._add_item_to_grid(set_top_left_rotate, set_quantity, item_data, true, write_cache)



func create_grid_item_for_resource(item_data: GridItemData, set_quantity: int, write_cache: Dictionary = {}):
	var size_normal: Vector2i = item_data.item_size
	var size_rotated := Vector2i(item_data.item_size.y, item_data.item_size.x)
	var top_left = kernel_ref.scan_can_place_cells(size_normal)
	var top_left_rotated = kernel_ref.scan_can_place_cells(size_rotated)
	
	match kernel_ref._add_item_rules(top_left, top_left_rotated, set_quantity, item_data):
		0:
			print_rich("[color=yellow] [KN-WARNING] [/color]", " [b] No area can place this item. [/b] this object will not be generated. ")
		
		1:
			var set_top_left = Vector2(top_left) * kernel_ref.cell_size
			kernel_ref._add_item_to_grid(set_top_left, set_quantity, item_data, false, write_cache)
		2:
			var set_top_left_rotate = Vector2(top_left_rotated) * kernel_ref.cell_size
			kernel_ref._add_item_to_grid(set_top_left_rotate, set_quantity, item_data, true, write_cache)
		_:
			print_rich("[color=red] [ERROR-KN] [/color]", " No add item rules can found. ")


# Warning: Experimental.
# Need TEST this function acceptable.
func find_grid_item(item_name: String):
	var found_item = []
	for item: GridTemplateItem in kernel_ref.get_children():
		if item.item_database.get_item_name() == item_name:
			found_item.append(item)
	return found_item


# Warning: Experimental.
# Need TEST this function acceptable.
func placed_grid_item(item_object: GridTemplateItem):
	if kernel_ref.scan_can_place_cells(item_object.item_database.get_item_size(item_object.is_rotated)) != Vector2i(-1, -1):
		item_object.reparent(kernel_ref)
		item_object.position = kernel_ref.scan_can_place_cells(item_object.item_database.get_item_size(item_object.is_rotated)) * kernel_ref.cell_size
		kernel_ref.set_cells_occupy(Vector2i(Vector2(item_object.position) / kernel_ref.cell_size), item_object.item_database.get_item_size(item_object.is_rotated), item_object)
	else:
		kernel_ref.inventory_placed_failed.emit()

# Warning: Experimental.
# Need TEST this function acceptable.
func remove_grid_item(item_object: GridTemplateItem):
	var get_item_size = item_object.item_database.get_item_size(item_object.is_rotated)
	kernel_ref.set_cells_occupy(Vector2i(Vector2(item_object.position) / kernel_ref.cell_size), get_item_size, null)
	item_object.queue_free()
