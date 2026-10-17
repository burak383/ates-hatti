## Adds "Proje > Araçlar > Ateş Hattı: bölümleri metinden oluştur".
@tool
extends EditorPlugin

const MENU := "Ateş Hattı: bölümleri metinden oluştur"


func _enter_tree() -> void:
	add_tool_menu_item(MENU, _on_build)


func _exit_tree() -> void:
	remove_tool_menu_item(MENU)


func _on_build() -> void:
	var report: String = load("res://addons/bolum_araci/bolum_yapici.gd").build_all()
	print(report)
	EditorInterface.get_resource_filesystem().scan()
	var dlg := AcceptDialog.new()
	dlg.title = "Bölüm aracı"
	dlg.dialog_text = report if report != "" else "levels/ klasöründe bolumN.txt bulunamadı."
	EditorInterface.get_base_control().add_child(dlg)
	dlg.popup_centered()
	dlg.confirmed.connect(dlg.queue_free)
