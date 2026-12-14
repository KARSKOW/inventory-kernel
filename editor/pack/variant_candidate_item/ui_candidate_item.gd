@tool
extends HBoxContainer

@onready var repeat: RichTextLabel = $HBoxContainer2/repeat
@onready var resource_name: RichTextLabel = $HBoxContainer2/name
@onready var texture: TextureRect = $HBoxContainer2/texture
@onready var path: RichTextLabel = $HBoxContainer2/path

@onready var editor_file_dialog: EditorFileDialog = $EditorFileDialog

var selected_resource: Resource:
	set(value):
		selected_resource = value
		var res_as_item = selected_resource as BaseItemData
		resource_name.text = res_as_item.item_name
		texture.texture = res_as_item.item_image
		path.text = res_as_item.get_path()


func _on_remove_item_button_pressed() -> void:
	var parent := get_parent()
	if parent != null:
		parent.remove_child(self)
	queue_free()


func _on_add_pressed() -> void:
	editor_file_dialog.popup_file_dialog()


func _on_editor_file_dialog_file_selected(path: String) -> void:
	selected_resource = load(path)
	print(selected_resource)
