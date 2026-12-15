@tool
extends TabBar

@onready var candidate_item_list: VBoxContainer = $VBoxContainer/ScrollContainer/VBoxContainer
@onready var editor_file_dialog: EditorFileDialog = $"../../../ItemDBFileDialog"
@onready var itemdb_res: EditorResourcePicker = $VBoxContainer/itemdb_res

@onready var create_db_button: Button = $VBoxContainer/HBoxContainer/create_db
@onready var rebuild_db_button: Button = $VBoxContainer/HBoxContainer/rebuild_db
@onready var join_item_button: Button = $VBoxContainer/HBoxContainer/join_item

const UI_CANDIDATE_ITEM = preload("uid://de1hijm6rdeev")

var file_path: String = "":
	set(value):
		file_path = value

var selected_resource: InventoryItemLibrary:
	set(value):
		selected_resource = value
		_set_itemdb()

func _ready() -> void:
	if not editor_file_dialog.file_selected.is_connected(_on_editor_file_selected):
		editor_file_dialog.file_selected.connect(_on_editor_file_selected)
	_set_itemdb()
	join_item_button.visible = false

func _set_itemdb():
	if selected_resource == null:
		create_db_button.visible = true
		rebuild_db_button.visible = false
		return
	create_db_button.visible = false
	rebuild_db_button.visible = true
	join_item_button.visible = true

func _read_candidate_list():
	_clean_candidate_list()
	if selected_resource == null:
		return

	for i in selected_resource.item_library.values():
		var set_candidate_item = UI_CANDIDATE_ITEM.instantiate()
		candidate_item_list.add_child(set_candidate_item)
		set_candidate_item.selected_resource = i
			
func _clean_candidate_list():
	for i in candidate_item_list.get_children():
		candidate_item_list.remove_child(i)
		i.queue_free()

func _build_library_from_candidates() -> Dictionary:
	var library: Dictionary = {}

	for i in candidate_item_list.get_children():
		var item_resource: BaseItemData = i.selected_resource as BaseItemData
		if item_resource == null:
			i.is_mark_skip = true
			printt("[item-db]", "No valid resource.", "[ SKIP ]")
			continue

		var item_name: String = item_resource.item_name

		library[item_name] = item_resource
		printt("[item-db]", item_name)

	return library

func _create_new_file() -> Error:
	if file_path.is_empty():
		push_error("[creating-db] No save path selected.")
		return ERR_UNCONFIGURED

	var library := _build_library_from_candidates()

	var create_db = InventoryItemLibrary.new()
	create_db.item_library = library

	var save_db := ResourceSaver.save(create_db, file_path)
	if save_db != OK:
		push_error("[creating-db] Failed to save '%s': %s (%d)" % [file_path, error_string(save_db), save_db])
		return save_db
		
	EditorInterface.get_resource_filesystem().scan()
	print("[done]")
	return OK
	
func _overwrite_file() -> Error:
	if selected_resource == null:
		push_error("[rebuild-db] No ItemDB selected.")
		return ERR_UNCONFIGURED

	var path := selected_resource.resource_path
	if path.is_empty():
		path = file_path

	if path.is_empty():
		push_error("[rebuild-db] No save path selected.")
		return ERR_UNCONFIGURED

	var new_library := _build_library_from_candidates()
	if new_library.is_empty():
		push_error("[rebuild-db] No valid item resource. Overwrite aborted to avoid clearing the ItemDB.")
		return ERR_INVALID_DATA

	var old_library: Dictionary = selected_resource.item_library
	selected_resource.item_library = new_library

	var save_db := ResourceSaver.save(selected_resource, path)
	if save_db != OK:
		selected_resource.item_library = old_library
		push_error("[rebuild-db] Failed to save '%s': %s (%d)" % [path, error_string(save_db), save_db])
		return save_db

	_read_candidate_list()
	EditorInterface.get_resource_filesystem().scan()
	print("[done]")
	return OK


func _on_create_db_pressed() -> void:
	editor_file_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	editor_file_dialog.popup_file_dialog()
	

func _on_rebuild_db_pressed() -> void:
	_overwrite_file()
	

func _on_join_item_pressed() -> void:
	var set_candidate_item = UI_CANDIDATE_ITEM.instantiate()
	candidate_item_list.add_child(set_candidate_item)

func _on_editor_file_selected(path: String) -> void:
	file_path = path

	var create_result := _create_new_file()
	if create_result != OK:
		return

	var created_resource := load(path)
	if created_resource == null:
		push_error("[creating-db] Failed to load '%s'." % path)
		return

	itemdb_res.edited_resource = created_resource
	selected_resource = created_resource
	printt("[creating-db]", "Saved:", file_path)


func _on_itemdb_resource_selected(resource: Resource) -> void:
	if resource == null:
		join_item_button.visible = false
		selected_resource = null
		_clean_candidate_list()
		return
	selected_resource = resource
	_read_candidate_list()
