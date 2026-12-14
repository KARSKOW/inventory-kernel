@abstract
extends Control

class_name InventoryDescribesExample

@export var rich_text_label_ref: RichTextLabel
@export var texture_ref: TextureRect
@export var item_name_ref: Label

@export var showup_sec: float

var write_item_data: GridItemData

var _time_: Timer
var _get_object_

func init_describes():
	var create_timer = Timer.new()
	_time_ = create_timer
	add_child(create_timer)
	create_timer.timeout.connect(_show_describes)
	print("init describes ready.")

func use_describes(status = null):
	if status == null:
		return
	if _get_object_ != status:
		visible = false
	_time_.start(showup_sec)
	_get_object_ = status

func _show_describes():
	if write_item_data == null:
		return
	visible = true
	rich_text_label_ref.text = write_item_data.describes
	item_name_ref.text = write_item_data.item_name
	texture_ref.texture = write_item_data.item_image
	
func clean_describes():
	visible = false
	rich_text_label_ref.text = ""
	item_name_ref.text = ""
	texture_ref.texture = null
