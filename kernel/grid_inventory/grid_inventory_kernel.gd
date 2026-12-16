@tool
@abstract
extends Control

class_name GridInventoryKernel

signal inventory_overflow_item(overflow_data: Array)
signal inventory_placed_failed()
signal is_inventory_change(item: Node)

const PLUGIN_KERNEL_INVENTORY_GROUP_REF = "kernel_inventory_group_ref"



@export var map_index: Vector2i = Vector2i(1, 1):
	set(value):
		map_index = value
		_update_cells_panel()
		
#@export var map_choosing_texture: Texture2D
@export var map_choosing_color: Color
		
@export var item_library: InventoryItemLibrary

@export_group("Cell setting")
@export var cell_size: int = 64:
	set(value):
		cell_size = value
		_update_cells_panel()
		
@export var cell_texture: Texture2D:
	set(value):
		cell_texture = value
		queue_redraw()

@export var preview: InventoryInterface

var cells_occupy_data = []


var cells_non_occupy_list = {}

var get_cursor_item: GridTemplateItem

var item_package: PackedScene

var _last_preview_frame: bool

func _enter_tree() -> void:
	add_to_group(PLUGIN_KERNEL_INVENTORY_GROUP_REF)


func init_kernel() -> void:
	child_entered_tree.connect(_on_item_entered_tree)
	child_exiting_tree.connect(_on_item_exited_tree)
	
	visibility_changed
	
	mouse_exited.connect(func(): queue_redraw())
	
	
	var get_package_path := String(ProjectSettings.get_setting("inventory-kernel/item_example", ""))
	if not get_package_path.is_empty():
		item_package = load(get_package_path) as PackedScene
	
	if item_package == null:
		breakpoint
		
func _draw() -> void:
	if cell_texture:
		draw_texture_rect(
			cell_texture,
			Rect2(Vector2.ZERO, size),
			true
		)
	if Engine.is_editor_hint():
		return
	if preview == null or preview.grabbing_item == null:
		return

	var get_item_size = preview.grabbing_item.item_database.get_item_size(preview.grabbing_item.is_rotated)
	_update_can_place_area(get_local_mouse_position(), get_item_size)



func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return

	var preview_frame: bool = preview != null and preview.grabbing_item != null

	if preview_frame or _last_preview_frame:
		queue_redraw()

	_last_preview_frame = preview_frame



func create_grid_item(item_name: String, set_quantity: int, write_cache: Dictionary = {}):
	var item_data: GridItemData = item_library.get_library_item(item_name)
	if item_data == null:
		print_rich("[color=red] [ERROR][/color]", " Can't found this item: ", item_name)
		inventory_overflow_item.emit([item_name, set_quantity])
		return


	var size_normal: Vector2i = item_data.item_size
	var size_rotated := Vector2i(item_data.item_size.y, item_data.item_size.x)
	var top_left = scan_can_place_cells(size_normal)
	var top_left_rotated = scan_can_place_cells(size_rotated)


	match _add_item_rules(top_left, top_left_rotated, set_quantity, item_data):
		0:
			print_rich("[color=yellow] [Kernel] [/color]", "[b] No area can place this item.[/b] this item: { ", item_data.item_name, " ", set_quantity, " } will [b][u]NOT[/u][/b] be generated. ")
	
		1:
			var set_top_left = Vector2(top_left) * cell_size
			_add_item_to_grid(set_top_left, set_quantity, item_data, false, write_cache)
		2:
			var set_top_left_rotate = Vector2(top_left_rotated) * cell_size
			_add_item_to_grid(set_top_left_rotate, set_quantity, item_data, true, write_cache)



func create_grid_item_for_resource(item_data: GridItemData, set_quantity: int, write_cache: Dictionary = {}):
	var size_normal: Vector2i = item_data.item_size
	var size_rotated := Vector2i(item_data.item_size.y, item_data.item_size.x)
	var top_left = scan_can_place_cells(size_normal)
	var top_left_rotated = scan_can_place_cells(size_rotated)
	
	match _add_item_rules(top_left, top_left_rotated, set_quantity, item_data):
		0:
			print_rich("[color=yellow] [KN-WARNING] [/color]", " [b] No area can place this item. [/b] this object will not be generated. ")
		
		1:
			var set_top_left = Vector2(top_left) * cell_size
			_add_item_to_grid(set_top_left, set_quantity, item_data, false, write_cache)
		2:
			var set_top_left_rotate = Vector2(top_left_rotated) * cell_size
			_add_item_to_grid(set_top_left_rotate, set_quantity, item_data, true, write_cache)
		_:
			print_rich("[color=red] [ERROR-KN] [/color]", " No add item rules can found. ")


