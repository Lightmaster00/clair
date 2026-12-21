import Foundation

/// Interface language, taken from the system language (Settings › General › Language & Region).
enum Lang: String {
    case en, fr, es, de, ja

    static let current: Lang = {
        for identifier in Locale.preferredLanguages {
            let code = Locale(identifier: identifier).language.languageCode?.identifier
                ?? String(identifier.prefix(2))
            if let lang = Lang(rawValue: code) { return lang }
        }
        return .en
    }()
}

func tr(_ en: String, _ fr: String, _ es: String, _ de: String, _ ja: String) -> String {
    switch Lang.current {
    case .en: return en
    case .fr: return fr
    case .es: return es
    case .de: return de
    case .ja: return ja
    }
}

/// Every interface string.
enum S {
    static var ok: String { "OK" }
    static var adminHint: String { tr("Tasks marked with a lock ask for your administrator password (macOS shows the prompt).", "Les tâches qui le demandent utilisent ton mot de passe administrateur (macOS affiche la demande).", "Algunas tareas piden tu contraseña de administrador (la pide macOS).", "Manche Aufgaben fragen nach deinem Administratorpasswort (macOS zeigt die Abfrage).", "一部の作業は管理者パスワードが必要です（macOS が尋ねます）。") }
    static var all: String { tr("All", "Tout", "Todo", "Alle", "すべて") }
    static var allUpToDate: String { tr("Your apps are up to date.", "Tes apps sont à jour.", "Tus apps están al día.", "Deine Apps sind aktuell.", "アプリは最新です。") }
    static var autoUpdates: String { tr("Check for Clair updates automatically", "Rechercher les mises à jour de Clair automatiquement", "Buscar actualizaciones de Clair automáticamente", "Automatisch nach Clair-Updates suchen", "Clair のアップデートを自動確認") }
    static var cancel: String { tr("Cancel", "Annuler", "Cancelar", "Abbrechen", "キャンセル") }
    static var checkNow: String { tr("Check Now", "Vérifier", "Comprobar", "Jetzt prüfen", "今すぐ確認") }
    static var checkUpdates: String { tr("Check for Updates…", "Rechercher des mises à jour…", "Buscar actualizaciones…", "Nach Updates suchen …", "アップデートを確認…") }
    static var chooseFolder: String { tr("Choose a Folder…", "Choisir un dossier…", "Elegir una carpeta…", "Ordner wählen …", "フォルダを選択…") }
    static var clean: String { tr("Clean", "Nettoyer", "Limpiar", "Bereinigen", "クリーン") }
    static var cleaning: String { tr("Cleaning…", "Nettoyage…", "Limpiando…", "Wird bereinigt …", "クリーン中…") }
    static var cleanupSubtitle: String { tr("Caches, logs, developer leftovers and other files you can safely remove.", "Caches, journaux, restes de développement et autres fichiers sans risque à supprimer.", "Cachés, registros, restos de desarrollo y otros archivos que puedes borrar sin riesgo.", "Caches, Protokolle, Entwicklerreste und andere Dateien, die sicher weg können.", "キャッシュ、ログ、開発の残りなど、安全に削除できるファイル。") }
    static var cpu: String { tr("Processor", "Processeur", "Procesador", "Prozessor", "CPU") }
    static var deleteCachesDirectly: String { tr("Delete caches and logs directly (skip the Trash)", "Supprimer directement les caches et journaux (sans passer par la Corbeille)", "Borrar cachés y registros directamente (sin Papelera)", "Caches und Protokolle direkt löschen (ohne Papierkorb)", "キャッシュとログを直接削除（ゴミ箱を使わない）") }
    static var details: String { tr("Details", "Détails", "Detalles", "Details", "詳細") }
    static var disk: String { tr("Disk", "Disque", "Disco", "Festplatte", "ディスク") }
    static var download: String { tr("Download", "Télécharger", "Descargar", "Laden", "ダウンロード") }
    static var emptyTrashConfirm: String { tr("Empty the Trash?", "Vider la Corbeille ?", "¿Vaciar la Papelera?", "Papierkorb entleeren?", "ゴミ箱を空にしますか？") }
    static var emptyTrashConfirmDetail: String { tr("The items in the Trash will be deleted for good.", "Les éléments de la Corbeille seront supprimés définitivement.", "Los elementos de la Papelera se borrarán para siempre.", "Die Objekte im Papierkorb werden endgültig gelöscht.", "ゴミ箱の項目は完全に削除されます。") }
    static var failed: String { tr("It didn't work", "Ça n'a pas marché", "No ha funcionado", "Hat nicht geklappt", "失敗しました") }
    static var folder: String { tr("Folder", "Dossier", "Carpeta", "Ordner", "フォルダ") }
    static var fullDiskAccess: String { tr("Open Full Disk Access…", "Ouvrir Accès complet au disque…", "Abrir Acceso total al disco…", "Festplattenvollzugriff öffnen …", "フルディスクアクセスを開く…") }
    static var fullDiskHint: String { tr("Some folders (Mail, Safari…) need Full Disk Access to be scanned.", "Certains dossiers (Mail, Safari…) demandent l'accès complet au disque.", "Algunas carpetas (Mail, Safari…) requieren Acceso total al disco.", "Manche Ordner (Mail, Safari …) brauchen Festplattenvollzugriff.", "一部のフォルダ（メール、Safari など）にはフルディスクアクセスが必要です。") }
    static var getBastion: String { tr("Get Bastion", "Obtenir Bastion", "Obtener Bastion", "Bastion holen", "Bastion を入手") }
    static var heavyCPU: String { tr("Using the most CPU", "Les plus gourmands en processeur", "Los que más CPU usan", "Höchste CPU-Last", "CPU 使用率が高い") }
    static var heavyMemory: String { tr("Using the most memory", "Les plus gourmands en mémoire", "Los que más memoria usan", "Höchster Speicherverbrauch", "メモリ使用量が多い") }
    static var jBackups: String { tr("iPhone & iPad backups", "Sauvegardes iPhone et iPad", "Copias de iPhone y iPad", "iPhone- & iPad-Backups", "iPhone と iPad のバックアップ") }
    static var jBackupsDetail: String { tr("Old device backups made with the Finder. Not selected by default.", "Anciennes sauvegardes faites avec le Finder. Non cochées par défaut.", "Copias antiguas hechas con el Finder. No seleccionadas por defecto.", "Alte Geräte-Backups aus dem Finder. Standardmäßig nicht ausgewählt.", "Finder で作成した古いバックアップ。既定では未選択。") }
    static var jDev: String { tr("Developer junk", "Déchets de développement", "Restos de desarrollo", "Entwickler-Reste", "開発関連のゴミ") }
    static var jDevDetail: String { tr("Xcode DerivedData, device support files, npm, Gradle, Cargo and Go caches.", "DerivedData d'Xcode, fichiers de prise en charge des appareils, caches npm, Gradle, Cargo et Go.", "DerivedData de Xcode, soporte de dispositivos, cachés de npm, Gradle, Cargo y Go.", "Xcode-DerivedData, Geräte-Support, npm-, Gradle-, Cargo- und Go-Caches.", "Xcode の DerivedData、デバイスサポート、npm・Gradle・Cargo・Go のキャッシュ。") }
    static var jLogs: String { tr("Logs", "Journaux", "Registros", "Protokolle", "ログ") }
    static var jLogsDetail: String { tr("Diagnostic logs written by apps.", "Journaux de diagnostic écrits par les apps.", "Registros de diagnóstico de las apps.", "Diagnoseprotokolle der Apps.", "アプリが書き出した診断ログ。") }
    static var jMail: String { tr("Mail attachments", "Pièces jointes de Mail", "Adjuntos de Mail", "Mail-Anhänge", "メールの添付ファイル") }
    static var jMailDetail: String { tr("Copies of attachments you opened in Mail (the originals stay in your mail).", "Copies des pièces jointes ouvertes dans Mail (les originaux restent dans tes mails).", "Copias de adjuntos abiertos en Mail (los originales siguen en tu correo).", "Kopien geöffneter Anhänge (die Originale bleiben in der Mail).", "メールで開いた添付ファイルのコピー（元はメールに残ります）。") }
    static var jSavedState: String { tr("Saved window states", "États des fenêtres", "Estados de ventanas", "Fensterzustände", "ウインドウの状態") }
    static var jSavedStateDetail: String { tr("What apps remember to reopen their windows. Not selected by default.", "Ce que les apps gardent pour rouvrir leurs fenêtres. Non coché par défaut.", "Lo que guardan las apps para reabrir ventanas. No seleccionado.", "Was Apps zum Wiederöffnen ihrer Fenster speichern. Nicht ausgewählt.", "ウインドウ再表示用の情報。既定では未選択。") }
    static var jTrash: String { tr("Trash", "Corbeille", "Papelera", "Papierkorb", "ゴミ箱") }
    static var jTrashDetail: String { tr("Emptying the Trash deletes its items for good. Not selected by default.", "Vider la Corbeille supprime définitivement. Non cochée par défaut.", "Vaciar la Papelera borra para siempre. No seleccionada.", "Entleeren löscht endgültig. Nicht ausgewählt.", "空にすると完全に削除されます。既定では未選択。") }
    static var jTrashEmpty: String { tr("Empty Trash", "Vider la Corbeille", "Vaciar Papelera", "Papierkorb entleeren", "ゴミ箱を空にする") }
    static var jUserCaches: String { tr("App caches", "Caches des apps", "Cachés de apps", "App-Caches", "アプリのキャッシュ") }
    static var jUserCachesDetail: String { tr("Temporary files apps recreate when needed. Apple's own caches are left alone.", "Fichiers temporaires que les apps recréent au besoin. Les caches d'Apple ne sont pas touchés.", "Archivos temporales que las apps vuelven a crear. Los cachés de Apple no se tocan.", "Temporäre Dateien, die Apps neu erstellen. Apples eigene Caches bleiben.", "アプリが必要に応じて再作成する一時ファイル。Apple のキャッシュは対象外。") }
    static var kArchives: String { tr("Archives", "Archives", "Archivos", "Archive", "アーカイブ") }
    static var kDiskImages: String { tr("Disk images", "Images disque", "Imágenes de disco", "Images", "ディスクイメージ") }
    static var kDocuments: String { tr("Documents", "Documents", "Documentos", "Dokumente", "書類") }
    static var kOther: String { tr("Other", "Autres", "Otros", "Andere", "その他") }
    static var kVideos: String { tr("Videos", "Vidéos", "Vídeos", "Videos", "ビデオ") }
    static var largeFilesSubtitle: String { tr("Big files, and files you haven't opened for a year, in your home folder.", "Les gros fichiers, et ceux que tu n'as pas ouverts depuis un an, dans ton dossier personnel.", "Archivos grandes y los que no abres desde hace un año.", "Große Dateien und solche, die du seit einem Jahr nicht geöffnet hast.", "大きなファイルや1年以上開いていないファイル。") }
    static var lastOpened: String { tr("Last opened", "Dernière ouverture", "Última apertura", "Zuletzt geöffnet", "最終使用") }
    static var launchAgentsHeader: String { tr("Starts by itself", "Démarre tout seul", "Se inicia solo", "Startet von selbst", "自動起動") }
    static var launchAtLogin: String { tr("Open at login", "Ouvrir à l'ouverture de session", "Abrir al iniciar sesión", "Beim Anmelden öffnen", "ログイン時に開く") }
    static var leftoversSubtitle: String { tr("Files left behind by apps you've already deleted.", "Fichiers laissés par des apps que tu as déjà supprimées.", "Archivos que dejaron apps ya borradas.", "Reste von Apps, die du schon gelöscht hast.", "削除済みアプリが残したファイル。") }
    static var loginItemsSettings: String { tr("Login Items…", "Ouverture…", "Ítems de inicio…", "Anmeldeobjekte …", "ログイン項目…") }
    static var mFlushDNS: String { tr("Flush DNS cache", "Vider le cache DNS", "Vaciar caché DNS", "DNS-Cache leeren", "DNS キャッシュを消去") }
    static var mFlushDNSDetail: String { tr("Fixes websites that won't load after a network change.", "Répare les sites qui ne chargent plus après un changement de réseau.", "Arregla webs que no cargan tras cambiar de red.", "Hilft, wenn Websites nach einem Netzwechsel nicht laden.", "ネットワーク変更後に開けないサイトを直します。") }
    static var mFreeRAM: String { tr("Free up memory", "Libérer la mémoire", "Liberar memoria", "Speicher freigeben", "メモリを解放") }
    static var mFreeRAMDetail: String { tr("Clears inactive memory (purge).", "Vide la mémoire inactive (purge).", "Libera la memoria inactiva (purge).", "Leert inaktiven Speicher (purge).", "非アクティブなメモリを解放（purge）。") }
    static var mLaunchServices: String { tr("Rebuild the “Open With” list", "Reconstruire la liste « Ouvrir avec »", "Reconstruir la lista «Abrir con»", "Liste „Öffnen mit“ neu aufbauen", "「このアプリで開く」を再構築") }
    static var mLaunchServicesDetail: String { tr("Removes duplicate and old apps from Open With menus.", "Retire les doublons et anciennes apps des menus Ouvrir avec.", "Quita duplicados y apps antiguas de Abrir con.", "Entfernt Duplikate und alte Apps aus „Öffnen mit“.", "重複や古いアプリを一覧から除きます。") }
    static var mSnapshots: String { tr("Thin Time Machine snapshots", "Alléger les instantanés Time Machine", "Reducir instantáneas de Time Machine", "Time-Machine-Snapshots ausdünnen", "Time Machine のスナップショットを削減") }
    static var mSnapshotsDetail: String { tr("Frees the space held by local backup snapshots.", "Libère l'espace pris par les instantanés locaux.", "Libera el espacio de las instantáneas locales.", "Gibt von lokalen Snapshots belegten Platz frei.", "ローカルスナップショットの容量を解放します。") }
    static var mSpotlight: String { tr("Reindex Spotlight", "Réindexer Spotlight", "Reindexar Spotlight", "Spotlight neu indizieren", "Spotlight を再インデックス") }
    static var mSpotlightDetail: String { tr("When search misses files. Takes a while in the background.", "Quand la recherche rate des fichiers. Prend un moment en arrière-plan.", "Si la búsqueda no encuentra archivos. Tarda un rato.", "Wenn die Suche Dateien übersieht. Dauert eine Weile.", "検索で見つからないとき。しばらくかかります。") }
    static var maintenanceSubtitle: String { tr("Small repairs that keep macOS running smoothly.", "Petites réparations pour que macOS reste fluide.", "Pequeñas reparaciones para que macOS vaya fluido.", "Kleine Reparaturen für ein flüssiges macOS.", "macOS を快適に保つ小さな修復。") }
    static var memory: String { tr("Memory", "Mémoire", "Memoria", "Speicher", "メモリ") }
    static var minimum: String { tr("At least", "Au moins", "Al menos", "Mindestens", "最小") }
    static var moveToTrash: String { tr("Move to Trash", "Mettre à la Corbeille", "Mover a la Papelera", "In den Papierkorb", "ゴミ箱に入れる") }
    static var name: String { tr("Name", "Nom", "Nombre", "Name", "名前") }
    static var navCleanup: String { tr("Cleanup", "Nettoyage", "Limpieza", "Bereinigung", "クリーンアップ") }
    static var navLargeFiles: String { tr("Large & Old Files", "Gros et vieux fichiers", "Archivos grandes y antiguos", "Große & alte Dateien", "大きく古いファイル") }
    static var navLeftovers: String { tr("Leftovers", "Restes", "Restos", "Reste", "残りファイル") }
    static var navDuplicates: String { tr("Duplicates", "Doublons", "Duplicados", "Duplikate", "重複ファイル") }
    static var duplicatesSubtitle: String { tr("Files with exactly the same content in your folders (1 MB and more).", "Les fichiers au contenu identique dans vos dossiers (1 Mo et plus).", "Archivos con el mismo contenido en tus carpetas (1 MB o más).", "Dateien mit genau gleichem Inhalt in deinen Ordnern (ab 1 MB).", "フォルダ内で内容がまったく同じファイル（1 MB 以上）。") }
    static func duplicatesFound(_ n: Int, _ bytes: String) -> String { tr("\(n) groups · \(bytes) to free by keeping one of each", "\(n) groupes · \(bytes) à libérer en gardant un exemplaire de chaque", "\(n) grupos · \(bytes) a liberar", "\(n) Gruppen · \(bytes) frei, wenn je eine bleibt", "\(n) グループ・各 1 つ残すと \(bytes) 空きます") }
    static func trashCopies(_ n: Int) -> String { tr("Trash \(n) Copies", "Mettre \(n) copies à la Corbeille", "Mover \(n) copias a la Papelera", "\(n) Kopien in den Papierkorb", "\(n) 件をゴミ箱へ") }
    static var oldest: String { tr("oldest", "le plus ancien", "el más antiguo", "älteste", "最も古い") }
    static var noDuplicates: String { tr("No duplicates found.", "Aucun doublon trouvé.", "No hay duplicados.", "Keine Duplikate gefunden.", "重複は見つかりませんでした。") }
    static var weeklyHeader: String { tr("Weekly cleanup", "Nettoyage hebdomadaire", "Limpieza semanal", "Wöchentliche Reinigung", "毎週のクリーンアップ") }
    static var weeklyToggle: String { tr("Clean caches and logs every week", "Nettoyer caches et journaux chaque semaine", "Limpiar cachés y registros cada semana", "Caches und Protokolle jede Woche bereinigen", "キャッシュとログを毎週削除") }
    static var weeklyDay: String { tr("Day", "Jour", "Día", "Tag", "曜日") }
    static var weeklyHour: String { tr("Time", "Heure", "Hora", "Uhrzeit", "時刻") }
    static var weeklyLast: String { tr("Last cleanup", "Dernier nettoyage", "Última limpieza", "Letzte Reinigung", "前回") }
    static var weeklyNote: String { tr("Only app caches, logs and developer caches; never the Trash, Mail attachments or iPhone backups. Runs while Clair is open (a missed week catches up), then a notification tells what was freed.", "Seulement les caches d'apps, journaux et caches de développement ; jamais la Corbeille, les pièces jointes de Mail ni les sauvegardes d'iPhone. Se lance quand Clair est ouvert (une semaine manquée est rattrapée), puis une notification indique ce qui a été libéré.", "Solo cachés de apps, registros y cachés de desarrollo; nunca la Papelera, adjuntos de Mail ni copias de iPhone. Se ejecuta con Clair abierto y avisa de lo liberado.", "Nur App-Caches, Protokolle und Entwickler-Caches; nie Papierkorb, Mail-Anhänge oder iPhone-Backups. Läuft, solange Clair offen ist, und meldet den freigegebenen Platz.", "アプリのキャッシュ・ログ・開発用キャッシュのみ。ゴミ箱、メール添付、iPhone バックアップは対象外。Clair の起動中に実行し、空いた容量を通知します。") }
    static var autoCleanDone: String { tr("Weekly cleanup done", "Nettoyage hebdomadaire terminé", "Limpieza semanal hecha", "Wöchentliche Reinigung erledigt", "毎週のクリーンアップ完了") }
    static func autoCleanFreed(_ s: String) -> String { tr("\(s) freed.", "\(s) libérés.", "\(s) liberados.", "\(s) freigegeben.", "\(s) 空きました。") }
    static var navMaintenance: String { tr("Maintenance", "Maintenance", "Mantenimiento", "Wartung", "メンテナンス") }
    static var navOptimization: String { tr("Optimization", "Optimisation", "Optimización", "Optimierung", "最適化") }
    static var navSmartScan: String { tr("Smart Scan", "Analyse", "Análisis", "Smart Scan", "スマートスキャン") }
    static var navSpaceLens: String { tr("Space Lens", "Loupe d'espace", "Lupa de espacio", "Speicherlupe", "容量ビュー") }
    static var navUninstaller: String { tr("Uninstaller", "Désinstallation", "Desinstalar", "Deinstallieren", "アンインストール") }
    static var navUpdates: String { tr("Updates", "Mises à jour", "Actualizaciones", "Updates", "アップデート") }
    static var noLeftovers: String { tr("No leftovers found.", "Aucun reste trouvé.", "No hay restos.", "Keine Reste gefunden.", "残りファイルはありません。") }
    static var openApp: String { tr("Open", "Ouvrir", "Abrir", "Öffnen", "開く") }
    static var openBastion: String { tr("Open Bastion", "Ouvrir Bastion", "Abrir Bastion", "Bastion öffnen", "Bastion を開く") }
    static var openClair: String { tr("Open Clair", "Ouvrir Clair", "Abrir Clair", "Clair öffnen", "Clair を開く") }
    static var optimizationSubtitle: String { tr("What starts by itself, and what uses the most resources right now.", "Ce qui démarre tout seul, et ce qui consomme le plus en ce moment.", "Lo que se inicia solo y lo que más recursos usa ahora.", "Was von selbst startet und was gerade am meisten verbraucht.", "自動起動するものと、今いちばん資源を使っているもの。") }
    static var pressScan: String { tr("Click Scan to start.", "Clique sur Analyser pour commencer.", "Haz clic en Analizar.", "Klicke auf Scannen.", "スキャンをクリックしてください。") }
    static var protection: String { tr("Protection", "Protection", "Protección", "Schutz", "保護") }
    static var protectionBastion: String { tr("Bastion watches for malware.", "Bastion surveille les logiciels malveillants.", "Bastion vigila el malware.", "Bastion überwacht Schadsoftware.", "Bastion がマルウェアを監視しています。") }
    static var protectionNoBastion: String { tr("Bastion, Clair's companion, finds and blocks malware.", "Bastion, le compagnon de Clair, trouve et bloque les malwares.", "Bastion, compañero de Clair, detecta y bloquea malware.", "Bastion, Clairs Begleiter, findet und blockiert Schadsoftware.", "Clair の仲間 Bastion がマルウェアを検出・遮断します。") }
    static var quit: String { tr("Quit Clair", "Quitter Clair", "Salir de Clair", "Clair beenden", "Clair を終了") }
    static var quitApp: String { tr("Quit", "Quitter", "Salir", "Beenden", "終了") }
    static var refresh: String { tr("Refresh", "Actualiser", "Actualizar", "Aktualisieren", "更新") }
    static var revealInFinder: String { tr("Show in Finder", "Afficher dans le Finder", "Mostrar en el Finder", "Im Finder zeigen", "Finder で表示") }
    static var run: String { tr("Run", "Lancer", "Ejecutar", "Ausführen", "実行") }
    static var scan: String { tr("Scan", "Analyser", "Analizar", "Scannen", "スキャン") }
    static var scanAgain: String { tr("Scan Again", "Analyser à nouveau", "Analizar de nuevo", "Erneut scannen", "再スキャン") }
    static var scanning: String { tr("Scanning…", "Analyse…", "Analizando…", "Scannt …", "スキャン中…") }
    static var scopeAllUsers: String { tr("All users", "Tous les utilisateurs", "Todos", "Alle Benutzer", "全ユーザ") }
    static var scopeSystem: String { tr("System", "Système", "Sistema", "System", "システム") }
    static var scopeUser: String { tr("You", "Toi", "Tú", "Du", "自分") }
    static var search: String { tr("Search", "Rechercher", "Buscar", "Suchen", "検索") }
    static var sectionApps: String { tr("Applications", "Applications", "Aplicaciones", "Programme", "アプリケーション") }
    static var sectionCleanup: String { tr("Cleanup", "Nettoyage", "Limpieza", "Bereinigung", "クリーンアップ") }
    static var sectionSpeed: String { tr("Speed", "Vitesse", "Velocidad", "Tempo", "スピード") }
    static var showMenuBar: String { tr("Show Clair in the menu bar", "Afficher Clair dans la barre de menus", "Mostrar Clair en la barra de menús", "Clair in der Menüleiste zeigen", "メニューバーに表示") }
    static var size: String { tr("Size", "Taille", "Tamaño", "Größe", "サイズ") }
    static var smartScanIntro: String { tr("One scan finds junk to clean, app updates and leftovers of old apps. Nothing is removed without you.", "Une seule analyse trouve les déchets, les mises à jour d'apps et les restes d'anciennes apps. Rien n'est supprimé sans toi.", "Un análisis encuentra basura, actualizaciones y restos de apps. Nada se borra sin ti.", "Ein Scan findet Datenmüll, App-Updates und Reste alter Apps. Nichts wird ohne dich entfernt.", "1回のスキャンでゴミ、アップデート、古いアプリの残りを見つけます。勝手には削除しません。") }
    static var smartScanSubtitle: String { tr("Your Mac, in one look.", "Ton Mac, en un coup d'œil.", "Tu Mac, de un vistazo.", "Dein Mac auf einen Blick.", "Mac をひと目で。") }
    static var sourceCode: String { tr("Source code on GitHub (MIT)", "Code source sur GitHub (MIT)", "Código fuente en GitHub (MIT)", "Quellcode auf GitHub (MIT)", "GitHub のソースコード（MIT）") }
    static var spaceLensHint: String { tr("Double-click a folder to open it. Right-click to show it in the Finder or move it to the Trash.", "Double-clique sur un dossier pour l'ouvrir. Clic droit pour l'afficher dans le Finder ou le mettre à la Corbeille.", "Doble clic para abrir una carpeta. Clic derecho para más opciones.", "Doppelklick öffnet einen Ordner. Rechtsklick für weitere Aktionen.", "ダブルクリックで開き、右クリックで操作。") }
    static var spaceLensSubtitle: String { tr("See what takes up space, folder by folder.", "Vois ce qui prend de la place, dossier par dossier.", "Mira qué ocupa espacio, carpeta a carpeta.", "Sieh, was Platz belegt, Ordner für Ordner.", "何が容量を使っているかフォルダごとに表示。") }
    static var trashFirstNote: String { tr("Everything else Clair removes goes to the Trash, so you can get it back.", "Tout le reste passe par la Corbeille : tu peux toujours le récupérer.", "Todo lo demás va a la Papelera: puedes recuperarlo.", "Alles andere landet im Papierkorb und lässt sich zurückholen.", "それ以外はゴミ箱に入るので元に戻せます。") }
    static var uninstall: String { tr("Uninstall", "Désinstaller", "Desinstalar", "Deinstallieren", "アンインストール") }
    static var uninstallFailed: String { tr("The app couldn't be uninstalled", "L'app n'a pas pu être désinstallée", "No se pudo desinstalar la app", "Die App konnte nicht deinstalliert werden", "アンインストールできませんでした") }
    static var uninstallerSubtitle: String { tr("Remove apps with the files they leave in your Library.", "Supprime les apps avec les fichiers qu'elles laissent dans ta Bibliothèque.", "Elimina apps con los archivos que dejan en tu Librería.", "Entferne Apps samt ihren Dateien in der Library.", "アプリとライブラリ内の関連ファイルを削除。") }
    static var updatesHint: String { tr("Clair checks apps that use Sparkle and App Store apps.", "Clair vérifie les apps qui utilisent Sparkle et celles de l'App Store.", "Clair revisa apps con Sparkle y del App Store.", "Clair prüft Apps mit Sparkle und aus dem App Store.", "Sparkle 対応アプリと App Store のアプリを確認します。") }
    static var updatesSubtitle: String { tr("Apps with a newer version available.", "Les apps qui ont une version plus récente.", "Apps con una versión más nueva.", "Apps mit neuerer Version.", "新しいバージョンがあるアプリ。") }
    static var version: String { tr("Version", "Version", "Versión", "Version", "バージョン") }

