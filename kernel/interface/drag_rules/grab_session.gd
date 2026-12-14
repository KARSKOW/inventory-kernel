extends RefCounted
class_name GrabSession

var interface: InventoryInterface

func _init(target) -> void:
	interface = target

func grab_item() -> void:

	
	# from slot grab
	var slot: InventorySlot = interface.slot_ref
	if slot != null and slot.equiped_item_data != null:
		var item := slot.ref_item
		item.reparent(interface)
		item.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
		interface.grabbing_item = item
		interface.grab_offset = -Vector2(interface.grabbing_item.item_size) * interface.grabbing_item.item_cell_size * 0.5
		return
	
	
	# from grid-inventory grab
	if interface.is_grabbing or interface.get_inventory_gui == null:
		return
	
	var mouse_grid_pos = Vector2i(interface.get_inventory_gui.get_local_mouse_position() / interface.get_inventory_gui.cell_size)
	var map_item = interface.get_inventory_gui.get_grid_item(mouse_grid_pos)

	if map_item == null:
		return
		
	var get_item_pos_index = map_item.position / map_item.item_cell_size
	var item_size_index = map_item.item_database.get_item_size(map_item.is_rotated)
	
	interface.grabbing_item = map_item
	interface.cancel_target_inventory = interface.get_inventory_gui
	interface.cancel_rotated = interface.grabbing_item.is_rotated
	interface.grab_before_position = Vector2i(interface.grabbing_item.position / interface.get_inventory_gui.cell_size)
	interface.get_inventory_gui.set_cells_occupy(get_item_pos_index, item_size_index, null)
	interface.grabbing_item.reparent(interface)
	interface.grabbing_item.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	interface.grab_offset = interface.grabbing_item.global_position - interface.grabbing_item.get_global_mouse_position()

func drop_item() -> void:
	if not interface.is_grabbing:
		return

	var slot = interface.slot_ref
	if slot != null and slot.equiped_item_data == null:
		if slot.type != interface.grabbing_item.item_database.get_item_type():
			return
	
		interface.grabbing_item.reparent(slot)
		interface.grabbing_item.position = (slot.size - interface.grabbing_item.size) * 0.5
		interface.grabbing_item.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_ENABLED
		
		interface.cancel_target_inventory = null
		interface.cancel_source_item = null
		interface.grab_before_position = Vector2i(-1, -1)
		interface.grabbing_item = null
		print("transfer slot")
		return

	var computed_top_left = _get_computed_top_left()
	if computed_top_left == Vector2i(-1, -1):
		interface.is_item_out_of_bounds.emit(interface.grabbing_item)
		return
	
	var get_grab_item = interface.grabbing_item.item_database

	var cells_item = interface.get_inventory_gui.get_cells_occupy(computed_top_left, get_grab_item.get_item_size(interface.grabbing_item.is_rotated))
	if cells_item != null:
		grabbing_merge(cells_item)
		return
		
	var item_size = interface.grabbing_item.item_size

	interface.grabbing_item.reparent(interface.get_inventory_gui)
	interface.grabbing_item.position = Vector2(computed_top_left) * interface.get_inventory_gui.cell_size
	interface.grabbing_item.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_ENABLED

	interface.get_inventory_gui.set_cells_occupy(computed_top_left, get_grab_item.get_item_size(interface.grabbing_item.is_rotated), interface.grabbing_item)
	interface.cancel_target_inventory = null
	interface.cancel_source_item = null
	interface.grab_before_position = Vector2i(-1, -1)
	interface.grabbing_item = null

func grabbing_merge(get_source_item: GridTemplateItem):
	
	if not interface.is_grabbing:
		return

	if get_source_item == null and interface.get_inventory_gui == null:
		return

	var source_data = get_source_item.item_database
	var get_grab_data = interface.grabbing_item.item_database
	if source_data.get_item_name() != get_grab_data.get_item_name():
		return

	var space: int = source_data.get_stack_size() - source_data.quantity
	if space <= 0:
		return

	var move_qty: int = mini(space, get_grab_data.quantity)
	source_data.quantity += move_qty
	get_grab_data.quantity -= move_qty
	get_source_item.update_item_viewport()

	if get_grab_data.quantity <= 0:
		interface.grabbing_item.queue_free()
		interface.grabbing_item = null
		interface.cancel_source_item = null
		interface.cancel_target_inventory = null
		interface.grab_before_position = Vector2i(-1, -1)
	else:
		interface.grabbing_item.update_item_viewport()
		
