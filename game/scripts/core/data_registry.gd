extends RefCounted
class_name GameDataRegistry
## 数据入口：统一 JSON 读取、schema 检查、稳定 ID 索引和引用验证。

var collections: Dictionary = {}
var errors: Array[String] = []

func load_collection(collection_id: String, path: String, expected_schema: int = 1) -> bool:
	if collection_id.is_empty():
		return _fail("数据集合 ID 不能为空。")
	if not FileAccess.file_exists(path):
		return _fail("数据文件不存在：%s" % path)
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _fail("数据文件无法打开：%s" % path)
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary):
		return _fail("数据根节点必须是对象：%s" % path)
	if int(parsed.get("schema_version", 0)) != expected_schema:
		return _fail("数据版本不匹配：%s" % path)
	var records: Variant = parsed.get("records", null)
	if not (records is Array):
		return _fail("数据文件缺少 records 数组：%s" % path)
	var indexed: Dictionary = {}
	for record_variant in records:
		if not (record_variant is Dictionary):
			return _fail("数据集合包含非对象记录：%s" % collection_id)
		var record: Dictionary = record_variant
		var record_id := str(record.get("id", ""))
		if record_id.is_empty() or indexed.has(record_id):
			return _fail("数据 ID 为空或重复：%s/%s" % [collection_id, record_id])
		indexed[record_id] = record.duplicate(true)
	collections[collection_id] = indexed
	return true

func get_record(collection_id: String, record_id: String) -> Dictionary:
	var collection: Variant = collections.get(collection_id, {})
	if not (collection is Dictionary):
		return {}
	var record: Variant = collection.get(record_id, {})
	return record.duplicate(true) if record is Dictionary else {}

func has_record(collection_id: String, record_id: String) -> bool:
	var collection: Variant = collections.get(collection_id, {})
	return collection is Dictionary and collection.has(record_id)

func validate_reference(from_label: String, target_collection: String, target_id: String) -> bool:
	if has_record(target_collection, target_id):
		return true
	return _fail("无效数据引用：%s -> %s/%s" % [from_label, target_collection, target_id])

func _fail(message: String) -> bool:
	errors.append(message)
	push_error(message)
	return false
