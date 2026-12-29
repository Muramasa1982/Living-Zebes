extends RefCounted
## La pagina MODS nella lingua del gioco: mette nel mod.json di Living Zebes i nomi e le descrizioni di nomi.json.
## Lo fa all'avvio, prima che il gioco lo legga: cambiata la lingua, i nomi la seguono dall'avvio dopo. Il resto della mod cambia subito.

const FILE_NOMI := "res://nomi.json"


static func cartelle() -> Array:
	var qui := OS.get_executable_path().get_base_dir()
	return [qui.path_join("recompdata"), qui, OS.get_user_data_dir()]


static func lingua() -> String:
	for dove in cartelle():
		var file: String = dove.path_join("options.json")
		if FileAccess.file_exists(file):
			var scelte = JSON.parse_string(FileAccess.get_file_as_string(file))
			if scelte is Dictionary and scelte.get("Settings") is Dictionary:
				var l := str(scelte.Settings.get("TextSettings:Language", ""))
				if l != "":
					return l
	return {"it": "italian", "fr": "french", "es": "spanish", "pt": "brazilian_portuguese"}.get(OS.get_locale_language(), "english")


static func scrivi() -> void:
	if not FileAccess.file_exists(FILE_NOMI):
		return
	var tutti = JSON.parse_string(FileAccess.get_file_as_string(FILE_NOMI))
	if not tutti is Dictionary:
		return
	var nomi: Dictionary = tutti.get(lingua(), tutti.english)
	for dove in cartelle():
		var file: String = dove.path_join("mods/living-zebes/mod.json")
		if not FileAccess.file_exists(file):
			continue
		var prima := FileAccess.get_file_as_string(file)
		var mod = JSON.parse_string(prima)
		if not mod is Dictionary or mod.get("id") != "living-zebes" or not mod.get("options") is Array:
			continue
		var cambia: bool = mod.get("description") != nomi.description
		mod.description = nomi.description
		for voce in mod.options:
			var n = nomi.options.get(voce.get("id"))
			if n != null and (voce.get("name") != n[0] or voce.get("description") != n[1]):
				voce.name = n[0]
				voce.description = n[1]
				cambia = true
		if not cambia:
			continue
		for numero in ["api", "revision"]:
			if mod.has(numero):
				mod[numero] = int(mod[numero])
		# Prima intero in un file accanto, poi al suo posto: mai un mod.json a meta'.
		var nuovo := FileAccess.open(file + ".nuovo", FileAccess.WRITE)
		if nuovo == null:
			continue
		nuovo.store_string(JSON.stringify(mod, " ", false))
		nuovo.close()
		if DirAccess.rename_absolute(file + ".nuovo", file) != OK:
			DirAccess.remove_absolute(file + ".nuovo")
