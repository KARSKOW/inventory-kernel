extends InventoryInterfaceTemplate
class_name InventorySlot

const PLUGIN_INTERFACE_SLOT_REF = "interface_slot_group_ref"

@export var texture_rect_node: TextureRect

@export var type: StringName

var equiped_item_data: GridInventoryItemData:
	set(value):
		equiped_item_data = value
		_update_equipment_()

var ref_item: GridTemplateItem

func _enter_tree() -> void:
	child_entered_tree.connect(_on_equip_slot)
	child_exiting_tree.connect(_on_unequip_slot)
	add_to_group(PLUGIN_INTERFACE_SLOT_REF)

func _update_equipment_():
	if equiped_item_data == null:
		texture_rect_node.texture = null
		return
	
	if texture_rect_node != null:
		texture_rect_node.texture = equiped_item_data.get_item_image()

# Warning: Experimental.
# Need TEST this function acceptable.
func get_slot_item_data():
	if equiped_item_data == null:
		return null
		
	return equiped_item_data.data


# Warning: Experimental.
# Need TEST this function acceptable.
func set_slot_item_data(new: BaseItemData):
	if equiped_item_data == null:
		return 
	equiped_item_data.data = new


func _on_equip_slot(item_node):
	if item_node is GridTemplateItem:
		equiped_item_data = item_node.item_database
		ref_item = item_node
		item_node.visible = false

func _on_unequip_slot(item_node):
	if item_node is GridTemplateItem:
		equiped_item_data = null
		ref_item = null
		item_node.visible = true
