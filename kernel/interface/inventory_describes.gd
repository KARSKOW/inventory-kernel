@abstract
extends Control

class_name InventoryDescribes

@export var rich_text_label_ref: RichTextLabel

var write_data: GridItemData:
	set(value):
		write_data = value
		if write_data != null:
			write_describes()
			return
		clean_describes()
		
func write_describes():
	rich_text_label_ref.text = write_data.describes
	
func clean_describes():
	rich_text_label_ref.text = ""
