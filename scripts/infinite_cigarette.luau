--!strict
-- ============================================================================
-- Infinite Cigarette & Hands-Free Mouth (infinite_cigarette.luau)
-- GTA VI 1.0.2.1 | VISE 1.2.1+ | Vodka Launcher
--
-- Features:
--   1. Infinite cigarette duration (prevents auto-discard even when holding
--      SMOKE continuously, while preserving native manual DROP).
--   2. 100% native smoking & dropping controls on hand (no control overrides).
--   3. Keep lit cigarette in mouth (hands-free) with subtle ember glow on tip;
--      press again to drop cigarette naturally onto the ground with physics.
--   4. Works for 1st cigarette and any 2nd cigarette lit while one is in mouth.
--   5. Auto-localized to all GTA VI supported languages via
--      LOCALIZATION::GET_CURRENT_LANGUAGE.
--   6. Live Keyboard/Mouse vs Controller detection with native-style button
--      prompts and directional highlighted D-Pad icon.
--   7. Live calibration & settings menu on END.
-- ============================================================================

-- ============================================================================
-- Carregamento resiliente do ui_kit (compatível com QUALQUER launcher/VISE!)
-- Se o launcher/instalação do VISE não tiver `scripts/lib/ui_kit*.luau`, o mod
-- continua funcionando 100% usando fallback nativo (VISE::_SHOW_HINT / PAD).
-- ============================================================================

local has_ui_kit, ui_mod = pcall(require, "ui_kit")
local UI: any = if has_ui_kit and type(ui_mod) == "table" then ui_mod else nil
local C: any = if UI ~= nil and UI.look ~= nil then UI.look.colors else nil
local Draw: any = if UI ~= nil then UI.draw else nil
local Look: any = if UI ~= nil then UI.look else nil

local TAG = "[CigarroInfinito]"

-- Verificação segura de recursos opcionais por versão do VISE / runner
local function has_key_api(): boolean
	return vise ~= nil and vise.input ~= nil
		and type(vise.input.is_down) == "function"
		and type(vise.input.just_pressed) == "function"
end

local function has_pad_api(): boolean
	return vise ~= nil and vise.input ~= nil
		and type(vise.input.pad_connected) == "function"
		and type(vise.input.pad_is_down) == "function"
		and type(vise.input.pad_just_pressed) == "function"
end

local function has_pad_axis_api(): boolean
	return vise ~= nil and vise.input ~= nil and type(vise.input.pad_axis) == "function"
end

local function native_exists(name: string): boolean
	if vise == nil or vise.native == nil or not vise.native.available() then
		return false
	end
	if type(vise.native.resolve) == "function" then
		return vise.native.resolve(name) ~= nil
	end
	return true
end

local function ui_is_busy(): boolean
	if UI ~= nil and type(UI.busy) == "function" then
		local ok, b = pcall(UI.busy)
		return ok and b == true
	end
	return false
end