func grabbing_cancel():
	if interface.grabbing_item == null:
		return
		
	if interface.cancel_source_item != null:
		interface.cancel_source_item.item_database.quantity += interface.grabbing_item.item_database.quantity
		interface.cancel_source_item.update_item_viewport()
		
		interface.grabbing_item.queue_free()
		interface.grabbing_item = null
		
		interface.cancel_source_item = null
		return
		
	var get_item_size = interface.grabbing_item.item_database.get_item_size(interface.cancel_rotated)
	interface.grabbing_item.reparent(interface.cancel_target_inventory)
	interface.grabbing_item.position = Vector2(interface.grab_before_position) * interface.cancel_target_inventory.cell_size
	interface.grabbing_item.is_rotated = interface.cancel_rotated
	print("item cancel <-")
	interface.cancel_target_inventory.set_cells_occupy(interface.grab_before_position, get_item_size, interface.grabbing_item)
	interface.cancel_target_inventory = null
	interface.cancel_rotated = false
	
	interface.grab_before_position = Vector2i(-1, -1)
	
	interface.grabbing_item = null

func grab_half_item():
	if interface.get_inventory_gui == null and interface.grabbing_item != null:
		return

	var get_inventory_map = interface.get_inventory_gui
	var mouse_grid_pos = Vector2i(get_inventory_map.get_local_mouse_position() / get_inventory_map.cell_size)
	var get_source_item: GridTemplateItem = get_inventory_map.get_grid_item(mouse_grid_pos)
	if get_source_item == null or get_source_item.item_database.quantity <= 1:
		return

	var get_source_half = get_inventory_map._drag_half_item(get_source_item)
	if get_source_half <= 0:
		return

	var create_new_item: GridTemplateItem = get_inventory_map.item_package.instantiate()
	var create_new_data := GridInventoryItemData.new()
	create_new_data.data = get_source_item.item_database.data
	create_new_data.cache = get_source_item.item_database.cache.duplicate()
	create_new_data.quantity = get_source_half
	
	create_new_item.item_database = create_new_data
	create_new_item.item_cell_size = get_inventory_map.cell_size
	create_new_item.item_size = get_source_item.item_size
	create_new_item.is_rotated = get_source_item.is_rotated

	create_new_item._update_item_size()
	create_new_item.update_item_viewport()
	get_source_item.update_item_viewport()

	create_new_item.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	interface.grab_offset = -Vector2(create_new_item.item_size) * create_new_item.item_cell_size * 0.5
	create_new_item.global_position = create_new_item.get_global_mouse_position() + interface.grab_offset

	interface.grabbing_item = create_new_item
	interface.cancel_source_item = interface.get_inventory_gui.get_grid_item(mouse_grid_pos)

func grab_rotated_item():
	if interface.grabbing_item == null:
		return

	var get_base_size = interface.grabbing_item.item_database.get_item_size()
	if get_base_size.x == get_base_size.y:
		return

	interface.grabbing_item.is_rotated = not interface.grabbing_item.is_rotated

	interface.grab_offset = -Vector2(interface.grabbing_item.item_size) * interface.grabbing_item.item_cell_size * 0.5

func grab_exchange_item():
	pass

func _get_computed_top_left() -> Vector2i:
	var interface_grabbing_item = interface.grabbing_item
	
	if interface.get_inventory_gui == null or interface_grabbing_item == null:
		return Vector2i(-1, -1)

	var get_inventory_gui = interface.get_inventory_gui
	var get_item_size = interface_grabbing_item.item_database.get_item_size(interface_grabbing_item.is_rotated)
	var get_top_left = get_inventory_gui._compute_top_left(
		get_inventory_gui.get_local_mouse_position(),
		interface.grab_offset
	)

	if not get_inventory_gui.is_cells_in_bounds(get_top_left, get_item_size):
		return Vector2i(-1, -1)

	return get_top_left