# Warning: Experimental.
# Need TEST this function acceptable.
func find_grid_item(item_name: String):
	var found_item = []
	for item: GridTemplateItem in get_children():
		if item.item_database.get_item_name() == item_name:
			found_item.append(item)
	return found_item


# Warning: Experimental.
# Need TEST this function acceptable.
func placed_grid_item(item_object: GridTemplateItem):
	if scan_can_place_cells(item_object.item_database.get_item_size(item_object.is_rotated)) != Vector2i(-1, -1):
		item_object.reparent(self)
		item_object.position = scan_can_place_cells(item_object.item_database.get_item_size(item_object.is_rotated)) * cell_size
		set_cells_occupy(Vector2i(Vector2(item_object.position) / cell_size), item_object.item_database.get_item_size(item_object.is_rotated), item_object)
	else:
		inventory_placed_failed.emit()

# Warning: Experimental.
# Need TEST this function acceptable.
func remove_grid_item(item_object: GridTemplateItem):
	var get_item_size = item_object.item_database.get_item_size(item_object.is_rotated)
	set_cells_occupy(Vector2i(Vector2(item_object.position) / cell_size), get_item_size, null)
	item_object.queue_free()


func get_grid_item(target: Vector2i) -> GridTemplateItem:
	if not is_cells_in_bounds(target, Vector2i.ONE):
		return null

	if cells_occupy_data.is_empty():
		return null

	if target.y >= cells_occupy_data.size():
		return null

	if target.x >= cells_occupy_data[target.y].size():
		return null

	return cells_occupy_data[target.y][target.x]


func create_snapshot() -> Array:
	var save_timeshift = []
	if get_child_count() > 0:
		for item: GridTemplateItem in get_children():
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
			_create_grid_item_base(port_data, port_position, port_quantity, port_is_rotated, port_cache)



func scan_can_place_cells(item_size: Vector2i):
	var get_cells_non_occupy_list = cells_non_occupy_list.keys()
	var lambda = func(a: Vector2i, b: Vector2i): return a.y < b.y if a.y != b.y else a.x < b.x
	get_cells_non_occupy_list.sort_custom(lambda)
	
	for i in get_cells_non_occupy_list:
		if is_cells_in_bounds(i, item_size) and get_cells_occupy(i, item_size) == null:
			return Vector2i(i)
	return Vector2i(-1, -1)



func set_cells_occupy(top_left_vec: Vector2i, item_size: Vector2i, set_occupy: Variant) -> void:
	if cells_occupy_data.is_empty():
		_create_cells_data()
	
	if not is_cells_in_bounds(top_left_vec, item_size):
		return

	for y in range(item_size.y):
		for x in range(item_size.x):
			cells_occupy_data[top_left_vec.y + y][top_left_vec.x + x] = set_occupy
	
	if set_occupy != null:
		_remove_target_cells(top_left_vec)
	else:
		_add_target_cells(top_left_vec)


func get_cells_occupy_map() -> Array:
	var cell_list = []
	for cell_y in range(map_index.y):
		for cell_x in range(map_index.x):
			if cells_occupy_data[cell_y][cell_x] != null:
				cell_list.append(cells_occupy_data[cell_y][cell_x].item_database)
			else:
				cell_list.append(null)
			
	return cell_list


func get_cells_occupy(start_vec: Vector2i, item_size: Vector2i) -> GridTemplateItem:
	assert(is_cells_in_bounds(start_vec, item_size))

	if cells_occupy_data.is_empty():
		return null
		
	for y in range(item_size.y):
		for x in range(item_size.x):
			var occupy_item = cells_occupy_data[start_vec.y + y][start_vec.x + x]
			if occupy_item != null:
				return occupy_item
	return null


func get_mouse_index_position():
	return get_local_mouse_position() / cell_size


func is_cells_in_bounds(start_vec: Vector2i, item_size: Vector2i) -> bool:
	if item_size.x <= 0 or item_size.y <= 0:
		return false

	if start_vec.x < 0 or start_vec.y < 0:
		return false

	if start_vec.x + item_size.x > map_index.x:
		return false

	if start_vec.y + item_size.y > map_index.y:
		return false

	return true

