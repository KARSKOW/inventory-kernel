@abstract
extends Control

class_name InventoryDescribes

@export var rich_text_label_ref: RichTextLabel
@export var item_name_ref: Label

var write_item_data: GridItemData:
	set(value):
		write_item_data = value
		if write_item_data != null:
			write_describes()
			return
		clean_describes()

func write_describes():
	rich_text_label_ref.text = write_item_data.describes
	item_name_ref.text = write_item_data.item_name
	
func clean_describes():
	rich_text_label_ref.text = ""
	item_name_ref.text = ""