    static func canFree(_ s: String) -> String { tr("\(s) can be freed", "\(s) à libérer", "\(s) liberables", "\(s) freigebbar", "\(s) 解放可能") }
    static func cleanAmount(_ s: String) -> String { tr("Clean \(s)", "Nettoyer \(s)", "Limpiar \(s)", "\(s) bereinigen", "\(s) をクリーン") }
    static func diskFree(_ s: String) -> String { tr("\(s) free", "\(s) libres", "\(s) libres", "\(s) frei", "空き \(s)") }
    static func freed(_ s: String) -> String { tr("\(s) freed", "\(s) libérés", "\(s) liberados", "\(s) freigegeben", "\(s) 解放しました") }
    static func orphansFound(_ n: Int) -> String { tr("\(n) leftover(s) of deleted apps", "\(n) reste(s) d'apps supprimées", "\(n) resto(s) de apps borradas", "\(n) Rest(e) gelöschter Apps", "削除済みアプリの残り \(n) 件") }
    static func trashFilesConfirm(_ n: Int) -> String { tr("Move \(n) file(s) to the Trash?", "Mettre \(n) fichier(s) à la Corbeille ?", "¿Mover \(n) archivo(s) a la Papelera?", "\(n) Datei(en) in den Papierkorb legen?", "\(n) 件をゴミ箱に入れますか？") }
    static func trashSize(_ s: String) -> String { tr("Trash: \(s)", "Corbeille : \(s)", "Papelera: \(s)", "Papierkorb: \(s)", "ゴミ箱：\(s)") }
    static func uninstallConfirm(_ name: String) -> String { tr("Uninstall \(name)?", "Désinstaller \(name) ?", "¿Desinstalar \(name)?", "\(name) deinstallieren?", "\(name) をアンインストールしますか？") }
    static func uninstallDetail(_ n: Int) -> String { tr("The app and \(n) related item(s) go to the Trash.", "L'app et \(n) élément(s) associé(s) vont à la Corbeille.", "La app y \(n) elemento(s) relacionados van a la Papelera.", "Die App und \(n) zugehörige(s) Objekt(e) kommen in den Papierkorb.", "アプリと関連項目 \(n) 件をゴミ箱に入れます。") }
    static func updatesFound(_ n: Int) -> String { n == 0 ? tr("Apps up to date", "Apps à jour", "Apps al día", "Apps aktuell", "アプリは最新") : tr("\(n) update(s) available", "\(n) mise(s) à jour disponible(s)", "\(n) actualización(es)", "\(n) Update(s) verfügbar", "アップデート \(n) 件") }
}