local function safe_notify(msg: string)
	if UI ~= nil and type(UI.notify) == "function" then
		pcall(UI.notify, msg)
		return
	end
	if native_exists("VISE::_SHOW_HINT") then
		local tbuf = buffer.create(1)
		local bbuf = buffer.create(#msg + 1)
		buffer.writestring(bbuf, 0, msg)
		pcall(vise.native.call, "VISE::_SHOW_HINT", "buf,buf,f32,u32,u32,u32,u32->i32", tbuf, bbuf, 4.0, 0, 0, 0, 0)
	end
end

-- ============================================================================
-- Internacionalização (15 idiomas — todas as línguas suportadas pelo GTA VI)
-- ============================================================================

type LangTable = {
	mod_title: string,
	prompt_put_mouth: string,
	prompt_drop_mouth: string,
	notify_loaded: string,
	notify_in_mouth: string,
	notify_discarded: string,
	notify_no_mouth_cig: string,
	notify_light_first: string,
	notify_pose_reset: string,
	notify_no_alt_bone: string,
	notify_bone_fmt: string,
	menu_enabled: string,
	menu_infinite: string,
	menu_toggle_action: string,
	menu_adjust_pose: string,
	menu_key_kbm: string,
	menu_btn_pad: string,
	menu_smoke_fx: string,
	menu_smoke_both: string,
	menu_smoke_ember: string,
	menu_smoke_off: string,
	menu_show_prompt: string,
	menu_debug_log: string,
	menu_discard_mouth: string,
	menu_footer: string,
	pose_title: string,
	pose_x: string,
	pose_y: string,
	pose_z: string,
	pose_pitch: string,
	pose_roll: string,
	pose_yaw: string,
	pose_bone: string,
	pose_reset: string,
	pose_footer: string,
	pad_dpad_left: string,
	pad_dpad_down: string,
	pad_lb_down: string,
	pad_r3: string,
	hint_select: string,
	hint_adjust: string,
	hint_back: string,
	hint_close: string,
	hint_orbit: string,
	hint_zoom: string,
}

local I18N: { [string]: LangTable } = {
	en = {
		mod_title = "Infinite Cigarette",
		prompt_put_mouth = "PUT IN MOUTH",
		prompt_drop_mouth = "DROP FROM MOUTH",
		notify_loaded = "Infinite Cigarette v1.1.1 active | END: Menu",
		notify_in_mouth = "Cigarette in mouth — hands free!",
		notify_discarded = "Mouth cigarette dropped.",
		notify_no_mouth_cig = "No cigarette in mouth.",
		notify_light_first = "Light a cigarette first!",
		notify_pose_reset = "Mouth position reset.",
		notify_no_alt_bone = "No alternative facial bone found.",
		notify_bone_fmt = "Bone: %s (idx %d)",
		menu_enabled = "Mod Enabled",
		menu_infinite = "Infinite Duration",
		menu_toggle_action = "Put in Mouth / Drop",
		menu_adjust_pose = "Adjust Mouth Position",
		menu_key_kbm = "Key (Keyboard)",
		menu_btn_pad = "Button (Controller)",
		menu_smoke_fx = "Mouth Ember & Smoke",
		menu_smoke_both = "Ember + Smoke",
		menu_smoke_ember = "Ember Only",
		menu_smoke_off = "Off",
		menu_show_prompt = "Show HUD Prompt",
		menu_debug_log = "Diagnostic Log (vise.log)",
		menu_discard_mouth = "Drop Mouth Cigarette",
		menu_footer = "END opens/closes Infinite Cigarette menu",
		pose_title = "Mouth Position",
		pose_x = "Offset X (Up/Down)",
		pose_y = "Offset Y (Forward/Back)",
		pose_z = "Offset Z (Left/Right)",
		pose_pitch = "Rotation Pitch (X)",
		pose_roll = "Rotation Roll (Y)",
		pose_yaw = "Rotation Yaw (Z)",
		pose_bone = "Cycle Mouth Bone",
		pose_reset = "Reset Default Position",
		pose_footer = "Left/Right adjusts values | Mouse/WASD or R-Stick orbits camera",
		pad_dpad_left = "D-Pad Left",
		pad_dpad_down = "D-Pad Down",
		pad_lb_down = "L1 + D-Pad Down",
		pad_r3 = "R3 (Right Stick)",
		hint_select = "SELECT",
		hint_adjust = "ADJUST",
		hint_back = "BACK",
		hint_close = "CLOSE",
		hint_orbit = "ORBIT CAM",
		hint_zoom = "ZOOM",
	},
	pt = {
		mod_title = "Cigarro Infinito",
		prompt_put_mouth = "COLOCAR NA BOCA",
		prompt_drop_mouth = "DESCARTAR DA BOCA",
		notify_loaded = "Cigarro Infinito v1.1.1 ativo | END: Menu",
		notify_in_mouth = "Cigarro na boca — mão livre!",
		notify_discarded = "Cigarro da boca descartado.",
		notify_no_mouth_cig = "Nenhum cigarro na boca.",
		notify_light_first = "Acenda um cigarro primeiro!",
		notify_pose_reset = "Posição na boca resetada.",
		notify_no_alt_bone = "Nenhum osso facial alternativo encontrado.",
		notify_bone_fmt = "Osso: %s (idx %d)",
		menu_enabled = "Mod Ativado",
		menu_infinite = "Duração Infinita",
		menu_toggle_action = "Colocar na Boca / Descartar",
		menu_adjust_pose = "Ajustar Posição na Boca",
		menu_key_kbm = "Tecla (Teclado)",
		menu_btn_pad = "Botão (Controle)",
		menu_smoke_fx = "Brasa e Fumaça na Boca",
		menu_smoke_both = "Brasa + Fumaça",
		menu_smoke_ember = "Só Brasa",
		menu_smoke_off = "Desligada",
		menu_show_prompt = "Mostrar Prompt na Tela",
		menu_debug_log = "Log de Diagnóstico (vise.log)",
		menu_discard_mouth = "Descartar Cigarro da Boca",
		menu_footer = "END abre/fecha o menu Cigarro Infinito",
		pose_title = "Posição na Boca",
		pose_x = "Offset X (Cima/Baixo)",
		pose_y = "Offset Y (Frente/Trás)",
		pose_z = "Offset Z (Esq./Dir.)",
		pose_pitch = "Rotação Pitch (X)",
		pose_roll = "Rotação Roll (Y)",
		pose_yaw = "Rotação Yaw (Z)",
		pose_bone = "Trocar Osso da Boca",
		pose_reset = "Resetar Posição Padrão",
		pose_footer = "Setas Esq./Dir. ajustam | Mouse/WASD ou R-Stick gira a câmera",
		pad_dpad_left = "D-Pad Esquerda",
		pad_dpad_down = "D-Pad Baixo",
		pad_lb_down = "L1 + D-Pad Baixo",
		pad_r3 = "R3 (Analógico Dir.)",
		hint_select = "SELECIONAR",
		hint_adjust = "AJUSTAR",
		hint_back = "VOLTAR",
		hint_close = "FECHAR",
		hint_orbit = "GIRAR CÂMERA",
		hint_zoom = "ZOOM",
	},
	es = {
		mod_title = "Cigarrillo Infinito",
		prompt_put_mouth = "PONER EN LA BOCA",
		prompt_drop_mouth = "TIRAR DE LA BOCA",
		notify_loaded = "Cigarrillo Infinito v1.1.1 activo | END: Menú",
		notify_in_mouth = "Cigarrillo en la boca — ¡manos libres!",
		notify_discarded = "Cigarrillo de la boca tirado.",
		notify_no_mouth_cig = "No hay cigarrillo en la boca.",
		notify_light_first = "¡Enciende un cigarrillo primero!",
		notify_pose_reset = "Posición en la boca restablecida.",
		notify_no_alt_bone = "No se encontró otro hueso facial.",
		notify_bone_fmt = "Hueso: %s (idx %d)",
		menu_enabled = "Mod Activado",
		menu_infinite = "Duración Infinita",
		menu_toggle_action = "Poner en la Boca / Tirar",
		menu_adjust_pose = "Ajustar Posición en la Boca",
		menu_key_kbm = "Tecla (Teclado)",
		menu_btn_pad = "Botón (Mando)",
		menu_smoke_fx = "Brasa y Humo en la Boca",
		menu_smoke_both = "Brasa + Humo",
		menu_smoke_ember = "Solo Brasa",
		menu_smoke_off = "Desactivado",
		menu_show_prompt = "Mostrar Aviso en Pantalla",
		menu_debug_log = "Registro de Diagnóstico (vise.log)",
		menu_discard_mouth = "Tirar Cigarrillo de la Boca",
		menu_footer = "END abre/cierra el menú Cigarrillo Infinito",
		pose_title = "Posición en la Boca",
		pose_x = "Offset X (Arriba/Abajo)",
		pose_y = "Offset Y (Adelante/Atrás)",
		pose_z = "Offset Z (Izq./Der.)",
		pose_pitch = "Rotación Pitch (X)",
		pose_roll = "Rotación Roll (Y)",
		pose_yaw = "Rotación Yaw (Z)",
		pose_bone = "Cambiar Hueso de la Boca",
		pose_reset = "Restablecer Posición",
		pose_footer = "Izq./Der. ajusta | Ratón/WASD o Stick Der. gira la cámara",
		pad_dpad_left = "Cruceta Izquierda",
		pad_dpad_down = "Cruceta Abajo",
		pad_lb_down = "L1 + Cruceta Abajo",
		pad_r3 = "R3 (Stick Derecho)",
		hint_select = "SELECCIONAR",
		hint_adjust = "AJUSTAR",
		hint_back = "VOLVER",
		hint_close = "CERRAR",
		hint_orbit = "GIRAR CÁMARA",
		hint_zoom = "ZOOM",
	},
	fr = {
		mod_title = "Cigarette Infinie",
		prompt_put_mouth = "METTRE EN BOUCHE",
		prompt_drop_mouth = "JETER DE LA BOUCHE",
		notify_loaded = "Cigarette Infinie v1.1.1 actif | END : Menu",
		notify_in_mouth = "Cigarette en bouche — mains libres !",
		notify_discarded = "Cigarette jetée.",
		notify_no_mouth_cig = "Aucune cigarette en bouche.",
		notify_light_first = "Allumez d'abord une cigarette !",
		notify_pose_reset = "Position en bouche réinitialisée.",
		notify_no_alt_bone = "Aucun autre os facial trouvé.",
		notify_bone_fmt = "Os : %s (idx %d)",
		menu_enabled = "Mod Activé",
		menu_infinite = "Durée Infinie",
		menu_toggle_action = "Mettre en Bouche / Jeter",
		menu_adjust_pose = "Ajuster Position en Bouche",
		menu_key_kbm = "Touche (Clavier)",
		menu_btn_pad = "Bouton (Manette)",
		menu_smoke_fx = "Braise et Fumée en Bouche",
		menu_smoke_both = "Braise + Fumée",
		menu_smoke_ember = "Braise Seule",
		menu_smoke_off = "Désactivé",
		menu_show_prompt = "Afficher l'Indication HUD",
		menu_debug_log = "Journal de Diagnostic (vise.log)",
		menu_discard_mouth = "Jeter la Cigarette en Bouche",
		menu_footer = "END ouvre/ferme le menu Cigarette Infinie",
		pose_title = "Position en Bouche",
		pose_x = "Décalage X (Haut/Bas)",
		pose_y = "Décalage Y (Avant/Arrière)",
		pose_z = "Décalage Z (Gauche/Droite)",
		pose_pitch = "Rotation Pitch (X)",
		pose_roll = "Rotation Roll (Y)",
		pose_yaw = "Rotation Yaw (Z)",
		pose_bone = "Changer l'Os de la Bouche",
		pose_reset = "Réinitialiser Position",
		pose_footer = "Gauche/Droite ajuste | Souris/WASD ou Stick D. tourne la caméra",
		pad_dpad_left = "Croix Gauche",
		pad_dpad_down = "Croix Bas",
		pad_lb_down = "L1 + Croix Bas",
		pad_r3 = "R3 (Stick Droit)",
		hint_select = "SÉLECTIONNER",
		hint_adjust = "AJUSTER",
		hint_back = "RETOUR",
		hint_close = "FERMER",
		hint_orbit = "CAMÉRA",
		hint_zoom = "ZOOM",
	},
	de = {
		mod_title = "Unendliche Zigarette",
		prompt_put_mouth = "IN DEN MUND NEHMEN",
		prompt_drop_mouth = "AUS MUND WERFEN",
		notify_loaded = "Unendliche Zigarette v1.1.1 aktiv | END: Menü",
		notify_in_mouth = "Zigarette im Mund — Hände frei!",
		notify_discarded = "Zigarette weggeworfen.",
		notify_no_mouth_cig = "Keine Zigarette im Mund.",
		notify_light_first = "Zünde zuerst eine Zigarette an!",
		notify_pose_reset = "Mundposition zurückgesetzt.",
		notify_no_alt_bone = "Kein alternativer Gesichtsknochen gefunden.",
		notify_bone_fmt = "Knochen: %s (idx %d)",
		menu_enabled = "Mod Aktiviert",
		menu_infinite = "Unendliche Dauer",
		menu_toggle_action = "In den Mund / Wegwerfen",
		menu_adjust_pose = "Mundposition Anpassen",
		menu_key_kbm = "Taste (Tastatur)",
		menu_btn_pad = "Taste (Controller)",
		menu_smoke_fx = "Glut & Rauch im Mund",
		menu_smoke_both = "Glut + Rauch",
		menu_smoke_ember = "Nur Glut",
		menu_smoke_off = "Aus",
		menu_show_prompt = "HUD-Hinweis Anzeigen",
		menu_debug_log = "Diagnoseprotokoll (vise.log)",
		menu_discard_mouth = "Zigarette aus Mund Wegwerfen",
		menu_footer = "END öffnet/schließt das Menü",
		pose_title = "Mundposition",
		pose_x = "Versatz X (Hoch/Runter)",
		pose_y = "Versatz Y (Vor/Zurück)",
		pose_z = "Versatz Z (Links/Rechts)",
		pose_pitch = "Drehung Pitch (X)",
		pose_roll = "Drehung Roll (Y)",
		pose_yaw = "Drehung Yaw (Z)",
		pose_bone = "Mundknochen Wechseln",
		pose_reset = "Standardposition Zurücksetzen",
		pose_footer = "Links/Rechts ändert Werte | Maus/WASD oder R-Stick dreht Kamera",
		pad_dpad_left = "Steuerkreuz Links",
		pad_dpad_down = "Steuerkreuz Unten",
		pad_lb_down = "L1 + Steuerkreuz Unten",
		pad_r3 = "R3 (Rechter Stick)",
		hint_select = "AUSWÄHLEN",
		hint_adjust = "ANPASSEN",
		hint_back = "ZURÜCK",
		hint_close = "SCHLIESSEN",
		hint_orbit = "KAMERA",
		hint_zoom = "ZOOM",
	},
	it = {
		mod_title = "Sigaretta Infinita",
		prompt_put_mouth = "METTI IN BOCCA",
		prompt_drop_mouth = "GETTA DALLA BOCCA",
		notify_loaded = "Sigaretta Infinita v1.1.1 attiva | END: Menu",
		notify_in_mouth = "Sigaretta in bocca — mani libere!",
		notify_discarded = "Sigaretta gettata.",
		notify_no_mouth_cig = "Nessuna sigaretta in bocca.",
		notify_light_first = "Accendi prima una sigaretta!",
		notify_pose_reset = "Posizione in bocca ripristinata.",
		notify_no_alt_bone = "Nessun altro osso facciale trovato.",
		notify_bone_fmt = "Osso: %s (idx %d)",
		menu_enabled = "Mod Attivata",
		menu_infinite = "Durata Infinita",
		menu_toggle_action = "Metti in Bocca / Getta",
		menu_adjust_pose = "Regola Posizione in Bocca",
		menu_key_kbm = "Tasto (Tastiera)",
		menu_btn_pad = "Pulsante (Controller)",
		menu_smoke_fx = "Brace e Fumo in Bocca",
		menu_smoke_both = "Brace + Fumo",
		menu_smoke_ember = "Solo Brace",
		menu_smoke_off = "Spento",
		menu_show_prompt = "Mostra Avviso HUD",
		menu_debug_log = "Log Diagnostico (vise.log)",
		menu_discard_mouth = "Getta Sigaretta in Bocca",
		menu_footer = "END apre/chiude il menu Sigaretta Infinita",
		pose_title = "Posizione in Bocca",
		pose_x = "Offset X (Su/Giù)",
		pose_y = "Offset Y (Avanti/Indietro)",
		pose_z = "Offset Z (Sin./Des.)",
		pose_pitch = "Rotazione Pitch (X)",
		pose_roll = "Rotazione Roll (Y)",
		pose_yaw = "Rotazione Yaw (Z)",
		pose_bone = "Cambia Osso Bocca",
		pose_reset = "Ripristina Posizione",
		pose_footer = "Sin./Des. regola | Mouse/WASD o Stick Des. ruota telecamera",
		pad_dpad_left = "D-Pad Sinistra",
		pad_dpad_down = "D-Pad Giù",
		pad_lb_down = "L1 + D-Pad Giù",
		pad_r3 = "R3 (Levetta Destra)",
		hint_select = "SELEZIONA",
		hint_adjust = "REGOLA",
		hint_back = "INDIETRO",
		hint_close = "CHIUDI",
		hint_orbit = "RUOTA CAM",
		hint_zoom = "ZOOM",
	},
	pl = {
		mod_title = "Nieskończony Papieros",
		prompt_put_mouth = "WŁÓŻ DO UST",
		prompt_drop_mouth = "WYRZUĆ Z UST",
		notify_loaded = "Nieskończony Papieros v1.1.1 aktywny | END: Menu",
		notify_in_mouth = "Papieros w ustach — wolne ręce!",
		notify_discarded = "Papieros wyrzucony.",
		notify_no_mouth_cig = "Brak papierosa w ustach.",
		notify_light_first = "Najpierw zapal papierosa!",
		notify_pose_reset = "Zresetowano pozycję w ustach.",
		notify_no_alt_bone = "Nie znaleziono innej kości twarzy.",
		notify_bone_fmt = "Kość: %s (idx %d)",
		menu_enabled = "Mod Włączony",
		menu_infinite = "Nieskończony Czas",
		menu_toggle_action = "Włóż do Ust / Rzuć",
		menu_adjust_pose = "Dopasuj Pozycję w Ustach",
		menu_key_kbm = "Klawisz (Klawiatura)",
		menu_btn_pad = "Przycisk (Kontroler)",
		menu_smoke_fx = "Żar i Dym w Ustach",
		menu_smoke_both = "Żar + Dym",
		menu_smoke_ember = "Tylko Żar",
		menu_smoke_off = "Wyłączony",
		menu_show_prompt = "Pokaż Podpowiedź HUD",
		menu_debug_log = "Log Diagnostyczny (vise.log)",
		menu_discard_mouth = "Wyrzuć Papierosa z Ust",
		menu_footer = "END otwiera/zamyka menu",
		pose_title = "Pozycja w Ustach",
		pose_x = "Przesunięcie X (Góra/Dół)",
		pose_y = "Przesunięcie Y (Przód/Tył)",
		pose_z = "Przesunięcie Z (Lewo/Prawo)",
		pose_pitch = "Obrót Pitch (X)",
		pose_roll = "Obrót Roll (Y)",
		pose_yaw = "Obrót Yaw (Z)",
		pose_bone = "Zmień Kość Ust",
		pose_reset = "Przywróć Domyślną Pozycję",
		pose_footer = "Lewo/Prawo zmienia wartości | Mysz/WASD lub P. Drążek obraca kamerę",
		pad_dpad_left = "Krzyżak Lewo",
		pad_dpad_down = "Krzyżak Dół",
		pad_lb_down = "L1 + Krzyżak Dół",
		pad_r3 = "R3 (Prawy Drążek)",
		hint_select = "WYBIERZ",
		hint_adjust = "ZMIEŃ",
		hint_back = "WRÓĆ",
		hint_close = "ZAMKNIJ",
		hint_orbit = "KAMERA",
		hint_zoom = "ZOOM",
	},
	ru = {
		mod_title = "Бесконечная Сигарета",
		prompt_put_mouth = "ВЗЯТЬ В ЗУБЫ",
		prompt_drop_mouth = "ВЫБРОСИТЬ ИЗО РТА",
		notify_loaded = "Бесконечная Сигарета v1.1.1 активна | END: Меню",
		notify_in_mouth = "Сигарета в зубах — руки свободны!",
		notify_discarded = "Сигарета выброшена.",
		notify_no_mouth_cig = "Во рту нет сигареты.",
		notify_light_first = "Сначала закурите сигарету!",
		notify_pose_reset = "Позиция во рту сброшена.",
		notify_no_alt_bone = "Другая лицевая кость не найдена.",
		notify_bone_fmt = "Кость: %s (idx %d)",
		menu_enabled = "Мод Включён",
		menu_infinite = "Бесконечная Длительность",
		menu_toggle_action = "В Зубы / Бросить",
		menu_adjust_pose = "Настроить Позицию во Рту",
		menu_key_kbm = "Клавиша (Клавиатура)",
		menu_btn_pad = "Кнопка (Геймпад)",
		menu_smoke_fx = "Тление и Дым во Рту",
		menu_smoke_both = "Тление + Дым",
		menu_smoke_ember = "Только Тление",
		menu_smoke_off = "Выкл.",
		menu_show_prompt = "Показать Подсказку HUD",
		menu_debug_log = "Лог Диагностики (vise.log)",
		menu_discard_mouth = "Выбросить Сигарету изо Рта",
		menu_footer = "END открывает/закрывает меню",
		pose_title = "Позиция во Рту",
		pose_x = "Смещение X (Вверх/Вниз)",
		pose_y = "Смещение Y (Вперёд/Назад)",
		pose_z = "Смещение Z (Влево/Вправо)",
		pose_pitch = "Поворот Pitch (X)",
		pose_roll = "Поворот Roll (Y)",
		pose_yaw = "Поворот Yaw (Z)",
		pose_bone = "Сменить Кость Рта",
		pose_reset = "Сбросить Позицию",
		pose_footer = "Влево/Вправо: настройка | Мышь/WASD или R-Стик: вращение камеры",
		pad_dpad_left = "Крестовина Влево",
		pad_dpad_down = "Крестовина Вниз",
		pad_lb_down = "L1 + Крестовина Вниз",
		pad_r3 = "R3 (Правый Стик)",
		hint_select = "ВЫБРАТЬ",
		hint_adjust = "ИЗМЕНИТЬ",
		hint_back = "НАЗАД",
		hint_close = "ЗАКРЫТЬ",
		hint_orbit = "КАМЕРА",
		hint_zoom = "ЗУМ",
	},
	ja = {
		mod_title = "無限タバコ",
		prompt_put_mouth = "口にくわえる",
		prompt_drop_mouth = "口から捨てる",
		notify_loaded = "無限タバコ v1.1.1 有効 | END: メニュー",
		notify_in_mouth = "タバコをくわえました — 両手フリー！",
		notify_discarded = "口のタバコを捨てました。",
		notify_no_mouth_cig = "口にタバコがありません。",
		notify_light_first = "先にタバコに火をつけてください！",
		notify_pose_reset = "口の位置をリセットしました。",
		notify_no_alt_bone = "他の顔ボーンが見つかりません。",
		notify_bone_fmt = "ボーン: %s (idx %d)",
		menu_enabled = "MOD有効",
		menu_infinite = "無限持続",
		menu_toggle_action = "口にくわえる / 捨てる",
		menu_adjust_pose = "口の位置を調整",
		menu_key_kbm = "キー (キーボード)",
		menu_btn_pad = "ボタン (コントローラー)",
		menu_smoke_fx = "火種と煙",
		menu_smoke_both = "火種 + 煙",
		menu_smoke_ember = "火種のみ",
		menu_smoke_off = "オフ",
		menu_show_prompt = "HUDヒント表示",
		menu_debug_log = "診断ログ (vise.log)",
		menu_discard_mouth = "口のタバコを捨てる",
		menu_footer = "ENDでメニューを開閉",
		pose_title = "口の位置調整",
		pose_x = "位置 X (上下)",
		pose_y = "位置 Y (前後)",
		pose_z = "位置 Z (左右)",
		pose_pitch = "回転 Pitch (X)",
		pose_roll = "回転 Roll (Y)",
		pose_yaw = "回転 Yaw (Z)",
		pose_bone = "ボーン切替",
		pose_reset = "デフォルト位置に戻す",
		pose_footer = "左右で調整 | マウス/WASD・右スティックでカメラ回転",
		pad_dpad_left = "方向キー左",
		pad_dpad_down = "方向キー下",
		pad_lb_down = "L1 + 方向キー下",
		pad_r3 = "R3 (右スティック)",
		hint_select = "選択",
		hint_adjust = "調整",
		hint_back = "戻る",
		hint_close = "閉じる",
		hint_orbit = "カメラ回転",
		hint_zoom = "ズーム",
	},
	ko = {
		mod_title = "무한 담배",
		prompt_put_mouth = "입에 물기",
		prompt_drop_mouth = "입에서 버리기",
		notify_loaded = "무한 담배 v1.1.1 활성화 | END: 메뉴",
		notify_in_mouth = "담배를 입에 물었습니다 — 양손 자유!",
		notify_discarded = "입의 담배를 버렸습니다.",
		notify_no_mouth_cig = "입에 담배가 없습니다.",
		notify_light_first = "먼저 담배에 불을 붙이세요!",
		notify_pose_reset = "입 위치가 초기화되었습니다.",
		notify_no_alt_bone = "대체 얼굴 본을 찾을 수 없습니다.",
		notify_bone_fmt = "본: %s (idx %d)",
		menu_enabled = "모드 활성화",
		menu_infinite = "무한 지속",
		menu_toggle_action = "입에 물기 / 버리기",
		menu_adjust_pose = "입 위치 조정",
		menu_key_kbm = "키 (키보드)",
		menu_btn_pad = "버튼 (컨트롤러)",
		menu_smoke_fx = "불씨 및 연기",
		menu_smoke_both = "불씨 + 연기",
		menu_smoke_ember = "불씨만",
		menu_smoke_off = "끄기",
		menu_show_prompt = "HUD 안내 표시",
		menu_debug_log = "진단 로그 (vise.log)",
		menu_discard_mouth = "입의 담배 버리기",
		menu_footer = "END로 메뉴 열기/닫기",
		pose_title = "입 위치 조정",
		pose_x = "오프셋 X (위/아래)",
		pose_y = "오프셋 Y (앞/뒤)",
		pose_z = "오프셋 Z (좌/우)",
		pose_pitch = "회전 Pitch (X)",
		pose_roll = "회전 Roll (Y)",
		pose_yaw = "회전 Yaw (Z)",
		pose_bone = "입 본 변경",
		pose_reset = "기본 위치로 초기화",
		pose_footer = "좌/우로 값 조정 | 마우스/WASD 또는 오른쪽 스틱으로 카메라 회전",
		pad_dpad_left = "방향키 왼쪽",
		pad_dpad_down = "방향키 아래",
		pad_lb_down = "L1 + 방향키 아래",
		pad_r3 = "R3 (오른쪽 스틱)",
		hint_select = "선택",
		hint_adjust = "조정",
		hint_back = "뒤로",
		hint_close = "닫기",
		hint_orbit = "카메라 회전",
		hint_zoom = "줌",
	},
	zh_cn = {
		mod_title = "无限香烟",
		prompt_put_mouth = "叼在嘴里",
		prompt_drop_mouth = "吐掉",
		notify_loaded = "无限香烟 v1.1.1 已启用 | END: 菜单",
		notify_in_mouth = "香烟已叼在嘴里 — 解放双手！",
		notify_discarded = "已丢弃嘴里的香烟。",
		notify_no_mouth_cig = "嘴里没有香烟。",
		notify_light_first = "请先点燃一支香烟！",
		notify_pose_reset = "嘴部位置已重置。",
		notify_no_alt_bone = "未找到其他面部骨骼。",
		notify_bone_fmt = "骨骼: %s (idx %d)",
		menu_enabled = "启用模组",
		menu_infinite = "无限耐久",
		menu_toggle_action = "叼在嘴里 / 丢弃",
		menu_adjust_pose = "调整嘴部位置",
		menu_key_kbm = "按键 (键盘)",
		menu_btn_pad = "按键 (手柄)",
		menu_smoke_fx = "烟头火光与烟雾",
		menu_smoke_both = "火光 + 烟雾",
		menu_smoke_ember = "仅火光",
		menu_smoke_off = "关闭",
		menu_show_prompt = "显示屏幕提示",
		menu_debug_log = "诊断日志 (vise.log)",
		menu_discard_mouth = "丢弃嘴里的香烟",
		menu_footer = "按 END 打开/关闭菜单",
		pose_title = "嘴部位置",
		pose_x = "偏移 X (上下)",
		pose_y = "偏移 Y (前后)",
		pose_z = "偏移 Z (左右)",
		pose_pitch = "旋转 Pitch (X)",
		pose_roll = "旋转 Roll (Y)",
		pose_yaw = "旋转 Yaw (Z)",
		pose_bone = "切换嘴部骨骼",
		pose_reset = "重置默认位置",
		pose_footer = "左右键微调 | 鼠标/WASD 或右摇杆旋转视角",
		pad_dpad_left = "方向键左",
		pad_dpad_down = "方向键下",
		pad_lb_down = "L1 + 方向键下",
		pad_r3 = "R3 (右摇杆)",
		hint_select = "选择",
		hint_adjust = "调整",
		hint_back = "返回",
		hint_close = "关闭",
		hint_orbit = "旋转视角",
		hint_zoom = "缩放",
	},
	zh_tw = {
		mod_title = "無限香菸",
		prompt_put_mouth = "叼在嘴裡",
		prompt_drop_mouth = "吐掉",
		notify_loaded = "無限香菸 v1.1.1 已啟用 | END: 選單",
		notify_in_mouth = "香菸已叼在嘴裡 — 解放雙手！",
		notify_discarded = "已丟棄嘴裡的香菸。",
		notify_no_mouth_cig = "嘴裡沒有香菸。",
		notify_light_first = "請先點燃一支香菸！",
		notify_pose_reset = "嘴部位置已重設。",
		notify_no_alt_bone = "找不到其他臉部骨骼。",
		notify_bone_fmt = "骨骼: %s (idx %d)",
		menu_enabled = "啟用模組",
		menu_infinite = "無限耐久",
		menu_toggle_action = "叼在嘴裡 / 丟棄",
		menu_adjust_pose = "調整嘴部位置",
		menu_key_kbm = "按鍵 (鍵盤)",
		menu_btn_pad = "按鍵 (控制器)",
		menu_smoke_fx = "菸頭火光與煙霧",
		menu_smoke_both = "火光 + 煙霧",
		menu_smoke_ember = "僅火光",
		menu_smoke_off = "關閉",
		menu_show_prompt = "顯示畫面提示",
		menu_debug_log = "診斷日誌 (vise.log)",
		menu_discard_mouth = "丟棄嘴裡的香菸",
		menu_footer = "按 END 開啟/關閉選單",
		pose_title = "嘴部位置",
		pose_x = "偏移 X (上下)",
		pose_y = "偏移 Y (前後)",
		pose_z = "偏移 Z (左右)",
		pose_pitch = "旋轉 Pitch (X)",
		pose_roll = "旋轉 Roll (Y)",
		pose_yaw = "旋轉 Yaw (Z)",
		pose_bone = "切換嘴部骨骼",
		pose_reset = "重設預設位置",
		pose_footer = "左右鍵微調 | 滑鼠/WASD 或右類比旋轉視角",
		pad_dpad_left = "方向鍵左",
		pad_dpad_down = "方向鍵下",
		pad_lb_down = "L1 + 方向鍵下",
		pad_r3 = "R3 (右類比)",
		hint_select = "選擇",
		hint_adjust = "調整",
		hint_back = "返回",
		hint_close = "關閉",
		hint_orbit = "旋轉視角",
		hint_zoom = "縮放",
	},
	tr = {
		mod_title = "Sonsuz Sigara",
		prompt_put_mouth = "AĞZA AL",
		prompt_drop_mouth = "AĞIZDAN AT",
		notify_loaded = "Sonsuz Sigara v1.1.1 aktif | END: Menü",
		notify_in_mouth = "Sigara ağızda — eller serbest!",
		notify_discarded = "Ağızdaki sigara atıldı.",
		notify_no_mouth_cig = "Ağızda sigara yok.",
		notify_light_first = "Önce bir sigara yak!",
		notify_pose_reset = "Ağız konumu sıfırlandı.",
		notify_no_alt_bone = "Alternatif yüz kemiği bulunamadı.",
		notify_bone_fmt = "Kemik: %s (idx %d)",
		menu_enabled = "Mod Etkin",
		menu_infinite = "Sonsuz Süre",
		menu_toggle_action = "Ağza Al / At",
		menu_adjust_pose = "Ağız Konumunu Ayarla",
		menu_key_kbm = "Tuş (Klavye)",
		menu_btn_pad = "Düğme (Kontrolcü)",
		menu_smoke_fx = "Köz ve Duman",
		menu_smoke_both = "Köz + Duman",
		menu_smoke_ember = "Sadece Köz",
		menu_smoke_off = "Kapalı",
		menu_show_prompt = "HUD İpucunu Göster",
		menu_debug_log = "Tanı Günlüğü (vise.log)",
		menu_discard_mouth = "Ağızdaki Sigarayı At",
		menu_footer = "END menüyü açar/kapatır",
		pose_title = "Ağız Konumu",
		pose_x = "Konum X (Yukarı/Aşağı)",
		pose_y = "Konum Y (İleri/Geri)",
		pose_z = "Konum Z (Sol/Sağ)",
		pose_pitch = "Döndürme Pitch (X)",
		pose_roll = "Döndürme Roll (Y)",
		pose_yaw = "Döndürme Yaw (Z)",
		pose_bone = "Ağız Kemiğini Değiştir",
		pose_reset = "Varsayılan Konuma Sıfırla",
		pose_footer = "Sol/Sağ ile ayarla | Fare/WASD veya Sağ Çubuk ile kamerayı döndür",
		pad_dpad_left = "D-Pad Sol",
		pad_dpad_down = "D-Pad Aşağı",
		pad_lb_down = "L1 + D-Pad Aşağı",
		pad_r3 = "R3 (Sağ Çubuk)",
		hint_select = "SEÇ",
		hint_adjust = "AYARLA",
		hint_back = "GERİ",
		hint_close = "KAPAT",
		hint_orbit = "KAMERA",
		hint_zoom = "YAKINLAŞ",
	},
	ar = {
		mod_title = "سيجارة لا نهائية",
		prompt_put_mouth = "ضع في الفم",
		prompt_drop_mouth = "ارمِ من الفم",
		notify_loaded = "سيجارة لا نهائية v1.1.1 مفعلة | END: القائمة",
		notify_in_mouth = "السيجارة في الفم — اليد حرة!",
		notify_discarded = "تم رمي السيجارة.",
		notify_no_mouth_cig = "لا توجد سيجارة في الفم.",
		notify_light_first = "أشعل سيجارة أولاً!",
		notify_pose_reset = "تمت إعادة تعيين موضع الفم.",
		notify_no_alt_bone = "لم يتم العثور على عظم وجه بديل.",
		notify_bone_fmt = "العظم: %s (idx %d)",
		menu_enabled = "تفعيل المود",
		menu_infinite = "مدة لا نهائية",
		menu_toggle_action = "وضع في الفم / رمي",
		menu_adjust_pose = "تعديل موضع الفم",
		menu_key_kbm = "المفتاح (لوحة المفاتيح)",
		menu_btn_pad = "الزر (يد التحكم)",
		menu_smoke_fx = "الجمرة والدخان",
		menu_smoke_both = "جمرة + دخان",
		menu_smoke_ember = "جمرة فقط",
		menu_smoke_off = "إيقاف",
		menu_show_prompt = "إظهار التلميح على الشاشة",
		menu_debug_log = "سجل التشخيص (vise.log)",
		menu_discard_mouth = "رمي سيجارة الفم",
		menu_footer = "END لفتح/إغلاق القائمة",
		pose_title = "موضع الفم",
		pose_x = "الإزاحة X (أعلى/أسفل)",
		pose_y = "الإزاحة Y (أمام/خلف)",
		pose_z = "الإزاحة Z (يسار/يمين)",
		pose_pitch = "الدوران Pitch (X)",
		pose_roll = "الدوران Roll (Y)",
		pose_yaw = "الدوران Yaw (Z)",
		pose_bone = "تغيير عظم الفم",
		pose_reset = "إعادة الموضع الافتراضي",
		pose_footer = "يسار/يمين للتعديل | الماوس/WASD أو العصا اليمنى لتدوير الكاميرا",
		pad_dpad_left = "D-Pad يسار",
		pad_dpad_down = "D-Pad أسفل",
		pad_lb_down = "L1 + D-Pad أسفل",
		pad_r3 = "R3",
		hint_select = "اختيار",
		hint_adjust = "تعديل",
		hint_back = "رجوع",
		hint_close = "إغلاق",
		hint_orbit = "تدوير الكاميرا",
		hint_zoom = "تكبير",
	},
	vi = {
		mod_title = "Thuốc Lá Vô Hạn",
		prompt_put_mouth = "NGẬM VÀO MIỆNG",
		prompt_drop_mouth = "VỨT KHỎI MIỆNG",
		notify_loaded = "Thuốc Lá Vô Hạn v1.1.1 đã bật | END: Menu",
		notify_in_mouth = "Đã ngậm thuốc — rảnh tay!",
		notify_discarded = "Đã vứt điếu thuốc.",
		notify_no_mouth_cig = "Không có thuốc trên miệng.",
		notify_light_first = "Hãy châm một điếu thuốc trước!",
		notify_pose_reset = "Đã đặt lại vị trí miệng.",
		notify_no_alt_bone = "Không tìm thấy xương mặt khác.",
		notify_bone_fmt = "Xương: %s (idx %d)",
		menu_enabled = "Bật Mod",
		menu_infinite = "Thời Lượng Vô Hạn",
		menu_toggle_action = "Ngậm Vào Miệng / Vứt",
		menu_adjust_pose = "Chỉnh Vị Trí Miệng",
		menu_key_kbm = "Phím (Bàn Phím)",
		menu_btn_pad = "Nút (Tay Cầm)",
		menu_smoke_fx = "Tàn Lửa & Khói",
		menu_smoke_both = "Tàn Lửa + Khói",
		menu_smoke_ember = "Chỉ Tàn Lửa",
		menu_smoke_off = "Tắt",
		menu_show_prompt = "Hiện Gợi Ý HUD",
		menu_debug_log = "Nhật Ký Chẩn Đoán (vise.log)",
		menu_discard_mouth = "Vứt Điếu Thuốc Đang Ngậm",
		menu_footer = "END để mở/đóng menu",
		pose_title = "Vị Trí Miệng",
		pose_x = "Vị Trí X (Lên/Xuống)",
		pose_y = "Vị Trí Y (Trước/Sau)",
		pose_z = "Vị Trí Z (Trái/Phải)",
		pose_pitch = "Xoay Pitch (X)",
		pose_roll = "Xoay Roll (Y)",
		pose_yaw = "Xoay Yaw (Z)",
		pose_bone = "Đổi Xương Miệng",
		pose_reset = "Đặt Lại Vị Trí Mặc Định",
		pose_footer = "Trái/Phải để chỉnh | Chuột/WASD hoặc Cần Phải xoay camera",
		pad_dpad_left = "D-Pad Trái",
		pad_dpad_down = "D-Pad Xuống",
		pad_lb_down = "L1 + D-Pad Xuống",
		pad_r3 = "R3 (Cần Phải)",
		hint_select = "CHỌN",
		hint_adjust = "ĐIỀU CHỈNH",
		hint_back = "QUAY LẠI",
		hint_close = "ĐÓNG",
		hint_orbit = "XOAY CAMERA",
		hint_zoom = "THU PHÓNG",
	},
}

local LANG_HASH_MAP: { [number]: string } = {
	-- IDs numéricos clássicos Rockstar (fallback)
	[0] = "en", [1] = "fr", [2] = "de", [3] = "it", [4] = "es",
	[5] = "pt", [6] = "pl", [7] = "ru", [8] = "ko", [9] = "zh_tw",
	[10] = "ja", [11] = "es", [12] = "zh_cn", [13] = "tr", [14] = "ar", [15] = "vi",
}

local function bind_lang_hashes(target: string, codes: { string })
	for _, code in ipairs(codes) do
		LANG_HASH_MAP[bit32.band(vise.joaat(code), 0xFFFFFFFF)] = target
	end
end

bind_lang_hashes("en", { "en", "en-us", "en_us", "en-gb", "en_gb", "american", "english" })
bind_lang_hashes("pt", { "pt", "pt-br", "pt_br", "pt-pt", "pt_pt", "br", "ptbr", "portuguese", "brazilian" })
bind_lang_hashes("es", { "es", "es-es", "es_es", "es-mx", "es_mx", "mx", "spanish", "mexican" })
bind_lang_hashes("fr", { "fr", "fr-fr", "fr_fr", "french" })
bind_lang_hashes("de", { "de", "de-de", "de_de", "german" })
bind_lang_hashes("it", { "it", "it-it", "it_it", "italian" })
bind_lang_hashes("pl", { "pl", "pl-pl", "pl_pl", "polish" })
bind_lang_hashes("ru", { "ru", "ru-ru", "ru_ru", "russian" })
bind_lang_hashes("ja", { "ja", "jp", "ja-jp", "ja_jp", "japanese" })
bind_lang_hashes("ko", { "ko", "kr", "ko-kr", "ko_kr", "korean" })
bind_lang_hashes("zh_cn", { "zh", "zh-cn", "zh_cn", "zh-hans", "chs", "chinese", "chinesesimp", "sc" })
bind_lang_hashes("zh_tw", { "zh-tw", "zh_tw", "zh-hk", "zh-hant", "cht", "chinesetrad", "tc" })
bind_lang_hashes("tr", { "tr", "tr-tr", "tr_tr", "turkish" })
bind_lang_hashes("ar", { "ar", "ar-sa", "ar_sa", "arabic" })
bind_lang_hashes("vi", { "vi", "vi-vn", "vi_vn", "vietnamese" })

local current_lang_code = "en"
local last_lang_raw_u32 = -1
local last_lang_check_s = -10.0

local function L(): LangTable
	return I18N[current_lang_code] or I18N.en
end

-- ============================================================================
-- Constantes da máquina de estados e do cigarro no GTA VI 1.0.2.1
-- ============================================================================

local MODE_IDLE = "IDLE"
local MODE_HAND = "HAND"
local MODE_TO_MOUTH = "TO_MOUTH"
local MODE_MOUTH = "MOUTH"

local SPAWN_PENDING = 1
local SPAWN_READY = 2
local SPAWN_FAILED = 3

local HEAD_BONE_TAG = 31086 -- SKEL_Head
local MOUTH_BONE_CANDIDATES: { string } = {
	"SKEL_Head",
	"FACIAL_lipLowerCenter",
	"FACIAL_lipUpperCenter",
	"FACIAL_jaw",
	"FB_LowerLipRoot_000",
	"FB_LowerLip_000",
	"FB_Jaw_000",
	"IK_Head",
}

local SMOKE_PTFX_ASSETS: { string } = {
	"core",
	"anm_smoking",
	"cut_family1",
	"scr_mp_cig",
}
local SMOKE_PTFX_EFFECTS: { { name: string, scale: number } } = {
	{ name = "ent_anim_cig_exhale_mth", scale = 0.28 },
	{ name = "ent_anim_cig_exhale_mth_car", scale = 0.28 },
	{ name = "ent_anim_cig_exhale_mth_short", scale = 0.28 },
	{ name = "ent_anim_cig_smoke", scale = 0.35 },
	{ name = "ent_amb_cig_smoke", scale = 0.35 },
	{ name = "cs_cig_smoke", scale = 0.35 },
	{ name = "ent_amb_smoke_general", scale = 0.045 },
	{ name = "ent_amb_smoke_foundry", scale = 0.035 },
	{ name = "ent_amb_fbi_smoke_linger_lt", scale = 0.045 },
	{ name = "ent_sht_steam", scale = 0.045 },
	{ name = "ent_amb_exhaust_thick", scale = 0.045 },
	{ name = "veh_exhaust_hidden", scale = 0.05 },
	{ name = "exp_grd_smoke_post", scale = 0.04 },
	{ name = "smoke_train_bogie", scale = 0.04 },
	{ name = "ent_amb_sewer_drips_steam", scale = 0.05 },
}

local KEY_CHOICES = { "C", "P", "J", "K", "G", "B", "T", "H" }

local CIGARETTE_ITEM_ID = 0x3C9C3511
local CIGAR_ITEM_ID = 0x2C9435B6
local JOINT_ITEM_ID = 0xA1DE5A95
local VAPE_ITEM_ID = 0xDBECA8C0

local CIGARETTE_PACK_MODEL = "0x8D0D515E6493C977"
local CIGARETTE_LIT_MODEL = "0x53442208CADE38BC"
local CIGARETTE_STATE_IDLE = 0xDAB19AE6
local CIGARETTE_STATE_DROP = 0xF9D1E8D1
local CIGARETTE_STATE_HOLD_SMOKE_A = 0x2FEA41C9
local CIGARETTE_STATE_HOLD_SMOKE_B = 0x4CD59202

type SmokeableDef = {
	kind: string, -- "cigarette" | "cigar" | "joint" | "vape"
	name: string,
	has_ember: boolean,
	pack_models: { [string]: boolean },
	idle_states: { [number]: boolean },
	drop_states: { [number]: boolean },
	hold_states: { [number]: boolean },
	default_idle: number,
	-- Buff fallback proporcional (usado somente se o motor nativo não aplicar buff na 2ª+ tragada longa)
	fallback_focus_pct: number,
	fallback_health: number,
	fallback_stamina: number,
}

local SMOKEABLES: { [number]: SmokeableDef } = {
	[CIGARETTE_ITEM_ID] = {
		kind = "cigarette",
		name = "Cigarette",
		has_ember = true,
		pack_models = { [CIGARETTE_PACK_MODEL] = true },
		idle_states = { [0xDAB19AE6] = true },
		drop_states = { [0xF9D1E8D1] = true },
		hold_states = { [0x2FEA41C9] = true, [0x4CD59202] = true },
		default_idle = 0xDAB19AE6,
		fallback_focus_pct = 0.20,
		fallback_health = 0,
		fallback_stamina = 0,
	},
	[CIGAR_ITEM_ID] = {
		kind = "cigar",
		name = "Macizo Cigar",
		has_ember = true,
		pack_models = {},
		idle_states = { [0xB2B2B088] = true, [0xDAB19AE6] = true },
		drop_states = { [0x64243385] = true, [0xF9D1E8D1] = true },
		hold_states = { [0x14FA30D8] = true, [0x2FEA41C9] = true, [0x4CD59202] = true },
		default_idle = 0xB2B2B088,
		fallback_focus_pct = 0.35,
		fallback_health = 0,
		fallback_stamina = 0,
	},
	[VAPE_ITEM_ID] = {
		kind = "vape",
		name = "Driip Vape",
		has_ember = false,
		pack_models = {},
		idle_states = { [0xC52A996F] = true },
		drop_states = { [0x1B4BF15C] = true },
		hold_states = { [0xDA31FED8] = true },
		default_idle = 0xC52A996F,
		fallback_focus_pct = 0.15,
		fallback_health = 0,
		fallback_stamina = 25.0,
	},
	[JOINT_ITEM_ID] = {
		kind = "joint",
		name = "Joint",
		has_ember = true,
		pack_models = {},
		idle_states = { [0xDAB19AE6] = true, [0xB2B2B088] = true },
		drop_states = { [0xF9D1E8D1] = true, [0x64243385] = true },
		hold_states = { [0x2FEA41C9] = true, [0x4CD59202] = true, [0x14FA30D8] = true },
		default_idle = 0xDAB19AE6,
		fallback_focus_pct = 0.25,
		fallback_health = 15,
		fallback_stamina = 20.0,
	},
}

-- Aprendizado dinâmico em runtime de estados extras (útil para Joint ou novos fumáveis)
local dynamic_idle_states: { [number]: number } = {}
local dynamic_hold_states: { [number]: { [number]: boolean } } = {}
local dynamic_drop_states: { [number]: { [number]: boolean } } = {}

-- Teclas e botões vigiados para detecção automática ao vivo de Teclado/Mouse vs Controle
local KBM_DETECT_KEYS: { string } = {
	"W", "A", "S", "D", "SPACE", "SHIFT", "CTRL", "C", "E", "F", "G", "H", "P", "Q", "R", "Z", "X",
	"TAB", "ENTER", "BACKSPACE", "ESC", "LMB", "RMB", "UP", "DOWN", "LEFT", "RIGHT", "END",
}
local PAD_DETECT_BUTTONS: { string } = {
	"A", "B", "X", "Y", "LB", "RB", "LT", "RT", "LS", "RS",
	"DPAD_UP", "DPAD_DOWN", "DPAD_LEFT", "DPAD_RIGHT", "START", "VIEW",
}

-- ============================================================================
-- Tipos e configuração persistente
-- ============================================================================

type MouthPose = {
	bone_name: string,
	ox: number,
	oy: number,
	oz: number,
	rx: number,
	ry: number,
	rz: number,
	rot_order: number,
}

type SavedConfig = {
	enabled: boolean,
	infinite_duration: boolean,
	show_prompt: boolean,
	mouth_smoke_mode: number, -- 1 = Brasa + Fumaça, 2 = Só Brasa, 3 = Desligada
	key_index: number,
	pad_index: number,
	debug_log: boolean,
	any_non_phone_item: boolean,
	known_cig_items: { [string]: boolean },
}

local DEFAULT_POSE: MouthPose = {
	bone_name = "SKEL_Head",
	ox = -0.033,
	oy = 0.114,
	oz = 0.012,
	rx = 0.0,
	ry = -43.0,
	rz = 33.0,
	rot_order = 2,
}

local DEFAULT_POSES_BY_KIND: { [string]: MouthPose } = {
	cigarette = DEFAULT_POSE,
	cigar = {
		bone_name = "SKEL_Head",
		ox = -0.033,
		oy = 0.116,
		oz = 0.012,
		rx = 0.0,
		ry = -43.0,
		rz = 33.0,
		rot_order = 2,
	},
	joint = {
		bone_name = "SKEL_Head",
		ox = -0.033,
		oy = 0.114,
		oz = 0.012,
		rx = 0.0,
		ry = -43.0,
		rz = 33.0,
		rot_order = 2,
	},
	vape = {
		bone_name = "SKEL_Head",
		ox = -0.036,
		oy = 0.172,
		oz = 0.006,
		rx = 90.0,
		ry = 0.0,
		rz = 8.0,
		rot_order = 2,
	},
}

local function get_default_pose(kind: string?): MouthPose
	local k = kind or "cigarette"
	local base = DEFAULT_POSES_BY_KIND[k] or DEFAULT_POSE
	return table.clone(base)
end

local cfg: SavedConfig = {
	enabled = true,
	infinite_duration = true,
	show_prompt = true,
	mouth_smoke_mode = 1,
	key_index = 1, -- "C"
	pad_index = 1, -- D-Pad Esquerda
	debug_log = false,
	any_non_phone_item = false,
	known_cig_items = {
		["0x3C9C3511"] = true, -- Cigarettes
		["0x2C9435B6"] = true, -- Macizo Cigar
		["0xA1DE5A95"] = true, -- Joint
		["0xDBECA8C0"] = true, -- Driip Vape
	},
}

local pose: MouthPose = table.clone(DEFAULT_POSE)
local pose_ped_model: string = ""
local pose_item_kind: string = "cigarette"

-- Estado runtime
local mode = MODE_IDLE
local elapsed_s = 0.0
local active_input_device: "kbm" | "pad" = "kbm"

type CigSession = {
	item_id: number,
	item_kind: string,
	prop_model: string,
	variant: number,
	last_state: number,
	last_hand: string,
	last_use_count: number,
	last_use_limit: number,
	last_item_count: number,
	active_since: number,
	state_entered_s: number,
}

local session: CigSession? = nil
local mouth_prop: string? = nil
local mouth_item_kind: string = "cigarette"
local mouth_bone_idx: number = -1
local mouth_ptfx_handle: number = 0
local mouth_ptfx_asset: string? = nil
local mouth_ptfx_effect: string? = nil
local mouth_ptfx_probed = false
local mouth_ptfx_next_puff_s = 0.0

local transition_started_s = 0.0
local transition_prop_candidate: string? = nil
local transition_clear_calls = 0
local transition_spawn_req: number = 0
local mouth_ptfx_logged_assets = false
type DiscardedButt = { handle: string, remove_at: number }
local discarded_butts: { DiscardedButt } = {}

local last_keepalive_s = 0.0
local last_diag_s = 0.0
local last_bone_probe_model: string = ""
local available_bones: { { name: string, idx: number } } = {}
local active_bone_choice = 1
local logged_item_info_key = ""
local manual_drop_until_s = 0.0
local last_auto_drop_block_s = 0.0
local cig_lit_ready = false
local prev_non_drop_state = 0

-- Telemetria de tragada longa e garantia de buff por tragada longa
type BuffDelta = { sa: number, hp: number, stam: number }
type PendingBuffCheck = {
	due_s: number,
	item_id: number,
	sa0: number,
	hp0: number,
	stam0: number,
	puff_dur: number,
	puff_uses: number,
}
local puff_active = false
local puff_start_s = 0.0
local puff_start_uses = 0
local puff_max_uses = 0
local puff_start_sa = 0.0
local puff_start_hp = 0
local puff_start_stam = 0.0
local hit_limit_at_s = 0.0
local sa_max_seen = 0.0
local pending_buff_check: PendingBuffCheck? = nil
local learned_item_buffs: { [number]: BuffDelta } = {}

local main_menu: any = nil
local pose_menu: any = nil

-- Estado da câmera de calibração orbital ao redor do rosto (Mouth Position)
local DEFAULT_CAM_HASH = vise.joaat("DEFAULT_SCRIPTED_CAMERA")
local INPUT_LOOK_LR_HASH = vise.joaat("INPUT_LOOK_LR")
local INPUT_LOOK_UD_HASH = vise.joaat("INPUT_LOOK_UD")
local FACE_CAM_ROT_ORDER = 2
local face_cam_handle: number? = nil
local face_cam_yaw: number = 0.0 -- radianos: direção do rosto -> câmera
local face_cam_pitch: number = 0.08 -- radianos: elevação da câmera
local face_cam_dist: number = 0.58 -- metros de distância do rosto
local face_cam_fov: number = 38.0

-- ============================================================================
-- Helpers seguros de log e chamadas nativas
-- ============================================================================

local function log_info(msg: string)
	vise.log(TAG .. " " .. msg)
end

local function log_dbg(msg: string)
	if cfg.debug_log then
		vise.log(TAG .. " [DBG] " .. msg)
	end
end

local function ncall(name: string, sig: string, ...: any): (boolean, ...any)
	return pcall(vise.native.call, name, sig, ...)
end

local function valid_handle(h: any): boolean
	return type(h) == "string" and #h == 16 and vise.native.handle_valid(h)
end

local function entity_exists(h: any): boolean
	if not valid_handle(h) then
		return false
	end
	local ok, ex = ncall("ENTITY::DOES_ENTITY_EXIST", "h->b", h)
	return ok and ex == true
end

local function get_player_ped(): string?
	local ok, ped = ncall("PLAYER::PLAYER_PED_ID", "->h")
	if ok and valid_handle(ped) and entity_exists(ped) then
		return ped
	end
	return nil
end

local function get_entity_model64(ent: string): string
	local ok, m = ncall("ENTITY::GET_ENTITY_MODEL", "h->u64", ent)
	if ok and type(m) == "string" and #m > 0 and m ~= "0x0000000000000000" then
		return m
	end
	return ""
end

local function get_entity_model32(ent: string): number
	local ok, m = ncall("ENTITY::GET_ENTITY_MODEL", "h->u32", ent)
	if ok and type(m) == "number" then
		return m
	end
	return 0
end

local function hex32(v: number): string
	if v < 0 then
		v = v + 0x100000000
	end
	return string.format("0x%08X", math.floor(v) % 0x100000000)
end

local function safe_delete_entity(ent: string?)
	if not valid_handle(ent) then
		return
	end
	local h = ent :: string
	if not entity_exists(h) then
		return
	end
	ncall("ENTITY::DETACH_ENTITY", "h,b,b->", h, false, false)
	ncall("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
	local buf = buffer.fromstring(h)
	local ok = ncall("OBJECT::DELETE_OBJECT", "buf->", buf)
	if not ok or entity_exists(h) then
		ncall("ENTITY::DELETE_ENTITY", "buf->", buffer.fromstring(h))
	end
end

-- ============================================================================
-- Persistência (vise.storage)
-- ============================================================================

local STORAGE_CFG_KEY = "infinite_cigarette_cfg_v4"

local function save_config()
	if not (vise and vise.storage and vise.storage.set) then
		return
	end
	pcall(vise.storage.set, STORAGE_CFG_KEY, {
		enabled = cfg.enabled,
		infinite_duration = cfg.infinite_duration,
		show_prompt = cfg.show_prompt,
		mouth_smoke_mode = cfg.mouth_smoke_mode,
		key_index = cfg.key_index,
		pad_index = cfg.pad_index,
		debug_log = cfg.debug_log,
		known_cig_items = cfg.known_cig_items,
	})
end

local function load_config()
	if not (vise and vise.storage and vise.storage.get) then
		return
	end
	local ok, data = pcall(vise.storage.get, STORAGE_CFG_KEY)
	if not ok or type(data) ~= "table" then
		-- Migra preferências básicas da v3 se existirem (sem migrar any_non_phone_item=true)
		ok, data = pcall(vise.storage.get, "infinite_cigarette_cfg_v3")
	end
	if not ok or type(data) ~= "table" then
		return
	end
	if type(data.enabled) == "boolean" then
		cfg.enabled = data.enabled
	end
	if type(data.infinite_duration) == "boolean" then
		cfg.infinite_duration = data.infinite_duration
	end
	if type(data.show_prompt) == "boolean" then
		cfg.show_prompt = data.show_prompt
	end
	if type(data.mouth_smoke_mode) == "number" then
		cfg.mouth_smoke_mode = math.clamp(math.floor(data.mouth_smoke_mode), 1, 3)
	end
	if type(data.key_index) == "number" then
		cfg.key_index = math.clamp(math.floor(data.key_index), 1, #KEY_CHOICES)
	end
	if type(data.pad_index) == "number" then
		cfg.pad_index = math.clamp(math.floor(data.pad_index), 1, 4)
	end
	if type(data.debug_log) == "boolean" then
		cfg.debug_log = data.debug_log
	end
	-- Garante que todos os 4 fumáveis oficiais estejam sempre habilitados
	cfg.any_non_phone_item = false
	cfg.known_cig_items["0x3C9C3511"] = true
	cfg.known_cig_items["0x2C9435B6"] = true
	cfg.known_cig_items["0xA1DE5A95"] = true
	cfg.known_cig_items["0xDBECA8C0"] = true
end

local function pose_storage_key(ped_model: string, item_kind: string): string
	if item_kind == "vape" then
		return "infinite_cigarette_pose_v3_" .. ped_model .. "_vape"
	end
	if item_kind == "" or item_kind == "cigarette" then
		return "infinite_cigarette_pose_v4_" .. ped_model
	end
	return "infinite_cigarette_pose_v4_" .. ped_model .. "_" .. item_kind
end

local function save_pose()
	if pose_ped_model == "" or not (vise and vise.storage and vise.storage.set) then
		return
	end
	pcall(vise.storage.set, pose_storage_key(pose_ped_model, pose_item_kind), {
		bone_name = pose.bone_name,
		ox = pose.ox,
		oy = pose.oy,
		oz = pose.oz,
		rx = pose.rx,
		ry = pose.ry,
		rz = pose.rz,
		rot_order = pose.rot_order,
	})
	log_info(string.format(
		"Pose salva (%s): ox=%.3f oy=%.3f oz=%.3f rx=%.0f ry=%.0f rz=%.0f bone=%s",
		pose_item_kind, pose.ox, pose.oy, pose.oz, pose.rx, pose.ry, pose.rz, pose.bone_name
	))
end

local function load_pose_for_model(ped_model: string, item_kind: string?)
	local kind = item_kind or pose_item_kind or "cigarette"
	if ped_model == "" or (ped_model == pose_ped_model and kind == pose_item_kind) then
		return
	end
	pose_ped_model = ped_model
	pose_item_kind = kind
	pose = get_default_pose(kind)
	if not (vise and vise.storage and vise.storage.get) then
		return
	end
	local ok, data = pcall(vise.storage.get, pose_storage_key(ped_model, kind))
	if ok and type(data) == "table" then
		if type(data.bone_name) == "string" then
			pose.bone_name = data.bone_name
		end
		if type(data.ox) == "number" then
			pose.ox = data.ox
		end
		if type(data.oy) == "number" then
			pose.oy = data.oy
		end
		if type(data.oz) == "number" then
			pose.oz = data.oz
		end
		if type(data.rx) == "number" then
			pose.rx = data.rx
		end
		if type(data.ry) == "number" then
			pose.ry = data.ry
		end
		if type(data.rz) == "number" then
			pose.rz = data.rz
		end
		if type(data.rot_order) == "number" then
			pose.rot_order = math.clamp(math.floor(data.rot_order), 0, 5)
		end
		log_dbg("Pose carregada para ped " .. ped_model .. " (" .. kind .. ") bone=" .. pose.bone_name)
	end
end

-- ============================================================================
-- Detecção ao vivo de dispositivo de entrada (Teclado/Mouse vs Controle)
-- ============================================================================

local function current_key_name(): string
	return KEY_CHOICES[cfg.key_index] or "C"
end

local function update_active_input_device()
	if not has_pad_api() then
		active_input_device = "kbm"
		return
	end

	local pad_ok = vise.input.pad_connected()
	if not pad_ok then
		active_input_device = "kbm"
		return
	end

	if has_pad_axis_api() then
		if math.abs(vise.input.pad_axis("LX")) > 0.22
			or math.abs(vise.input.pad_axis("LY")) > 0.22
			or math.abs(vise.input.pad_axis("RX")) > 0.22
			or math.abs(vise.input.pad_axis("RY")) > 0.22
			or vise.input.pad_axis("LT") > 0.20
			or vise.input.pad_axis("RT") > 0.20 then
			active_input_device = "pad"
			return
		end
	end

	for _, btn in ipairs(PAD_DETECT_BUTTONS) do
		if vise.input.pad_is_down(btn) then
			active_input_device = "pad"
			return
		end
	end

	if has_key_api() then
		local mod_key = current_key_name()
		if vise.input.is_down(mod_key) then
			active_input_device = "kbm"
			return
		end
		for _, k in ipairs(KBM_DETECT_KEYS) do
			if vise.input.is_down(k) then
				active_input_device = "kbm"
				return
			end
		end
	end

	-- Sincroniza também com o último dispositivo detectado pelo ui_kit durante menus
	if UI ~= nil and UI.input ~= nil and type(UI.input.device) == "function" and ui_is_busy() then
		local dev = UI.input.device()
		if dev == "keyboard" then
			active_input_device = "kbm"
		elseif dev == "pad" then
			active_input_device = "pad"
		end
	end
end

-- ============================================================================
-- Ossos da cabeça / boca
-- ============================================================================

local function resolve_bone_index(ped: string, bone_name: string): number
	local ok_u, idx_u = ncall("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, vise.joaat(bone_name))
	if ok_u and type(idx_u) == "number" and idx_u >= 0 then
		return idx_u
	end
	local ok_s, idx_s = ncall("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,str->i32", ped, bone_name)
	if ok_s and type(idx_s) == "number" and idx_s >= 0 then
		return idx_s
	end
	if bone_name == "SKEL_Head" then
		local ok_t, idx_t = ncall("PED::GET_PED_BONE_INDEX", "h,i32->i32", ped, HEAD_BONE_TAG)
		if ok_t and type(idx_t) == "number" and idx_t >= 0 then
			return idx_t
		end
	end
	return -1
end

local function probe_mouth_bones(ped: string)
	local m = get_entity_model64(ped)
	if m == "" or m == last_bone_probe_model then
		return
	end
	last_bone_probe_model = m
	available_bones = {}
	local found_names: { string } = {}
	for _, bname in ipairs(MOUTH_BONE_CANDIDATES) do
		local idx = resolve_bone_index(ped, bname)
		if idx >= 0 then
			table.insert(available_bones, { name = bname, idx = idx })
			table.insert(found_names, string.format("%s(%d)", bname, idx))
		end
	end
	if #available_bones == 0 then
		local fallback = resolve_bone_index(ped, "SKEL_Head")
		table.insert(available_bones, { name = "SKEL_Head", idx = fallback })
		table.insert(found_names, string.format("SKEL_Head(%d)", fallback))
	end
	active_bone_choice = 1
	for i, entry in ipairs(available_bones) do
		if entry.name == pose.bone_name then
			active_bone_choice = i
			break
		end
	end
	log_dbg("Ossos de cabeça/boca detectados para ped " .. m .. ": " .. table.concat(found_names, ", "))
end

local function get_active_mouth_bone(ped: string): number
	probe_mouth_bones(ped)
	local idx = resolve_bone_index(ped, pose.bone_name)
	if idx >= 0 then
		return idx
	end
	if #available_bones > 0 then
		return available_bones[1].idx
	end
	return resolve_bone_index(ped, "SKEL_Head")
end

-- ============================================================================
-- Detecção de Item Interaction e Cigarro
-- ============================================================================

local function is_phone_entity(ped: string, ent: string?): boolean
	if not valid_handle(ent) then
		return false
	end
	local ok_pm, phone_model = ncall("MOBILE::_GET_MOBILE_PHONE_MODEL_FOR_PED", "h->u32", ped)
	if not ok_pm or type(phone_model) ~= "number" or phone_model == 0 then
		return false
	end
	return get_entity_model32(ent :: string) == phone_model
end

local function find_held_item_prop(ped: string): (string?, string)
	local ok_tp, tprop = ncall("TASK::_GET_ITEM_INTERACTION_PROP_ENTITY", "h,i32->h", ped, 0)
	if ok_tp and valid_handle(tprop) and entity_exists(tprop) then
		return tprop, "task"
	end
	local ok_r, rprop = ncall("ENTITY::_GET_ENTITY_ATTACHED_TO_PED_RIGHT_HAND", "h->h", ped)
	if ok_r and valid_handle(rprop) and entity_exists(rprop) then
		return rprop, "right"
	end
	local ok_l, lprop = ncall("ENTITY::_GET_ENTITY_ATTACHED_TO_PED_LEFT_HAND", "h->h", ped)
	if ok_l and valid_handle(lprop) and entity_exists(lprop) then
		return lprop, "left"
	end
	return nil, "none"
end

local function is_running_item_interaction(ped: string): boolean
	local ok, running = ncall("TASK::IS_PED_RUNNING_TASK_ITEM_INTERACTION", "h,b->b", ped, false)
	if ok and running == true then
		return true
	end
	local ok2, running2 = ncall("TASK::_IS_PED_RUNNING_ITEM_USE_TASK", "h,b->b", ped, false)
	return ok2 and running2 == true
end

local function read_interaction_telemetry(ped: string, prop: string?): (number, number, number, number, number, number, number)
	local item_id = 0
	local state_hash = 0
	local variant = 0
	local item_count = -1
	local use_count = -1
	local use_limit = -1
	local use_ratio = -1.0

	local ok_id, id_val = ncall("TASK::GET_ITEM_INTERACTION_ITEM_ID", "h,b->u32", ped, false)
	if ok_id and type(id_val) == "number" and id_val ~= 0 then
		item_id = id_val
	else
		local ok_id2, id_val2 = ncall("TASK::GET_ITEM_INTERACTION_ITEM_ID", "h,b->u32", ped, true)
		if ok_id2 and type(id_val2) == "number" and id_val2 ~= 0 then
			item_id = id_val2
		end
	end

	local ok_st, st_val = ncall("TASK::GET_ITEM_INTERACTION_STATE", "h->u32", ped)
	if ok_st and type(st_val) == "number" then
		state_hash = st_val
	end

	local ok_var, var_val = ncall("TASK::_GET_CURRENT_ITEM_INTERACTION_VARIANT", "h->u32", ped)
	if ok_var and type(var_val) == "number" then
		variant = var_val
	end

	local ok_cnt, cnt_val = ncall("TASK::_GET_ITEM_INTERACTION_ITEM_COUNT", "h,b->i32", ped, false)
	if ok_cnt and type(cnt_val) == "number" then
		item_count = cnt_val
	end

	if prop ~= nil and entity_exists(prop) then
		if item_id == 0 then
			local ok_oh, oh = ncall("ENTITY::_GET_OBJECT_ITEM_HASH", "h->u32", prop)
			if ok_oh and type(oh) == "number" and oh ~= 0 then
				item_id = oh
			end
		end
		if item_id == 0 then
			local ok_ot, ot = ncall("OBJECT::_GET_OBJECT_ITEM_TYPE_HASH", "h->u32", prop)
			if ok_ot and type(ot) == "number" and ot ~= 0 then
				item_id = ot
			end
		end
		local ok_uc, uc = ncall("OBJECT::_GET_ENTITY_ITEM_USE_COUNT", "h->i32", prop)
		if ok_uc and type(uc) == "number" then
			use_count = uc
		end
		local ok_ul, ul = ncall("OBJECT::_GET_ENTITY_ITEM_USE_LIMIT", "h->i32", prop)
		if ok_ul and type(ul) == "number" then
			use_limit = ul
		end
		local ok_ur, ur = ncall("OBJECT::_GET_ENTITY_ITEM_USE_RATIO", "h->f32", prop)
		if ok_ur and type(ur) == "number" then
			use_ratio = ur
		end
	end

	return item_id, state_hash, variant, item_count, use_count, use_limit, use_ratio
end

local function get_smokeable_def(item_id: number): SmokeableDef?
	return SMOKEABLES[item_id]
end

local function is_pack_model(item_id: number, prop_model: string): boolean
	if prop_model == "" then
		return false
	end
	if prop_model == CIGARETTE_PACK_MODEL then
		return true
	end
	local def = SMOKEABLES[item_id]
	return def ~= nil and def.pack_models[prop_model] == true
end

local function is_idle_state_for(item_id: number, st: number): boolean
	if st == 0 then
		return false
	end
	local def = SMOKEABLES[item_id]
	if def ~= nil and def.idle_states[st] == true then
		return true
	end
	return dynamic_idle_states[item_id] == st
end

local function is_drop_state_for(item_id: number, st: number): boolean
	if st == 0 then
		return false
	end
	local def = SMOKEABLES[item_id]
	if def ~= nil and def.drop_states[st] == true then
		return true
	end
	local dmap = dynamic_drop_states[item_id]
	return dmap ~= nil and dmap[st] == true
end

local function is_hold_smoke_state_for(item_id: number, st: number): boolean
	if st == 0 then
		return false
	end
	local def = SMOKEABLES[item_id]
	if def ~= nil and def.hold_states[st] == true then
		return true
	end
	local hmap = dynamic_hold_states[item_id]
	return hmap ~= nil and hmap[st] == true
end

local function get_idle_state_for(item_id: number): number
	if dynamic_idle_states[item_id] ~= nil and dynamic_idle_states[item_id] ~= 0 then
		return dynamic_idle_states[item_id]
	end
	local def = SMOKEABLES[item_id]
	if def ~= nil then
		return def.default_idle
	end
	return CIGARETTE_STATE_IDLE
end

local function is_cigarette_session(ped: string, prop: string?, item_id: number): boolean
	if is_phone_entity(ped, prop) then
		return false
	end
	if item_id ~= 0 then
		if SMOKEABLES[item_id] ~= nil or cfg.known_cig_items[hex32(item_id)] == true then
			return true
		end
	end
	-- Caso transitório: logo ao abrir o maço de cigarro antes de item_id popular
	if item_id == 0 and prop ~= nil then
		local m = get_entity_model64(prop)
		if m == CIGARETTE_PACK_MODEL or m == CIGARETTE_LIT_MODEL
			or m == "0x062C98419A15F437" -- Driip Vape
			or m == "0xC3FD797A0FA6A16C" -- Macizo Cigar
		then
			return true
		end
	end
	return false
end

-- ============================================================================
-- Brasa suave + PTFX auxiliar de fumaça na boca
-- ============================================================================

local function stop_mouth_ptfx()
	if mouth_ptfx_handle ~= 0 then
		ncall("GRAPHICS::STOP_PARTICLE_FX_LOOPED", "i32,b->", mouth_ptfx_handle, false)
		ncall("GRAPHICS::REMOVE_PARTICLE_FX", "i32->", mouth_ptfx_handle)
		mouth_ptfx_handle = 0
	end
end

local function draw_mouth_ember_light(ped: string, prop: string, dt: number)
	if cfg.mouth_smoke_mode == 3 or mouth_item_kind == "vape" then
		return
	end
	local ok_p, px, py, pz = ncall("ENTITY::GET_ENTITY_COORDS", "h,b->v3", prop, true)
	if not ok_p or type(px) ~= "number" then
		return
	end

	local bone_idx = if mouth_bone_idx >= 0 then mouth_bone_idx else get_active_mouth_bone(ped)
	local ok_h, hx, hy, hz = ncall("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, bone_idx)
	local dx, dy, dz = 0.0, 0.0, 0.0
	if ok_h and type(hx) == "number" then
		local vx, vy, vz = px - hx, py - hy, pz - hz
		local mag = math.sqrt(vx * vx + vy * vy + vz * vz)
		if mag > 0.005 then
			dx = (vx / mag) * 0.045
			dy = (vy / mag) * 0.045
			dz = (vz / mag) * 0.045 - 0.008
		end
	end

	local vcx, vcy, vcz = 0.0, 0.0, 0.0
	local ok_v, ex, ey, ez = ncall("ENTITY::GET_ENTITY_VELOCITY", "h,i32->v3", ped, -1)
	if ok_v and type(ex) == "number" then
		local lead = math.clamp(if dt > 0 then dt * 2.0 else 0.033, 0.016, 0.06)
		vcx, vcy, vcz = ex * lead, ey * lead, ez * lead
	end

	local tx, ty, tz = px + dx + vcx, py + dy + vcy, pz + dz + vcz
	local pulse = 0.5 + 0.5 * math.sin(elapsed_s * 3.5)
	local intensity = 0.045 + pulse * 0.035
	ncall("GRAPHICS::DRAW_LIGHT_WITH_RANGE", "v3,i32,i32,i32,f32,f32->", tx, ty, tz, 255, 62, 10, 0.065, intensity)
end

local function ensure_mouth_smoke(ped: string, prop: string, dt: number)
	if cfg.mouth_smoke_mode == 3 then
		stop_mouth_ptfx()
		return
	end

	draw_mouth_ember_light(ped, prop, dt)

	if cfg.mouth_smoke_mode == 2 then
		stop_mouth_ptfx()
		return
	end

	if mouth_ptfx_handle ~= 0 then
		local ok_ex, ex = ncall("GRAPHICS::DOES_PARTICLE_FX_LOOPED_EXIST", "i32->b", mouth_ptfx_handle)
		if ok_ex and ex == true then
			return
		end
		mouth_ptfx_handle = 0
	end

	if not mouth_ptfx_probed then
		mouth_ptfx_probed = true
		for _, asset in ipairs(SMOKE_PTFX_ASSETS) do
			ncall("STREAMING::REQUEST_NAMED_PTFX_ASSET", "u32->", vise.joaat(asset))
		end
	end

	if elapsed_s < mouth_ptfx_next_puff_s then
		return
	end
	mouth_ptfx_next_puff_s = elapsed_s + 1.5

	if mouth_ptfx_asset ~= nil and mouth_ptfx_effect ~= nil then
		local asset_h = vise.joaat(mouth_ptfx_asset :: string)
		local ok_ld, loaded = ncall("STREAMING::HAS_NAMED_PTFX_ASSET_LOADED", "u32->b", asset_h)
		if ok_ld and loaded == true then
			ncall("GRAPHICS::USE_PARTICLE_FX_ASSET", "u32->", asset_h)
			local eff_scale = 0.05
			for _, item in ipairs(SMOKE_PTFX_EFFECTS) do
				if item.name == mouth_ptfx_effect then
					eff_scale = item.scale
					break
				end
			end
			local ok_fx, h = ncall(
				"GRAPHICS::_START_PTFX_LOOPED_ON_ENTITY",
				"u32,h,v3,v3,f32,b,b,b,b,i32->i32",
				vise.joaat(mouth_ptfx_effect :: string),
				prop,
				0.0, 0.045, 0.0,
				0.0, 0.0, 0.0,
				eff_scale,
				false, false, false, false, 0
			)
			if ok_fx and type(h) == "number" and h > 0 then
				mouth_ptfx_handle = h
				return
			end
		end
	end

	local loaded_assets: { string } = {}
	for _, asset in ipairs(SMOKE_PTFX_ASSETS) do
		local asset_h = vise.joaat(asset)
		local ok_ld, loaded = ncall("STREAMING::HAS_NAMED_PTFX_ASSET_LOADED", "u32->b", asset_h)
		if ok_ld and loaded == true then
			table.insert(loaded_assets, asset)
			ncall("GRAPHICS::USE_PARTICLE_FX_ASSET", "u32->", asset_h)
			for _, item in ipairs(SMOKE_PTFX_EFFECTS) do
				local ok_fx, h = ncall(
					"GRAPHICS::_START_PTFX_LOOPED_ON_ENTITY",
					"u32,h,v3,v3,f32,b,b,b,b,i32->i32",
					vise.joaat(item.name),
					prop,
					0.0, 0.045, 0.0,
					0.0, 0.0, 0.0,
					item.scale,
					false, false, false, false, 0
				)
				if ok_fx and type(h) == "number" and h > 0 then
					mouth_ptfx_handle = h
					mouth_ptfx_asset = asset
					mouth_ptfx_effect = item.name
					log_info(string.format("PTFX de fumaça na boca ativo: %s / %s (scale=%.3f, handle=%d)", asset, item.name, item.scale, h))
					return
				end
			end
		end
	end

	if not mouth_ptfx_logged_assets then
		mouth_ptfx_logged_assets = true
		log_dbg("PTFX assets carregados: " .. (if #loaded_assets > 0 then table.concat(loaded_assets, ", ") else "nenhum ainda"))
	end
end

-- ============================================================================
-- Anexar / Atualizar / Descartar Cigarro na Boca
-- ============================================================================

local function attach_prop_to_mouth(ped: string, prop: string): boolean
	if not entity_exists(prop) then
		return false
	end
	local bone_idx = get_active_mouth_bone(ped)
	mouth_bone_idx = bone_idx

	ncall("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", prop, true, true)
	ncall("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", prop, false, false, false)
	ncall("ENTITY::DETACH_ENTITY", "h,b,b->", prop, false, false)

	-- GTA VI 1.0.2.1 ENTITY::ATTACH_ENTITY_TO_ENTITY recebe ângulos em RADIANOS (ZXY)
	local ok = ncall(
		"ENTITY::ATTACH_ENTITY_TO_ENTITY",
		"h,h,i32,v3,v3,b,b,b,b,i32->",
		prop,
		ped,
		bone_idx,
		pose.ox, pose.oy, pose.oz,
		math.rad(pose.rx), math.rad(pose.ry), math.rad(pose.rz),
		false, false, false, false,
		pose.rot_order
	)

	local ok_att, is_att = ncall("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY", "h,h->b", prop, ped)
	if ok and ok_att and is_att == true then
		return true
	end
	log_dbg(string.format("Attach na boca retornou ok=%s attached=%s bone=%d", tostring(ok), tostring(is_att), bone_idx))
	return ok
end

local function reattach_mouth_prop_live()
	if mode ~= MODE_MOUTH then
		return
	end
	local ped = get_player_ped()
	if ped ~= nil and mouth_prop ~= nil and entity_exists(mouth_prop) then
		attach_prop_to_mouth(ped, mouth_prop)
	end
end

local function clear_mouth_cigarette(delete_prop: boolean)
	stop_mouth_ptfx()
	if transition_spawn_req > 0 then
		ncall("VISE::_CREATE_RELEASE", "u32->", transition_spawn_req)
		transition_spawn_req = 0
	end
	if delete_prop and mouth_prop ~= nil then
		safe_delete_entity(mouth_prop)
	end
	mouth_prop = nil
	mouth_bone_idx = -1
end

local function start_put_in_mouth(ped: string)
	if mode ~= MODE_HAND or session == nil then
		return
	end
	local s = session :: CigSession
	mouth_item_kind = s.item_kind
	local pmodel_now = get_entity_model64(ped)
	if pmodel_now ~= "" then
		load_pose_for_model(pmodel_now, mouth_item_kind)
	end
	if s.item_id ~= 0 then
		cfg.known_cig_items[hex32(s.item_id)] = true
		save_config()
	end

	local prop: string? = nil
	local ok_take, taken = ncall("TASK::_TAKE_ITEM_INTERACTION_ENTITY", "h,b->h", ped, false)
	if ok_take and valid_handle(taken) and entity_exists(taken) then
		prop = taken
		log_dbg("Prop tomado via _TAKE_ITEM_INTERACTION_ENTITY (model=" .. get_entity_model64(taken) .. ")")
	else
		local held, where = find_held_item_prop(ped)
		if held ~= nil then
			prop = held
			log_dbg("Prop capturado da mão (" .. where .. ", model=" .. get_entity_model64(held) .. ")")
		end
	end

	if prop ~= nil then
		local m = get_entity_model64(prop)
		if m ~= "" then
			s.prop_model = m
		end
		ncall("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", prop, true, true)
		ncall("ENTITY::DETACH_ENTITY", "h,b,b->", prop, false, false)
	end

	ncall("TASK::_TASK_CLEAR_ITEM_INTERACTION", "h,b,b,b->h", ped, false, true, false)

	transition_prop_candidate = prop
	transition_started_s = elapsed_s
	transition_clear_calls = 1
	transition_spawn_req = 0
	mode = MODE_TO_MOUTH

	log_info(string.format(
		"Colocando cigarro na boca (item=%s, model=%s, state=%s)",
		hex32(s.item_id),
		if s.prop_model ~= "" then s.prop_model else "none",
		hex32(s.last_state)
	))
end

local function spawn_fallback_mouth_prop(ped: string, model_hash64: string)
	if model_hash64 == "" or transition_spawn_req > 0 then
		return
	end
	if not native_exists("VISE::_CREATE_OBJECT_TRACKED") or not native_exists("VISE::_CREATE_RESULT") then
		return
	end
	local ok_pos, x, y, z = ncall("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
	if not ok_pos or type(x) ~= "number" then
		return
	end
	local ok_req, req_id = ncall("VISE::_CREATE_OBJECT_TRACKED", "u64,v3,b->u32", model_hash64, x, y, z + 1.4, false)
	if ok_req and type(req_id) == "number" and req_id > 0 then
		transition_spawn_req = req_id
		log_dbg(string.format("Fallback spawn req=%d model=%s", req_id, model_hash64))
	end
end

local function tick_to_mouth(ped: string)
	local s = session
	if s == nil then
		mode = MODE_IDLE
		return
	end

	local running = is_running_item_interaction(ped)
	if running and transition_clear_calls < 6 and (elapsed_s - transition_started_s) < 0.8 then
		transition_clear_calls += 1
		ncall("TASK::_TASK_CLEAR_ITEM_INTERACTION", "h,b,b,b->h", ped, false, true, false)
	end

	if transition_spawn_req > 0 then
		local ok_res, st, handle = ncall("VISE::_CREATE_RESULT", "u32->i32,h", transition_spawn_req)
		if not ok_res or st == SPAWN_FAILED then
			ncall("VISE::_CREATE_RELEASE", "u32->", transition_spawn_req)
			transition_spawn_req = 0
			mode = MODE_IDLE
			return
		elseif st == SPAWN_READY and valid_handle(handle) then
			ncall("VISE::_CREATE_RELEASE", "u32->", transition_spawn_req)
			transition_spawn_req = 0
			mouth_prop = handle
			if attach_prop_to_mouth(ped, handle) then
				mode = MODE_MOUTH
				safe_notify(L().notify_in_mouth)
				log_info("Cigarro preso na boca (via prop recriado).")
			else
				safe_delete_entity(handle)
				mouth_prop = nil
				mode = MODE_IDLE
			end
			return
		elseif st == SPAWN_PENDING then
			if (elapsed_s - transition_started_s) > 4.0 then
				ncall("VISE::_CREATE_RELEASE", "u32->", transition_spawn_req)
				transition_spawn_req = 0
				mode = MODE_IDLE
			end
			return
		end
	end

	if (elapsed_s - transition_started_s) < 0.18 and running then
		return
	end

	if transition_prop_candidate ~= nil and entity_exists(transition_prop_candidate) then
		local prop = transition_prop_candidate :: string
		transition_prop_candidate = nil
		mouth_prop = prop
		if attach_prop_to_mouth(ped, prop) then
			mode = MODE_MOUTH
			safe_notify(L().notify_in_mouth)
			log_info(string.format("Cigarro nativo preso na boca! (bone=%s idx=%d)", pose.bone_name, mouth_bone_idx))
			return
		end
	end

	if s.prop_model ~= "" then
		spawn_fallback_mouth_prop(ped, s.prop_model)
		return
	end

	mode = MODE_IDLE
end

local function discard_mouth_cigarette(ped: string)
	if mode ~= MODE_MOUTH and mouth_prop == nil then
		return
	end

	stop_mouth_ptfx()

	if mouth_prop ~= nil and entity_exists(mouth_prop) then
		local prop = mouth_prop :: string
		ncall("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", prop, true, true, true)
		ncall("ENTITY::DETACH_ENTITY", "h,b,b->", prop, true, true)
		local ok_fwd, fx, fy, _fz = ncall("ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", ped)
		if ok_fwd and type(fx) == "number" then
			ncall("ENTITY::SET_ENTITY_VELOCITY", "h,v3->", prop, fx * 1.1, fy * 1.1, 0.35)
		end
		table.insert(discarded_butts, { handle = prop, remove_at = elapsed_s + 10.0 })
		log_info("Cigarro da boca descartado no chão.")
	end

	mouth_prop = nil
	mouth_bone_idx = -1
	session = nil
	mode = MODE_IDLE
end

local function cleanup_discarded_butts(force_all: boolean)
	local i = 1
	while i <= #discarded_butts do
		local entry = discarded_butts[i]
		if force_all or elapsed_s >= entry.remove_at or not entity_exists(entry.handle) then
			safe_delete_entity(entry.handle)
			table.remove(discarded_butts, i)
		else
			i += 1
		end
	end
end

-- ============================================================================
-- Leitura e garantia de Buff por tragada longa (Focus / Health / Stamina)
-- ============================================================================

local function read_player_buff_stats(ped: string): (number, number, number)
	local sa = 0.0
	local ok_sa, v_sa = ncall("PLAYER::_GET_PLAYER_SPECIAL_ABILITY_METER", "h,i32->f32", ped, 0)
	if ok_sa and type(v_sa) == "number" and v_sa == v_sa then
		sa = v_sa
		if sa > sa_max_seen then
			sa_max_seen = sa
		end
	end

	local hp = 0
	local ok_hp, v_hp = ncall("ENTITY::GET_ENTITY_HEALTH", "h->i32", ped)
	if ok_hp and type(v_hp) == "number" then
		hp = v_hp
	end

	local stam = 0.0
	local ok_st, v_st = ncall("PED::_GET_PED_STAMINA", "h->f32", ped)
	if ok_st and type(v_st) == "number" and v_st == v_st then
		stam = v_st
	end

	return sa, hp, stam
end

local function apply_smokeable_buff_fallback(ped: string, item_id: number, sa_now: number, hp_now: number)
	local learned = learned_item_buffs[item_id]
	if learned ~= nil then
		if learned.sa > 0.005 then
			ncall("PLAYER::_CHANGE_PED_SPECIAL_ABILITY_METER", "h,i32,f32,b,b->", ped, 0, learned.sa, true, false)
		end
		if learned.hp >= 1 then
			local ok_m, max_hp = ncall("ENTITY::GET_ENTITY_MAX_HEALTH", "h,b->i32", ped, false)
			local cap = if ok_m and type(max_hp) == "number" and max_hp > 0 then max_hp else 200
			if hp_now > 0 and hp_now < cap then
				local new_hp = math.min(cap, math.floor(hp_now + learned.hp))
				ncall("ENTITY::SET_ENTITY_HEALTH", "h,i32,u64,u64,b,b->", ped, new_hp, "0x0000000000000000", "0x0000000000000000", false, false)
			end
		end
		if learned.stam > 0.5 then
			ncall("PED::CHANGE_PED_STAMINA", "h,f32->b", ped, learned.stam)
		end
		log_dbg(string.format(
			"Buff nativo reaplicado na tragada longa (item=%s): +Focus=%.3f +HP=%d +Stam=%.1f",
			hex32(item_id), learned.sa, learned.hp, learned.stam
		))
		return
	end

	local def = get_smokeable_def(item_id)
	if def == nil then
		return
	end

	-- Detecta automaticamente a escala do medidor de Focus (0..1 normalizado vs 0..25+ do GTA VI)
	local scale = if sa_max_seen > 1.5 or sa_now > 1.5 then math.max(25.0, sa_max_seen) elseif sa_max_seen > 0.001 then 1.0 else 25.0
	local delta_sa = def.fallback_focus_pct * scale
	if delta_sa > 0 then
		ncall("PLAYER::_CHANGE_PED_SPECIAL_ABILITY_METER", "h,i32,f32,b,b->", ped, 0, delta_sa, true, false)
	end
	if def.fallback_health > 0 then
		local ok_m, max_hp = ncall("ENTITY::GET_ENTITY_MAX_HEALTH", "h,b->i32", ped, false)
		local cap = if ok_m and type(max_hp) == "number" and max_hp > 0 then max_hp else 200
		if hp_now > 0 and hp_now < cap then
			local new_hp = math.min(cap, math.floor(hp_now + def.fallback_health))
			ncall("ENTITY::SET_ENTITY_HEALTH", "h,i32,u64,u64,b,b->", ped, new_hp, "0x0000000000000000", "0x0000000000000000", false, false)
		end
	end
	if def.fallback_stamina > 0 then
		ncall("PED::CHANGE_PED_STAMINA", "h,f32->b", ped, def.fallback_stamina)
	end
	log_dbg(string.format(
		"Buff de tragada longa aplicado (%s): +Focus=%.3f (scale=%.0f) +HP=%d +Stam=%.1f",
		def.name, delta_sa, scale, def.fallback_health, def.fallback_stamina
	))
end

local function schedule_long_puff_buff_check(item_id: number)
	if not puff_active then
		return
	end
	local dur = elapsed_s - puff_start_s
	local uses_gained = puff_max_uses - puff_start_uses
	if dur >= 1.15 or uses_gained >= 2 then
		pending_buff_check = {
			due_s = elapsed_s + 0.28,
			item_id = item_id,
			sa0 = puff_start_sa,
			hp0 = puff_start_hp,
			stam0 = puff_start_stam,
			puff_dur = dur,
			puff_uses = uses_gained,
		}
	end
	puff_active = false
	hit_limit_at_s = 0.0
end

local function tick_pending_buff_check(ped: string)
	local chk = pending_buff_check
	if chk == nil or elapsed_s < chk.due_s then
		return
	end
	pending_buff_check = nil

	local sa1, hp1, stam1 = read_player_buff_stats(ped)
	local d_sa = sa1 - chk.sa0
	local d_hp = hp1 - chk.hp0
	local d_st = stam1 - chk.stam0

	log_dbg(string.format(
		"Verificação de buff pós-tragada longa (item=%s, dur=%.2fs, uses=+%d): Focus %.3f->%.3f (d=%.3f) | HP %d->%d | Stam %.1f->%.1f",
		hex32(chk.item_id), chk.puff_dur, chk.puff_uses, chk.sa0, sa1, d_sa, chk.hp0, hp1, chk.stam0, stam1
	))

	-- Se o jogo já concedeu buff nativamente nessa tragada longa, apenas aprende o delta exato e não duplica!
	if d_sa > 0.01 or d_hp >= 2 or d_st > 1.0 then
		learned_item_buffs[chk.item_id] = {
			sa = math.max(0.0, d_sa),
			hp = math.max(0, d_hp),
			stam = math.max(0.0, d_st),
		}
		return
	end

	-- O motor nativo não concedeu o buff nesta tragada longa (ex.: 2ª+ tragada longa no mesmo item) -> reaplica!
	apply_smokeable_buff_fallback(ped, chk.item_id, sa1, hp1)
end

-- ============================================================================
-- Manutenção de Duração Infinita (todos os fumáveis + preservação do buff!)
-- ============================================================================

local function is_manual_drop_down(): boolean
	if ui_is_busy() then
		return false
	end
	if has_key_api() then
		if vise.input.is_down("R") or vise.input.is_down("BACKSPACE") then
			return true
		end
	end
	if has_pad_api() and vise.input.pad_connected() then
		if vise.input.pad_is_down("CIRCLE") or vise.input.pad_is_down("B") then
			return true
		end
	end
	local ok_b, p_b = ncall("PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, 0xB2F377E8)
	if ok_b and p_b == true then
		return true
	end
	local ok_r, p_r = ncall("PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, 0xE30CD707)
	if ok_r and p_r == true then
		return true
	end
	return false
end

local function reset_smokeable_to_idle(ped: string, item_id: number, reason: string)
	local idle_st = get_idle_state_for(item_id)
	ncall("TASK::_OVERRIDE_PED_ITEM_INTERACTION_ITEM_AMOUNT", "h,i32->", ped, 1)
	ncall("TASK::_REQUEST_TASK_INTERACTION_STATE_TRANSITION", "h,u32,b->b", ped, idle_st, true)
	ncall("TASK::_SET_ITEM_INTERACTION_STATE", "h,u32,f32->", ped, idle_st, -1.0)
	log_dbg(string.format("Retorno suave para IDLE (%s) | item=%s -> state=%s", reason, hex32(item_id), hex32(idle_st)))
end

local function maintain_infinite_cigarette(ped: string, prop: string?, s: CigSession)
	if not cfg.infinite_duration then
		return
	end

	if is_manual_drop_down() then
		manual_drop_until_s = elapsed_s + 2.0
	end

	local item_id = s.item_id
	local st = s.last_state
	local is_drop = is_drop_state_for(item_id, st)
	local is_idle = is_idle_state_for(item_id, st)
	local is_hold = is_hold_smoke_state_for(item_id, st)

	if st ~= 0 and not is_drop then
		prev_non_drop_state = st
	end

	-- 1. Bloqueia descarte automático pós-tragada longa (preserva DROP manual!)
	if is_drop then
		if elapsed_s > manual_drop_until_s and (elapsed_s - last_auto_drop_block_s) >= 0.10 then
			local came_from_puff = puff_active
				or is_hold_smoke_state_for(item_id, prev_non_drop_state)
				or (s.last_use_limit > 1 and s.last_use_count >= s.last_use_limit)
			if came_from_puff then
				last_auto_drop_block_s = elapsed_s
				schedule_long_puff_buff_check(item_id)
				reset_smokeable_to_idle(ped, item_id, "auto-drop pós-tragada interceptado")
			end
		else
			puff_active = false
			hit_limit_at_s = 0.0
		end
		return
	end

	if st == 0 then
		puff_active = false
		hit_limit_at_s = 0.0
		return
	end

	-- 2. Início/progresso natural de tragada (NÃO reseta 2->1 no meio da tragada para deixar o buff nativo disparar!)
	if is_hold then
		if not puff_active then
			local sa0, hp0, stam0 = read_player_buff_stats(ped)
			puff_active = true
			puff_start_s = elapsed_s
			puff_start_uses = math.max(0, s.last_use_count)
			puff_max_uses = puff_start_uses
			puff_start_sa = sa0
			puff_start_hp = hp0
			puff_start_stam = stam0
			hit_limit_at_s = 0.0
		elseif s.last_use_count > puff_max_uses then
			puff_max_uses = s.last_use_count
		end

		-- Deixa use_count subir naturalmente durante a tragada longa; protege apenas ao atingir o limite!
		if s.last_use_limit > 1 then
			local def = get_smokeable_def(item_id)
			local has_known_drop = (def ~= nil and next(def.drop_states) ~= nil)
			local limit_guard = if has_known_drop then s.last_use_limit else math.max(2, s.last_use_limit - 1)
			if s.last_use_count >= limit_guard then
				if hit_limit_at_s == 0.0 then
					hit_limit_at_s = elapsed_s
				elseif (elapsed_s - hit_limit_at_s) >= 0.16 then
					schedule_long_puff_buff_check(item_id)
					reset_smokeable_to_idle(ped, item_id, "fim de tragada longa no limite")
				end
			else
				hit_limit_at_s = 0.0
			end
		end
		return
	end

	-- 3. Ao voltar para IDLE depois de qualquer tragada (curta ou longa):
	--    verifica o buff da tragada longa e recarrega suavemente use_count -> 1!
	if is_idle then
		if puff_active then
			schedule_long_puff_buff_check(item_id)
		end
		if (elapsed_s - last_keepalive_s) >= 0.08 and s.last_use_limit > 1 and s.last_use_count >= 2 then
			last_keepalive_s = elapsed_s
			local before_uc = s.last_use_count
			local ok = ncall("TASK::_OVERRIDE_PED_ITEM_INTERACTION_ITEM_AMOUNT", "h,i32->", ped, 1)
			if ok then
				log_dbg(string.format(
					"Recarga infinita em IDLE (%d -> 1 / %d, item=%s, state=%s)",
					before_uc, s.last_use_limit, hex32(item_id), hex32(st)
				))
			end
		end
		return
	end

	-- 4. Estados intermediários (exalação / transição): atualiza máximo de uses e protege caso chegue no limite
	if puff_active and s.last_use_count > puff_max_uses then
		puff_max_uses = s.last_use_count
	end
	if (elapsed_s - last_keepalive_s) >= 0.08 and s.last_use_limit > 1 and s.last_use_count >= s.last_use_limit then
		last_keepalive_s = elapsed_s
		ncall("TASK::_OVERRIDE_PED_ITEM_INTERACTION_ITEM_AMOUNT", "h,i32->", ped, 1)
	end
end

-- ============================================================================
-- Detecção de Input para colocar na boca / descartar da boca
-- ============================================================================

-- Hashes nativos PAD para fallback caso uma versão antiga do VISE não tenha pad_just_pressed
local PAD_DPAD_LEFT_HASH = 0xA65EBAB4
local PAD_DPAD_DOWN_HASH = 0x05CA7C52

local function toggle_mouth_pressed(): boolean
	if ui_is_busy() then
		return false
	end

	if has_key_api() then
		local key = current_key_name()
		if vise.input.just_pressed(key) then
			active_input_device = "kbm"
			return true
		end
	end

	if has_pad_api() and vise.input.pad_connected() then
		if cfg.pad_index == 1 and vise.input.pad_just_pressed("DPAD_LEFT") then
			active_input_device = "pad"
			return true
		elseif cfg.pad_index == 2 and vise.input.pad_just_pressed("DPAD_DOWN") then
			active_input_device = "pad"
			return true
		elseif cfg.pad_index == 3 and vise.input.pad_is_down("LB") and vise.input.pad_just_pressed("DPAD_DOWN") then
			active_input_device = "pad"
			return true
		elseif cfg.pad_index == 4 and vise.input.pad_just_pressed("RS") then
			active_input_device = "pad"
			return true
		end
	elseif not has_pad_api() then
		-- Fallback universal via PAD nativo do GTA VI para builds mais antigas do VISE
		local action_h = if cfg.pad_index == 2 then PAD_DPAD_DOWN_HASH else PAD_DPAD_LEFT_HASH
		local ok_p, jp = ncall("PAD::IS_CONTROL_JUST_PRESSED", "i32,u32->b", 0, action_h)
		if ok_p and jp == true then
			active_input_device = "pad"
			return true
		end
	end

	return false
end

-- ============================================================================
-- Prompt Minimalista Estilo Nativo GTA VI
-- * Detecta Teclado/Mouse vs Controle ao vivo
-- * Ícone de D-Pad com destaque nítido no braço ESQUERDO (ou BAIXO)
-- * Tecla de teclado desenhada no mesmo padrão circular/arredondado do jogo
-- ============================================================================

local function draw_native_outlined(text: string, x: number, y: number, size: number, color: { number }, align: string?)
	local o = Look.hints.outline
	local t = Look.hints.tracking
	for _, d in ipairs({ { -o, -o }, { o, -o }, { -o, o }, { o, o } }) do
		Draw.text(text, x + d[1], y + d[2], {
			size = size,
			face = "heavy",
			color = C.outline,
			align = align,
			capline = true,
			tracking = t,
		})
	end
	Draw.text(text, x, y, {
		size = size,
		face = "heavy",
		color = color,
		align = align,
		capline = true,
		tracking = t,
	})
end

-- Desenha um ícone D-Pad nítido com o braço ativo ("left" ou "down") aceso em branco brilhante
-- e os 3 braços inativos em cinza escuro, exatamente como nos prompts direcionais da Rockstar!
local function draw_highlighted_dpad_icon(direction: "left" | "down", x: number, y: number, size: number)
	local pad = math.max(1.5, size * 0.075)
	local arm_t = size * 0.34 -- espessura de cada braço da cruz
	local cx = x + size * 0.5
	local cy = y + size * 0.5
	local half = size * 0.5
	local half_arm = arm_t * 0.5

	local outline_col = { 12, 12, 16, 0.95 }
	local dim_col = { 125, 125, 132, 0.72 }
	local bright_col = { 252, 252, 252, 1.0 }

	-- Contorno escuro da cruz completa (dá recorte nítido sobre qualquer fundo)
	Draw.rect(cx - half_arm - pad, y - pad, arm_t + pad * 2, size + pad * 2, outline_col)
	Draw.rect(x - pad, cy - half_arm - pad, size + pad * 2, arm_t + pad * 2, outline_col)

	-- Base cinza escura dos 4 braços + centro
	Draw.rect(cx - half_arm, y, arm_t, size, dim_col)
	Draw.rect(x, cy - half_arm, size, arm_t, dim_col)

	-- Destaque branco brilhante somente no braço da direção ativa!
	if direction == "left" then
		-- Braço esquerdo (da borda esquerda até o centro)
		local seg_w = half - half_arm * 0.25
		Draw.rect(x, cy - half_arm, seg_w, arm_t, bright_col)
	elseif direction == "down" then
		-- Braço inferior (do centro até a borda inferior)
		local seg_h = half - half_arm * 0.25
		Draw.rect(cx - half_arm, y + size - seg_h, arm_t, seg_h, bright_col)
	end
end

-- Desenha uma tecla de teclado no mesmo visual dos prompts nativos (Q / R) do GTA VI
local function draw_native_key_prompt(label: string, key_text: string, right_x: number, cap_y: number)
	local H = Look.hints
	local size = Draw.cap_size(H.cap, "heavy")
	local bh = H.button
	local bw = math.max(bh, Draw.measure(key_text, size * 0.85, "heavy", 0) + 14)
	local kx = right_x - bw
	local ky = cap_y - (H.cap_top - H.button_top)

	local ring = math.max(2, bh * 0.09)
	local outer_r = bh * 0.26
	local inner_r = bh * 0.20

	-- Anel externo escuro + tecla branca sólida + letra escura em negrito (fallback para rect se ui_kit antigo)
	if type(Draw.round_rect) == "function" then
		Draw.round_rect(kx, ky, bw, bh, outer_r, { 26, 26, 30, 0.94 })
		Draw.round_rect(kx + ring, ky + ring, bw - ring * 2, bh - ring * 2, inner_r, { 248, 248, 248, 1.0 })
	else
		Draw.rect(kx, ky, bw, bh, { 26, 26, 30, 0.94 })
		Draw.rect(kx + ring, ky + ring, bw - ring * 2, bh - ring * 2, { 248, 248, 248, 1.0 })
	end

	local key_size = bh * 0.64
	Draw.text(key_text, kx + bw * 0.5, ky + (bh - key_size) * 0.48, {
		size = key_size,
		face = "heavy",
		color = { 18, 18, 22, 1.0 },
		align = "center",
	})

	local word_x = kx - H.word_gap
	draw_native_outlined(label, word_x, cap_y, size, C.text, "right")
end

-- Desenha texto + ícone D-Pad direcional destacado no padrão nativo do jogo
local function draw_dpad_prompt(label: string, direction: "left" | "down", right_x: number, cap_y: number)
	local H = Look.hints
	local size = Draw.cap_size(H.cap, "heavy")
	local icon_size = H.button
	local ix = right_x - icon_size
	local iy = cap_y - (H.cap_top - H.button_top)

	draw_highlighted_dpad_icon(direction, ix, iy, icon_size)

	local word_x = ix - H.word_gap
	draw_native_outlined(label, word_x, cap_y, size, C.text, "right")
end

-- Desenha uma faixa horizontal de dicas de Teclado & Mouse no canto inferior direito
-- usando o mesmo estilo nativo de teclas brancas arredondadas do GTA VI.
local function draw_kbm_hints_row(items: { { key: string, label: string } }, right_x: number?, cap_top: number?)
	local H = Look.hints
	local x = right_x or (Draw.width() - H.right)
	local cap_y = cap_top or H.cap_top
	local bh = H.button
	local ky = cap_y - (H.cap_top - H.button_top)
	local size = Draw.cap_size(H.cap, "heavy")
	local ring = math.max(2, bh * 0.09)
	local outer_r = bh * 0.26
	local inner_r = bh * 0.20

	for i = #items, 1, -1 do
		local item = items[i]
		local key_text = string.upper(item.key)
		local word = string.upper(item.label)
		local key_size = if #key_text <= 2 then bh * 0.62 elseif #key_text <= 5 then bh * 0.48 else bh * 0.42
		local key_pad = if #key_text <= 2 then 14 else 18
		local bw = math.max(bh, Draw.measure(key_text, key_size, "heavy", 0) + key_pad)
		local kx = x - bw

		if type(Draw.round_rect) == "function" then
			Draw.round_rect(kx, ky, bw, bh, outer_r, { 26, 26, 30, 0.94 })
			Draw.round_rect(kx + ring, ky + ring, bw - ring * 2, bh - ring * 2, inner_r, { 248, 248, 248, 1.0 })
		else
			Draw.rect(kx, ky, bw, bh, { 26, 26, 30, 0.94 })
			Draw.rect(kx + ring, ky + ring, bw - ring * 2, bh - ring * 2, { 248, 248, 248, 1.0 })
		end

		Draw.text(key_text, kx + bw * 0.5, ky + (bh - key_size) * 0.48, {
			size = key_size,
			face = "heavy",
			color = { 18, 18, 22, 1.0 },
			align = "center",
		})

		local word_x = kx - H.word_gap
		draw_native_outlined(word, word_x, cap_y, size, C.text, "right")
		x = word_x - Draw.measure(word, size, "heavy", H.tracking) - H.pair_gap
	end
end

-- ============================================================================
-- Câmera Orbital de Close-Up no Rosto (ativa somente dentro de Mouth Position)
-- ============================================================================

local function get_face_target_coords(ped: string): (number?, number?, number?)
	local head_idx = resolve_bone_index(ped, "SKEL_Head")
	if head_idx >= 0 then
		local ok_b, bx, by, bz = ncall("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, head_idx)
		if ok_b and type(bx) == "number" then
			return bx, by, bz + 0.01
		end
	end
	local ok_p, px, py, pz = ncall("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
	if ok_p and type(px) == "number" then
		return px, py, pz + 0.62
	end
	return nil, nil, nil
end

local function apply_face_cam_transform(ped: string)
	if face_cam_handle == nil then
		return
	end
	local tx, ty, tz = get_face_target_coords(ped)
	if tx == nil or ty == nil or tz == nil then
		return
	end

	-- Vetor unitário do rosto para a câmera (convenção RAGE: +Y norte, +X leste, +Z cima)
	local cos_p = math.cos(face_cam_pitch)
	local sin_p = math.sin(face_cam_pitch)
	local sin_y = math.sin(face_cam_yaw)
	local cos_y = math.cos(face_cam_yaw)

	local ux = -sin_y * cos_p
	local uy = cos_y * cos_p
	local uz = sin_p

	-- Câmera olhando diretamente para o alvo: cam_pitch = -face_cam_pitch, cam_yaw = face_cam_yaw + pi
	local cam_pitch = -face_cam_pitch
	local cam_yaw = face_cam_yaw + math.pi

	-- Desloca o enquadramento levemente para a esquerda da câmera para que o rosto fique
	-- centralizado na área livre à direita do painel de menu (que ocupa o lado esquerdo).
	local cam_right_x = math.cos(cam_yaw)
	local cam_right_y = math.sin(cam_yaw)
	local frame_shift = -0.075 * (face_cam_dist / 0.58)

	local cx = tx + ux * face_cam_dist + cam_right_x * frame_shift
	local cy = ty + uy * face_cam_dist + cam_right_y * frame_shift
	local cz = tz + uz * face_cam_dist

	local cam = face_cam_handle :: number
	ncall("CAMERA::SET_CAM_COORD", "i32,v3,b->", cam, cx, cy, cz, false)
	ncall("CAMERA::SET_CAM_ROT", "i32,v3,i32,b->", cam, cam_pitch, 0.0, cam_yaw, FACE_CAM_ROT_ORDER, false)
	ncall("CAMERA::SET_CAM_FOV", "i32,f32->", cam, face_cam_fov)
end

local function stop_face_camera(instant: boolean?)
	if face_cam_handle == nil then
		return
	end
	local cam = face_cam_handle
	face_cam_handle = nil
	local ease = if instant == true then false else true
	local ease_ms = if instant == true then 0 else 250
	ncall("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", false, ease, ease_ms, true, false, 0)
	local ok_ex, exists = ncall("CAMERA::DOES_CAM_EXIST", "i32->b", cam)
	if ok_ex and exists == true then
		ncall("CAMERA::SET_CAM_ACTIVE", "i32,b->", cam, false)
		ncall("CAMERA::DESTROY_CAM", "i32,b->", cam, false)
	end
	log_dbg("Câmera orbital de rosto encerrada.")
end

local function start_face_camera(ped: string)
	if face_cam_handle ~= nil then
		return
	end
	local tx, ty, tz = get_face_target_coords(ped)
	if tx == nil or ty == nil or tz == nil then
		return
	end

	-- Inicia olhando de frente para o rosto do personagem com leve ângulo 3/4 (~20 graus)
	local ok_f, fx, fy, _fz = ncall("ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", ped)
	if ok_f and type(fx) == "number" and type(fy) == "number" then
		face_cam_yaw = math.atan2(-fx, fy) + 0.35
	else
		face_cam_yaw = 0.35
	end
	face_cam_pitch = 0.08
	face_cam_dist = 0.58
	face_cam_fov = 38.0

	local cam_pitch = -face_cam_pitch
	local cam_yaw = face_cam_yaw + math.pi
	local ok_cam, cam = ncall(
		"CAMERA::CREATE_CAMERA_WITH_PARAMS",
		"u32,v3,v3,f32,b,i32->i32",
		DEFAULT_CAM_HASH,
		tx, ty, tz,
		cam_pitch, 0.0, cam_yaw,
		face_cam_fov,
		true,
		FACE_CAM_ROT_ORDER
	)
	if not ok_cam or type(cam) ~= "number" or cam == 0 then
		log_dbg("Falha ao criar câmera de calibração: " .. tostring(cam))
		return
	end

	face_cam_handle = cam
	ncall("CAMERA::SET_CAM_NEAR_CLIP", "i32,f32->", cam, 0.05)
	apply_face_cam_transform(ped)
	ncall("CAMERA::SET_CAM_ACTIVE", "i32,b->", cam, true)
	ncall("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", true, true, 250, true, false, 0)
	log_dbg("Câmera orbital de rosto ativada (cam=" .. tostring(cam) .. ")")
end

local function update_face_camera(ped: string, dt: number)
	if face_cam_handle == nil then
		return
	end
	local ok_ex, exists = ncall("CAMERA::DOES_CAM_EXIST", "i32->b", face_cam_handle)
	if not ok_ex or exists ~= true then
		face_cam_handle = nil
		return
	end

	local step_dt = math.clamp(if dt > 0 then dt else (1.0 / 60.0), 0.001, 0.1)

	-- 1. Controle: Analógico Direito (RX/RY) gira a câmera; LT/RT controla zoom
	local used_pad_orbit = false
	if has_pad_api() and vise.input.pad_connected() and has_pad_axis_api() then
		local rx = vise.input.pad_axis("RX")
		local ry = vise.input.pad_axis("RY")
		if math.abs(rx) > 0.12 or math.abs(ry) > 0.12 then
			face_cam_yaw -= rx * 2.4 * step_dt
			face_cam_pitch = math.clamp(face_cam_pitch + ry * 1.6 * step_dt, -0.75, 0.95)
			active_input_device = "pad"
			used_pad_orbit = true
		end
		local lt = vise.input.pad_axis("LT")
		local rt = vise.input.pad_axis("RT")
		if lt > 0.15 then
			face_cam_dist = math.clamp(face_cam_dist + lt * 0.85 * step_dt, 0.28, 1.40)
			active_input_device = "pad"
		end
		if rt > 0.15 then
			face_cam_dist = math.clamp(face_cam_dist - rt * 0.85 * step_dt, 0.28, 1.40)
			active_input_device = "pad"
		end
	end

	-- 2. Mouse: movimentação livre gira a câmera ao redor do rosto
	if not used_pad_orbit then
		local ok_lx, mlr = ncall("PAD::GET_CONTROL_UNBOUND_NORMAL", "i32,u32->f32", 0, INPUT_LOOK_LR_HASH)
		local ok_ly, mud = ncall("PAD::GET_CONTROL_UNBOUND_NORMAL", "i32,u32->f32", 0, INPUT_LOOK_UD_HASH)
		if (not ok_lx or mlr == 0.0) and (not ok_ly or mud == 0.0) then
			ok_lx, mlr = ncall("PAD::GET_CONTROL_NORMAL", "i32,u32->f32", 0, INPUT_LOOK_LR_HASH)
			ok_ly, mud = ncall("PAD::GET_CONTROL_NORMAL", "i32,u32->f32", 0, INPUT_LOOK_UD_HASH)
		end
		if ok_lx and type(mlr) == "number" and math.abs(mlr) > 0.002 then
			face_cam_yaw -= math.clamp(mlr, -1.5, 1.5) * 0.14
			if math.abs(mlr) > 0.01 then
				active_input_device = "kbm"
			end
		end
		if ok_ly and type(mud) == "number" and math.abs(mud) > 0.002 then
			face_cam_pitch = math.clamp(face_cam_pitch + math.clamp(mud, -1.5, 1.5) * 0.10, -0.75, 0.95)
			if math.abs(mud) > 0.01 then
				active_input_device = "kbm"
			end
		end
	end

	-- 3. Teclado: W/A/S/D gira ao redor do rosto; Z/X aproxima/afasta (sem conflitar com as setinhas!)
	if has_key_api() then
		local orbited_kbm = false
		if vise.input.is_down("A") then
			face_cam_yaw += 2.2 * step_dt
			orbited_kbm = true
		end
		if vise.input.is_down("D") then
			face_cam_yaw -= 2.2 * step_dt
			orbited_kbm = true
		end
		if vise.input.is_down("W") then
			face_cam_pitch = math.clamp(face_cam_pitch + 1.5 * step_dt, -0.75, 0.95)
			orbited_kbm = true
		end
		if vise.input.is_down("S") then
			face_cam_pitch = math.clamp(face_cam_pitch - 1.5 * step_dt, -0.75, 0.95)
			orbited_kbm = true
		end
		if vise.input.is_down("Z") or vise.input.is_down("=") then
			face_cam_dist = math.clamp(face_cam_dist - 0.85 * step_dt, 0.28, 1.40)
			orbited_kbm = true
		end
		if vise.input.is_down("X") or vise.input.is_down("-") then
			face_cam_dist = math.clamp(face_cam_dist + 0.85 * step_dt, 0.28, 1.40)
			orbited_kbm = true
		end
		if orbited_kbm then
			active_input_device = "kbm"
		end
	end

	apply_face_cam_transform(ped)
end

-- Envolve o draw do menu do ui_kit para exibir prompts adaptados a Teclado/Mouse ou Controle
-- (em vez de mostrar sempre botões A/B do controle no canto inferior direito).
local function attach_adaptive_menu_ui(menu: any, is_pose_menu: boolean)
	if menu == nil or type(menu.draw) ~= "function" then
		return
	end
	local base_draw = menu.draw
	menu.draw = function(self_: any, on_top: boolean?)
		-- Desenha o painel nativo do menu sem as dicas fixas de controle (passando false)
		base_draw(self_, false)
		if not on_top then
			return
		end

		local t = L()
		local row = if type(self_.current) == "function" then self_:current() else nil
		local is_adjustable = row ~= nil and (row.kind == "slider" or row.kind == "choice")
		local back_label = if is_pose_menu then t.hint_back else t.hint_close

		if active_input_device == "kbm" or not (has_pad_api() and vise.input.pad_connected()) then
			local items: { { key: string, label: string } } = {}
			if is_pose_menu then
				table.insert(items, { key = "MOUSE / WASD", label = t.hint_orbit })
				table.insert(items, { key = "Z / X", label = t.hint_zoom })
			end
			if is_adjustable then
				table.insert(items, { key = "< / >", label = t.hint_adjust })
			else
				table.insert(items, { key = "ENTER", label = t.hint_select })
			end
			table.insert(items, { key = "BACKSPACE", label = back_label })
			draw_kbm_hints_row(items)
		else
			local hints: { { any } } = {}
			if is_pose_menu then
				table.insert(hints, { "btn_rs", t.hint_orbit })
				table.insert(hints, { "btn_lt", t.hint_zoom })
			end
			if is_adjustable then
				table.insert(hints, { "btn_dpad", t.hint_adjust })
			else
				table.insert(hints, { "accept", t.hint_select })
			end
			table.insert(hints, { "back", back_label })
			UI.hints(hints)
		end
	end
end

local function is_hand_ready_for_mouth(): boolean
	if mode ~= MODE_HAND or session == nil or not cig_lit_ready then
		return false
	end
	local s = session :: CigSession
	if s.last_state == 0 or is_drop_state_for(s.item_id, s.last_state) then
		return false
	end
	if is_pack_model(s.item_id, s.prop_model) then
		return false
	end
	return true
end

local hud_handle: any = nil
if UI ~= nil and type(UI.hud) == "function" and Draw ~= nil and Look ~= nil and C ~= nil then
	hud_handle = UI.hud(function(_dt: number)
		if not cfg.enabled or not cfg.show_prompt or ui_is_busy() then
			return
		end
		local show_hand = is_hand_ready_for_mouth()
		local show_mouth = (mode == MODE_MOUTH)
		if not show_hand and not show_mouth then
			return
		end

		local t = L()
		local label = if show_hand then t.prompt_put_mouth else t.prompt_drop_mouth
		local H = Look.hints
		local right_x = Draw.width() - H.right
		-- Linha 1 (0px) = DROP, Linha 2 (-48px) = SMOKE -> Linha 3 (-102px) acima de ambos sem overlap
		local cap_y = H.cap_top - 102

		if active_input_device == "pad" and has_pad_api() and vise.input.pad_connected() then
			if cfg.pad_index == 1 then
				draw_dpad_prompt(label, "left", right_x, cap_y)
			elseif cfg.pad_index == 2 then
				draw_dpad_prompt(label, "down", right_x, cap_y)
			elseif cfg.pad_index == 4 then
				UI.hints({ { "btn_rs", label } }, right_x, cap_y)
			else
				local icon_size = H.button
				local ix = right_x - icon_size
				local iy = cap_y - (H.cap_top - H.button_top)
				draw_highlighted_dpad_icon("down", ix, iy, icon_size)
				local plus_x = ix - 6
				local sz = Draw.cap_size(H.cap, "heavy")
				draw_native_outlined("+", plus_x, cap_y, sz, C.text, "right")
				UI.hints({ { "btn_lb", label } }, plus_x - Draw.measure("+", sz, "heavy", 0) - 6, cap_y)
			end
		else
			draw_native_key_prompt(label, current_key_name(), right_x, cap_y)
		end
	end)
end

-- ============================================================================
-- Construção dinâmica dos menus (END) no idioma ativo do jogo (quando ui_kit existe)
-- ============================================================================

local function rebuild_menus()
	if UI == nil or type(UI.menu) ~= "function" then
		return
	end
	local t = L()
	local pad_options = { t.pad_dpad_left, t.pad_dpad_down, t.pad_lb_down, t.pad_r3 }
	local smoke_options = { t.menu_smoke_both, t.menu_smoke_ember, t.menu_smoke_off }

	pose_menu = UI.menu(t.pose_title, {
		UI.slider(t.pose_x, { id = "ox", min = -0.25, max = 0.25, step = 0.005, value = pose.ox, format = "< %.3f >" }, function(v: number)
			pose.ox = v
			save_pose()
			reattach_mouth_prop_live()
		end),
		UI.slider(t.pose_y, { id = "oy", min = -0.25, max = 0.25, step = 0.005, value = pose.oy, format = "< %.3f >" }, function(v: number)
			pose.oy = v
			save_pose()
			reattach_mouth_prop_live()
		end),
		UI.slider(t.pose_z, { id = "oz", min = -0.25, max = 0.25, step = 0.005, value = pose.oz, format = "< %.3f >" }, function(v: number)
			pose.oz = v
			save_pose()
			reattach_mouth_prop_live()
		end),
		UI.slider(t.pose_pitch, { id = "rx", min = -180, max = 180, step = 2, value = pose.rx, format = "< %d >" }, function(v: number)
			pose.rx = v
			save_pose()
			reattach_mouth_prop_live()
		end),
		UI.slider(t.pose_roll, { id = "ry", min = -180, max = 180, step = 2, value = pose.ry, format = "< %d >" }, function(v: number)
			pose.ry = v
			save_pose()
			reattach_mouth_prop_live()
		end),
		UI.slider(t.pose_yaw, { id = "rz", min = -180, max = 180, step = 2, value = pose.rz, format = "< %d >" }, function(v: number)
			pose.rz = v
			save_pose()
			reattach_mouth_prop_live()
		end),
		UI.action(t.pose_bone, function()
			local ped = get_player_ped()
			if ped == nil then
				return
			end
			probe_mouth_bones(ped)
			if #available_bones == 0 then
				UI.notify(L().notify_no_alt_bone)
				return
			end
			active_bone_choice = (active_bone_choice % #available_bones) + 1
			local chosen = available_bones[active_bone_choice]
			pose.bone_name = chosen.name
			save_pose()
			reattach_mouth_prop_live()
			UI.notify(string.format(L().notify_bone_fmt, chosen.name, chosen.idx))
		end),
		UI.action(t.pose_reset, function()
			pose = get_default_pose(pose_item_kind)
			save_pose()
			reattach_mouth_prop_live()
			if pose_menu ~= nil and type(pose_menu.set_value) == "function" then
				pose_menu:set_value("ox", pose.ox)
				pose_menu:set_value("oy", pose.oy)
				pose_menu:set_value("oz", pose.oz)
				pose_menu:set_value("rx", pose.rx)
				pose_menu:set_value("ry", pose.ry)
				pose_menu:set_value("rz", pose.rz)
			end
			UI.notify(L().notify_pose_reset)
		end),
	}, { footer = t.pose_footer, blur = false })
	attach_adaptive_menu_ui(pose_menu, true)

	main_menu = UI.menu(t.mod_title, {
		UI.toggle(t.menu_enabled, cfg.enabled, function(on: boolean)
			cfg.enabled = on
			if not on then
				stop_face_camera(false)
				clear_mouth_cigarette(true)
				mode = MODE_IDLE
			end
			save_config()
		end),
		UI.toggle(t.menu_infinite, cfg.infinite_duration, function(on: boolean)
			cfg.infinite_duration = on
			save_config()
		end),
		UI.action(t.menu_toggle_action, function()
			local ped = get_player_ped()
			if ped == nil then
				return
			end
			if mode == MODE_HAND then
				cig_lit_ready = false
				start_put_in_mouth(ped)
			elseif mode == MODE_MOUTH then
				discard_mouth_cigarette(ped)
			else
				UI.notify(L().notify_light_first)
			end
		end),
		UI.submenu(t.menu_adjust_pose, pose_menu),
		UI.choice(t.menu_key_kbm, KEY_CHOICES, cfg.key_index, function(_lbl: string, idx: number)
			cfg.key_index = idx
			save_config()
		end),
		UI.choice(t.menu_btn_pad, pad_options, cfg.pad_index, function(_lbl: string, idx: number)
			cfg.pad_index = idx
			save_config()
		end),
		UI.choice(t.menu_smoke_fx, smoke_options, cfg.mouth_smoke_mode, function(_lbl: string, idx: number)
			cfg.mouth_smoke_mode = idx
			if idx >= 2 then
				stop_mouth_ptfx()
			end
			save_config()
		end),
		UI.toggle(t.menu_show_prompt, cfg.show_prompt, function(on: boolean)
			cfg.show_prompt = on
			save_config()
		end),
		UI.toggle(t.menu_debug_log, cfg.debug_log, function(on: boolean)
			cfg.debug_log = on
			save_config()
		end),
		UI.action(t.menu_discard_mouth, function()
			local ped = get_player_ped()
			if ped ~= nil and (mode == MODE_MOUTH or mouth_prop ~= nil) then
				discard_mouth_cigarette(ped)
				UI.notify(L().notify_discarded)
			else
				UI.notify(L().notify_no_mouth_cig)
			end
		end),
	}, { footer = t.menu_footer, blur = false })
	attach_adaptive_menu_ui(main_menu, false)
end

local function update_game_language(force: boolean)
	if not force and (elapsed_s - last_lang_check_s) < 2.0 then
		return
	end
	last_lang_check_s = elapsed_s

	local ok, raw_id = ncall("LOCALIZATION::GET_CURRENT_LANGUAGE", "->i32")
	if not ok or type(raw_id) ~= "number" then
		return
	end
	local u32 = bit32.band(raw_id, 0xFFFFFFFF)
	if u32 == last_lang_raw_u32 then
		return
	end
	last_lang_raw_u32 = u32

	local resolved = LANG_HASH_MAP[u32] or "en"
	if resolved ~= current_lang_code or main_menu == nil then
		current_lang_code = resolved
		log_info(string.format("Idioma do jogo detectado: %s -> %s", hex32(u32), current_lang_code))
		if not ui_is_busy() then
			rebuild_menus()
		end
	end
end

-- ============================================================================
-- Helper para monitorar e manter infinito qualquer cigarro aceso na mão
-- ============================================================================

local function update_hand_cigarette(ped: string): boolean
	local running = is_running_item_interaction(ped)
	if not running then
		if mode == MODE_HAND then
			local s = session
			log_info(string.format(
				"Interação encerrada/descartada nativamente (item=%s, ultimo state=%s, duracao=%.1fs).",
				if s ~= nil then hex32(s.item_id) else "0x0",
				if s ~= nil then hex32(s.last_state) else "0x0",
				if s ~= nil then (elapsed_s - s.active_since) else 0.0
			))
			mode = MODE_IDLE
			session = nil
			cig_lit_ready = false
			puff_active = false
			hit_limit_at_s = 0.0
			prev_non_drop_state = 0
			logged_item_info_key = ""
		elseif session ~= nil and mode == MODE_MOUTH then
			cig_lit_ready = false
			puff_active = false
			hit_limit_at_s = 0.0
			prev_non_drop_state = 0
			logged_item_info_key = ""
		end
		return false
	end

	local prop, hand_where = find_held_item_prop(ped)
	local item_id, st_hash, variant, item_cnt, use_cnt, use_lim, use_rat = read_interaction_telemetry(ped, prop)

	if not is_cigarette_session(ped, prop, item_id) then
		if mode == MODE_HAND then
			mode = MODE_IDLE
			cig_lit_ready = false
			puff_active = false
		end
		return false
	end

	local prop_model = if prop ~= nil then get_entity_model64(prop) else ""
	local def = get_smokeable_def(item_id)
	local item_kind = if def ~= nil then def.kind else "cigarette"

	if session == nil then
		session = {
			item_id = item_id,
			item_kind = item_kind,
			prop_model = prop_model,
			variant = variant,
			last_state = st_hash,
			last_hand = hand_where,
			last_use_count = use_cnt,
			last_use_limit = use_lim,
			last_item_count = item_cnt,
			active_since = elapsed_s,
			state_entered_s = elapsed_s,
		}
	end

	local s = session :: CigSession
	if mode == MODE_IDLE then
		mode = MODE_HAND
		cig_lit_ready = false
		puff_active = false
		hit_limit_at_s = 0.0
		last_keepalive_s = 0.0
		s.active_since = elapsed_s
		s.state_entered_s = elapsed_s
		log_info(string.format(
			"Fumável detectado! (%s) item_id=%s prop_model=%s state=%s variant=%s hand=%s count=%d uses=%d/%d (%.2f)",
			if def ~= nil then def.name else "Smokeable",
			hex32(item_id), if prop_model ~= "" then prop_model else "none", hex32(st_hash), hex32(variant),
			hand_where, item_cnt, use_cnt, use_lim, use_rat
		))
	end

	if item_id ~= 0 then
		s.item_id = item_id
		if def ~= nil then
			s.item_kind = def.kind
		end
	end
	if prop_model ~= "" then
		s.prop_model = prop_model
	end
	if variant ~= 0 then
		s.variant = variant
	end
	s.last_hand = hand_where

	local prev_st = s.last_state
	local prev_uc = s.last_use_count
	if st_hash ~= prev_st then
		s.state_entered_s = elapsed_s
	end

	-- Aprendizado dinâmico apenas para fumáveis sem estados completos mapeados (ex.: Joint)
	if (def == nil or s.item_id == JOINT_ITEM_ID) and s.item_id ~= 0 and st_hash ~= 0 and use_lim > 1 and not is_pack_model(s.item_id, s.prop_model) then
		if prev_uc >= 1 and use_cnt > prev_uc and not is_idle_state_for(s.item_id, st_hash) and not is_drop_state_for(s.item_id, st_hash) then
			if not is_hold_smoke_state_for(s.item_id, st_hash) then
				local hmap = dynamic_hold_states[s.item_id]
				if hmap == nil then
					hmap = {}
					dynamic_hold_states[s.item_id] = hmap
				end
				hmap[st_hash] = true
				log_info(string.format("Estado HOLD_SMOKE aprendido dinamicamente para %s: %s", hex32(s.item_id), hex32(st_hash)))
			end
		elseif not is_hold_smoke_state_for(s.item_id, st_hash)
			and not is_drop_state_for(s.item_id, st_hash)
			and not is_idle_state_for(s.item_id, st_hash)
			and (elapsed_s - s.state_entered_s) >= 0.45
			and (elapsed_s - s.active_since) >= 1.2
			and dynamic_idle_states[s.item_id] == nil
			and (def == nil or s.item_id == JOINT_ITEM_ID)
		then
			dynamic_idle_states[s.item_id] = st_hash
			log_info(string.format("Estado IDLE aprendido dinamicamente para %s: %s", hex32(s.item_id), hex32(st_hash)))
		end
	end

	local info_key = string.format("%s|%d|%d|%d", hex32(st_hash), item_cnt, use_cnt, use_lim)
	if info_key ~= logged_item_info_key and (elapsed_s - last_diag_s) >= 0.15 then
		logged_item_info_key = info_key
		last_diag_s = elapsed_s
		log_dbg(string.format(
			"Estado item (%s): state=%s count=%d uses=%d/%d ratio=%.3f prop_model=%s",
			s.item_kind, hex32(st_hash), item_cnt, use_cnt, use_lim, use_rat, if s.prop_model ~= "" then s.prop_model else "none"
		))
	end

	s.last_state = st_hash
	s.last_item_count = item_cnt
	s.last_use_count = use_cnt
	s.last_use_limit = use_lim

	if is_idle_state_for(s.item_id, st_hash) and not is_pack_model(s.item_id, s.prop_model) then
		cig_lit_ready = true
	elseif is_drop_state_for(s.item_id, st_hash) then
		cig_lit_ready = false
	end

	maintain_infinite_cigarette(ped, prop, s)
	return true
end

-- ============================================================================
-- Inicialização e Loop Principal (vise.on_tick)
-- ============================================================================

load_config()
rebuild_menus()

if UI ~= nil and type(UI.open_with) == "function" then
	UI.open_with(function()
		if main_menu == nil then
			rebuild_menus()
		end
		if main_menu == nil then
			return
		end
		if UI.is_open(main_menu) then
			if type(UI.toggle_open) == "function" then
				UI.toggle_open(main_menu)
			else
				if pose_menu ~= nil and pose_menu.is_open then
					pose_menu:close()
				end
				main_menu:close()
			end
			stop_face_camera(false)
		else
			rebuild_menus()
			main_menu:open()
		end
	end, { key = "END" })
end

if vise ~= nil and vise.events ~= nil and type(vise.events.on) == "function" then
	pcall(vise.events.on, "vise.mods.restore_all", function()
		stop_face_camera(true)
	end)
end

local startup_notified = false

vise.on_tick(function(dt: number)
	if dt > 0 and dt < 1 then
		elapsed_s += dt
	end

	update_active_input_device()
	if UI ~= nil and type(UI.tick) == "function" then
		UI.tick(dt)
	end

	if not vise.native.available() then
		return
	end

	update_game_language(last_lang_raw_u32 == -1)

	if not startup_notified and elapsed_s >= 1.5 then
		startup_notified = true
		safe_notify(L().notify_loaded)
	end

	local ped = get_player_ped()
	local want_face_cam = cfg.enabled and ped ~= nil and pose_menu ~= nil and pose_menu.is_open == true
	if want_face_cam and ped ~= nil then
		local ok_dead_cam, dead_cam = ncall("ENTITY::IS_ENTITY_DEAD", "h,b->b", ped, false)
		if ok_dead_cam and dead_cam == true then
			stop_face_camera(false)
		else
			if face_cam_handle == nil then
				start_face_camera(ped)
			end
			update_face_camera(ped, dt)
		end
	elseif face_cam_handle ~= nil then
		stop_face_camera(false)
	end

	if not cfg.enabled then
		return
	end

	if ped == nil then
		return
	end

	local pmodel = get_entity_model64(ped)
	if pmodel ~= "" then
		load_pose_for_model(pmodel, if mode == MODE_MOUTH then mouth_item_kind else pose_item_kind)
		probe_mouth_bones(ped)
	end

	tick_pending_buff_check(ped)

	local ok_dead, is_dead = ncall("ENTITY::IS_ENTITY_DEAD", "h,b->b", ped, false)
	if ok_dead and is_dead == true then
		if mode == MODE_MOUTH or mouth_prop ~= nil then
			clear_mouth_cigarette(true)
			mode = MODE_IDLE
			session = nil
		end
		return
	end

	cleanup_discarded_butts(false)

	if mode == MODE_TO_MOUTH then
		tick_to_mouth(ped)
	elseif mode == MODE_MOUTH then
		if mouth_prop == nil or not entity_exists(mouth_prop) then
			clear_mouth_cigarette(false)
			mode = MODE_IDLE
		else
			local prop = mouth_prop :: string
			local ok_att, is_att = ncall("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY", "h,h->b", prop, ped)
			if not (ok_att and is_att == true) then
				attach_prop_to_mouth(ped, prop)
			end
			ensure_mouth_smoke(ped, prop, dt)
			update_hand_cigarette(ped)

			if toggle_mouth_pressed() then
				discard_mouth_cigarette(ped)
			end
		end
	else
		local hand_cig = update_hand_cigarette(ped)
		if hand_cig and is_hand_ready_for_mouth() and toggle_mouth_pressed() then
			cig_lit_ready = false
			start_put_in_mouth(ped)
		end
	end
end)

if type(vise.on_unload) == "function" then
	pcall(vise.on_unload, function(reason: string)
		if hud_handle ~= nil and hud_handle.remove ~= nil then
			hud_handle:remove()
		end
		if reason ~= "shutdown" then
			stop_face_camera(true)
			clear_mouth_cigarette(true)
			cleanup_discarded_butts(true)
		end
	end)
end

log_info("Loaded v1.1.1! All Smokeables (Cigarette/Cigar/Joint/Vape) + Long-Puff Buffs | 15 languages | Auto KBM/Pad | Menu: END")
