@tool
extends HBoxContainer

@onready var label: Label = $Label
@onready var resource_picker: EditorResourcePicker = $EditorResourcePicker

var get_resource_texture: Texture2D

func set_variant_property(texture: Texture2D) -> void:
	get_resource_texture = texture
	resource_picker.edited_resource = texture

func get_variant_property() -> Texture2D:
	return get_resource_texture

func set_variant_text(variant_name: String) -> void:
	label.text = variant_name
	

func get_variant_text() -> String:
	return label.text


func _on_editor_resource_changed(resource: Resource) -> void:
	get_resource_texture = resource as Texture2D