func _add_item_rules(top_left: Vector2i, top_left_rotated: Vector2i, quantity: int, data: GridItemData):
	if top_left == Vector2i(-1, -1):
		if top_left_rotated != Vector2i(-1, -1):
			return 2
			
		inventory_overflow_item.emit([data.item_name, quantity])
		return 0
	
	return 1


func _create_grid_item_base(data: GridItemData, i_position: Vector2, quantity: int, is_rotated: bool, write_cache: Dictionary = {}):
	if data == null:
		return
	var set_top_left = (Vector2(i_position) / cell_size) * cell_size
	_add_item_to_grid(set_top_left, quantity, data, is_rotated, write_cache)



func _add_item_to_grid(i_position: Vector2, quantity: int, i_data: GridItemData, is_rotated: bool = false, write_cache: Dictionary = {}) -> void:
	var inter_item: GridTemplateItem = item_package.instantiate()
	var i_position_index = Vector2(i_position) / cell_size
	
	inter_item.position = i_position
	inter_item.item_cell_size = cell_size

	var layer_data := GridInventoryItemData.new()
	layer_data.data = i_data
	layer_data.quantity = quantity
	layer_data.cache = write_cache
	
	inter_item.item_database = layer_data
	inter_item.item_size = layer_data.get_item_size(is_rotated)
	inter_item.is_rotated = is_rotated
	self.add_child(inter_item)
	inter_item._update_item_size()
	inter_item.mouse_entered_item_rect.connect(_is_mouse_entered_item)
	inter_item.mouse_exited_item_rect.connect(_is_mouse_exited_item)
	set_cells_occupy(Vector2i(i_position_index), inter_item.item_size, inter_item)

				 # ===== COMPUTE CELLS RECT ===== #

func _compute_top_left(mouse_px: Vector2, grab_offset: Vector2) -> Vector2i:
	var virtual_top_left = mouse_px + grab_offset
	var math_grid_index = virtual_top_left / cell_size
	return Vector2i(round(math_grid_index.x), round(math_grid_index.y))



func _create_cells_data() -> void:
	cells_occupy_data.clear()
	for y in range(map_index.y):
		var create_line = []
		create_line.resize(map_index.x)
		create_line.fill(null)
		cells_occupy_data.append(create_line)
	

func _create_cells_empty_list() -> void:
	for point_y in range(map_index.y):
		for point_x in range(map_index.x):
			if not cells_occupy_data[point_y][point_x]:
				cells_non_occupy_list[Vector2i(point_x, point_y)] = Vector2i(point_x, point_y)

func _remove_target_cells(target_vec: Vector2i) -> void:
	cells_non_occupy_list.erase(target_vec)
	
func _add_target_cells(target_vec: Vector2i) -> void:
	cells_non_occupy_list[target_vec] = target_vec



						# ===== PREVIEW ===== #

func _update_cells_panel() -> void:
	
	custom_minimum_size = Vector2(map_index) * cell_size
	size = Vector2(map_index) * cell_size
	
	if not resized.is_connected(queue_redraw):
		resized.connect(queue_redraw)
	queue_redraw()


func _update_can_place_area(mouse_px: Vector2, chooise_size: Vector2i) -> void:
	var top_left_index = _compute_top_left(mouse_px, preview.grab_offset)
	
	if not is_cells_in_bounds(top_left_index, chooise_size):
		return

	if get_cells_occupy(top_left_index, chooise_size) != null:
		return
	
	draw_rect(Rect2(Vector2(top_left_index) * cell_size, Vector2(chooise_size) * cell_size), map_choosing_color)


func _dev_update_index() -> void:
	_update_cells_panel()

func _on_resized() -> void:
	_update_cells_panel()

func _is_mouse_entered_item(rect):
	get_cursor_item = rect
	
func _is_mouse_exited_item():
	get_cursor_item = null
	
func _on_item_entered_tree(node):
	is_inventory_change.emit(node)
	
func _on_item_exited_tree(node):
	is_inventory_change.emit(node)
	
func _is_inventory_visibility_change():
	if self.visible == true:
		add_to_group(InventoryInterface.INTERFACE_INVENTORY_VISIBILITY)
		return
	remove_from_group(InventoryInterface.INTERFACE_INVENTORY_VISIBILITY)
