@tool
extends EditorPlugin
## v5.58: Android dışa aktarımına AtesHattiOdeme.aar ve Google Play Billing kitaplığını ekler.

var _ihrac: OdemeIhrac


func _enter_tree() -> void:
	_ihrac = OdemeIhrac.new()
	add_export_plugin(_ihrac)


func _exit_tree() -> void:
	remove_export_plugin(_ihrac)
	_ihrac = null


class OdemeIhrac extends EditorExportPlugin:
	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(["AtesHattiOdeme/bin/AtesHattiOdeme.aar"])

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(["com.android.billingclient:billing:9.1.0"])

	func _get_name() -> String:
		return "AtesHattiOdeme"
