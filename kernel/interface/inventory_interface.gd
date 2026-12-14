@tool
extends Control
class_name InventoryInterface

signal is_item_out_of_bounds(get_grabbing_item)


const INTERFACE_INVENTORY_VISIBILITY := &"plugin_interface_inventory_visibility"

var is_grabbing: bool

var get_inventory_gui: GridInventoryMap:
	set(value):
		get_inventory_gui = value


var inventory_gui_input: InputEvent

var cancel_target_inventory: GridInventoryMap
var cancel_rotated: bool
var cancel_source_item: GridTemplateItem

var grabbing_item: GridTemplateItem:
	set(value):
		grabbing_item = value
		is_grabbing = grabbing_item != null

var grab_offset: Vector2
var grab_before_position: Vector2i = Vector2i(-1, -1)


var grab_session: GrabSession

var get_inventory_cursor_position: Vector2i
var get_describe_ref: InventoryDescribesExample


var slot_ref: InventorySlot

@export var set_describe_position_offset: Vector2

func _init() -> void:
	grab_session = GrabSession.new(self)

func _ready() -> void:
	if not Engine.is_editor_hint():
		
		mouse_cursor_to_inventory()
		connect_gui_input()
		
		var load_describes_node = load(ProjectSettings.get_setting("inventory-kernel/describes_example")).instantiate()
		add_child(load_describes_node)
		load_describes_node.visible = false
		get_describe_ref = load_describes_node

func _gui_grab_input(event: InputEvent) -> void:

	if _input_event_trigger(event, "interface_grab_and_drop_item"):
		if is_grabbing and slot_ref != null:
			grab_session.drop_item()
			return

		if is_grabbing:
			grab_session.drop_item()
			return

		grab_session.grab_item()
		
	# Warning: Experimental.
	# Need TEST this function acceptable.
	if _input_event_trigger(event, "interface_item_options"):
		mouse_cursor_open_options()
		
func _input(event: InputEvent) -> void:
	
	mouse_cursor_to_slot()
	
	if _input_event_trigger(event, "interface_grabbing_cancel_item"):
		grab_session.grabbing_cancel()
		
	if _input_event_trigger(event, "interface_grabbing_half_item"):
		grab_session.grab_half_item()
		
	if _input_event_trigger(event, "interface_grabbing_rotated_item"):
		grab_session.grab_rotated_item()

	if get_inventory_gui != null and grabbing_item == null:
		get_inventory_cursor_position = get_inventory_gui.get_local_mouse_position() / get_inventory_gui.cell_size
		if get_inventory_gui.get_grid_item(get_inventory_cursor_position) != null:
			get_describe_ref.position = get_inventory_gui.get_global_mouse_position() + set_describe_position_offset
			get_describe_ref.write_item_data = get_inventory_gui.get_grid_item(get_inventory_cursor_position).item_database.data
			get_describe_ref.use_describes(get_inventory_gui.get_grid_item(get_inventory_cursor_position))
		else:
			get_describe_ref.write_item_data = null
			get_describe_ref.clean_describes()
	else:
		get_describe_ref.write_item_data = null
		get_describe_ref.clean_describes()
		get_inventory_cursor_position = Vector2i(-1, -1)
		


func _process(_delta: float) -> void:
	if grabbing_item == null:
		return

	grabbing_item.global_position = grabbing_item.get_global_mouse_position() + grab_offset
	
func _input_event_trigger(event: InputEvent, input_name: String) -> bool:
	if event.is_action_pressed(input_name):
		return true
	return false

func mouse_cursor_open_options():
	var mouse_grid_pos = Vector2i(get_inventory_gui.get_local_mouse_position() / get_inventory_gui.cell_size)
	if grabbing_item == null and get_inventory_gui.get_grid_item(mouse_grid_pos) != null:
		print("open item options")


func mouse_cursor_to_inventory():
	var get_inventory_gui = get_tree().get_nodes_in_group(GridInventoryKernel.PLUGIN_KERNEL_INVENTORY_GROUP_REF)
	for inventory: GridInventoryMap in get_inventory_gui:
		inventory.preview = self

		var on_enter = signal_inventory_mouse_entered.bind(inventory)
		if not inventory.mouse_entered.is_connected(on_enter):
			inventory.mouse_entered.connect(on_enter)

		var on_exit = signal_inventory_mouse_exited.bind(inventory)
		if not inventory.mouse_exited.is_connected(on_exit):
			inventory.mouse_exited.connect(on_exit)
			
func mouse_cursor_to_slot():
	slot_ref = get_tree().get_first_node_in_group(InventoryInterfaceTemplate.INTERFACE_CURSOR_ENTERED)


func connect_gui_input():
	var inventory_gui = get_tree().get_nodes_in_group(GridInventoryKernel.PLUGIN_KERNEL_INVENTORY_GROUP_REF)
	var slot_gui = get_tree().get_nodes_in_group(InventorySlot.PLUGIN_INTERFACE_SLOT_REF)
	
	for i: GridInventoryMap in inventory_gui:
		i.gui_input.connect(_gui_grab_input)
		
	for i: InventorySlot in slot_gui:
		i.gui_input.connect(_gui_grab_input)

func create_grabbing_item(item: GridTemplateItem):
	add_child(item)

func signal_inventory_mouse_entered(inventory):
	get_inventory_gui = inventory

func signal_inventory_mouse_exited(inventory):
	if get_inventory_gui == inventory:
		get_inventory_gui = null
