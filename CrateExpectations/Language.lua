local addonName, A = ...

-- Keys are English captions. Never translate game item names, search terms
-- or the shared Auctionator list name. Columns: de, es, fr, pl, pt, ru.
A.languages = {
    {"enUS", "English"}, {"deDE", "Deutsch"}, {"esES", "Español"},
    {"frFR", "Français"}, {"plPL", "Polski"}, {"ptBR", "Português (BR)"}, {"ruRU", "Русский"},
}
local columns = {deDE=1, esES=2, frFR=3, plPL=4, ptBR=5, ruRU=6}
local aliases = {enGB="enUS", esMX="esES", ptPT="ptBR"}
local column
A.phrases = {
    ["General"] = {"Allgemein", "General", "Général", "Ogólne", "Geral", "Общие"},
    ["Settings"] = {"Einstellungen", "Ajustes", "Réglages", "Ustawienia", "Ajustes", "Настройки"},
    ["Theme"] = {"Design", "Tema", "Thème", "Motyw", "Tema", "Тема"},
    ["Language"] = {"Sprache", "Idioma", "Langue", "Język", "Idioma", "Язык"},
    ["Automatic"] = {"Automatisch", "Automático", "Automatique", "Automatycznie", "Automático", "Автоматически"},
    ["Scale"] = {"Größe", "Escala", "Échelle", "Skala", "Escala", "Масштаб"},
    ["Search settings…"] = {"Einstellungen durchsuchen …", "Buscar ajustes…", "Rechercher un réglage…", "Szukaj w ustawieniach…", "Pesquisar ajustes…", "Поиск по настройкам…"},
    ["No matching settings"] = {"Keine passenden Einstellungen", "No se encontraron ajustes", "Aucun réglage trouvé", "Brak pasujących ustawień", "Nenhum ajuste encontrado", "Настройки не найдены"},
    ["Minimap button"] = {"Minikarten-Button", "Botón del minimapa", "Bouton de la minicarte", "Przycisk na minimapie", "Botão do minimapa", "Кнопка на миникарте"},
    ["Expand on hover"] = {"Bei Mauszeiger öffnen", "Abrir al pasar el cursor", "Ouvrir au survol", "Rozwiń po najechaniu", "Abrir ao passar o mouse", "Раскрывать при наведении"},
    ["Use global theme"] = {"Globales Design nutzen", "Usar el tema global", "Utiliser le thème global", "Używaj wspólnego motywu", "Usar tema global", "Использовать общую тему"},
    ["Follow the last theme picked in any SwicUI add-on. Turn off to restore this add-on's own theme."] = {
        "Verwendet das zuletzt in einem SwicUI-Addon gewählte Design. Ausschalten, um das eigene Design dieses Addons wiederherzustellen.",
        "Usa el último tema elegido en cualquier complemento de SwicUI. Desactiva esta opción para restaurar el tema propio de este complemento.",
        "Utilise le dernier thème choisi dans un addon SwicUI. Désactivez cette option pour rétablir le thème propre à cet addon.",
        "Używaj ostatniego motywu wybranego w dowolnym dodatku SwicUI. Wyłącz, aby przywrócić własny motyw tego dodatku.",
        "Usa o último tema escolhido em qualquer addon do SwicUI. Desative para restaurar o tema próprio deste addon.",
        "Использовать последнюю тему, выбранную в любом аддоне SwicUI. Отключите, чтобы вернуть собственную тему этого аддона."
    },
    ["Match my class"] = {"Passend zur Klasse", "Según mi clase", "Selon ma classe", "Dopasuj do klasy", "Usar minha classe", "По моему классу"},
    ["Class"] = {"Klasse", "Clase", "Classe", "Klasa", "Classe", "Класс"},
    ["Faction"] = {"Fraktion", "Facción", "Faction", "Frakcja", "Facção", "Фракция"},
    ["Festive"] = {"Feiertage", "Festivo", "Fêtes", "Świąteczne", "Festivo", "Праздники"},
    ["On"] = {"An", "Activado", "Oui", "Wł.", "Ativado", "Вкл."},
    ["Off"] = {"Aus", "Desactivado", "Non", "Wył.", "Desativado", "Выкл."},
    ["Alliance"] = {"Allianz", "Alianza", "Alliance", "Przymierze", "Aliança", "Альянс"},
    ["Horde"] = {"Horde", "Horda", "Horde", "Horda", "Horda", "Орда"},
    ["Winter Veil"] = {"Winterhauchfest", "Festival de Invierno", "Voile d’hiver", "Zimowa Uczta", "Véu de Inverno", "Зимний Покров"},
    ["Default"] = {"Standard", "Predeterminado", "Par défaut", "Domyślny", "Padrão", "По умолчанию"},
    ["Citadel"] = {"Zitadelle", "Ciudadela", "Citadelle", "Cytadela", "Cidadela", "Цитадель"},
    ["Emberforge"] = {"Glutschmiede", "Forja de ascuas", "Forge des braises", "Kuźnia Żaru", "Forja de Brasas", "Кузня углей"},
    ["Parchment"] = {"Pergament", "Pergamino", "Parchemin", "Pergamin", "Pergaminho", "Пергамент"},
    ["Warrior"] = {"Krieger", "Guerrero", "Guerrier", "Wojownik", "Guerreiro", "Воин"},
    ["Paladin"] = {"Paladin", "Paladín", "Paladin", "Paladyn", "Paladino", "Паладин"},
    ["Hunter"] = {"Jäger", "Cazador", "Chasseur", "Łowca", "Caçador", "Охотник"},
    ["Rogue"] = {"Schurke", "Pícaro", "Voleur", "Łotrzyk", "Ladino", "Разбойник"},
    ["Priest"] = {"Priester", "Sacerdote", "Prêtre", "Kapłan", "Sacerdote", "Жрец"},
    ["Shaman"] = {"Schamane", "Chamán", "Chaman", "Szaman", "Xamã", "Шаман"},
    ["Mage"] = {"Magier", "Mago", "Mage", "Mag", "Mago", "Маг"},
    ["Warlock"] = {"Hexenmeister", "Brujo", "Démoniste", "Czarnoksiężnik", "Bruxo", "Чернокнижник"},
    ["Druid"] = {"Druide", "Druida", "Druide", "Druid", "Druida", "Друид"},
    ["Drawer mode"] = {"Schubladenmodus", "Modo cajón", "Mode tiroir", "Tryb szuflady", "Modo gaveta", "Выдвижная панель"},
    ["Right-click for settings"] = {"Rechtsklick: Einstellungen", "Clic derecho para ajustes", "Clic droit : réglages", "Prawy przycisk: ustawienia", "Botão direito: configurações", "ПКМ: настройки"},
    ["Crates"] = {"Kisten", "Cajas", "Caisses", "Skrzynie", "Caixas", "Ящики"},
    ["Use bank stock"] = {"Bank einbeziehen", "Usar el banco", "Utiliser la banque", "Uwzględnij bank", "Usar itens do banco", "Учитывать банк"},
    ["Use alt stock"] = {"Twinks einbeziehen", "Usar otros personajes", "Utiliser les rerolls", "Uwzględnij alty", "Usar outros personagens", "Учитывать альтов"},
    ["Collect before buying"] = {"Erst abholen, dann kaufen", "Retirar antes de comprar", "Retirer avant d’acheter", "Odbierz przed zakupem", "Retire antes de comprar", "Забрать до покупки"},
    ["Same server and faction"] = {"Gleicher Server und Fraktion", "Mismo servidor y facción", "Même serveur et faction", "Ten sam serwer i frakcja", "Mesmo servidor e facção", "Та же фракция и сервер"},
    ["Off for a floating window"] = {"Aus: freies Fenster", "Desactiva para usar una ventana", "Désactiver pour une fenêtre libre", "Wyłącz, aby użyć okna", "Desative para usar uma janela", "Выкл.: отдельное окно"},
    ["Left-click: crates. Right-click: settings."] = {
        "Linksklick: Kisten. Rechtsklick: Einstellungen.", "Clic izquierdo: cajas. Clic derecho: ajustes.",
        "Clic gauche : caisses. Clic droit : réglages.", "LPM: skrzynie. PPM: ustawienia.",
        "Clique esquerdo: caixas. Clique direito: ajustes.", "ЛКМ: ящики. ПКМ: настройки."
    },

    ["Read the label"] = {"Etikett lesen", "Lee la etiqueta", "Lire l’étiquette", "Odczytaj etykietę", "Leia a etiqueta", "Прочтите этикетку"},
    ["Label not loaded"] = {"Etikett nicht geladen", "Etiqueta sin cargar", "Étiquette non chargée", "Nie wczytano etykiety", "Etiqueta não carregada", "Этикетка не загружена"},
    ["Requires level %d"] = {"Benötigt Stufe %d", "Requiere nivel %d", "Niveau %d requis", "Wymagany poziom: %d", "Requer nível %d", "Нужен уровень %d"},
    ["No Waylaid Crates in your bags."] = {"Keine Kisten im Gepäck.", "No hay cajas en tus bolsas.", "Aucune caisse dans vos sacs.", "Brak skrzyń w torbach.", "Nenhuma caixa nas bolsas.", "В сумках нет ящиков."},
    ["None in your bags"] = {"Keine in den Taschen", "Nada en las bolsas", "Rien dans les sacs", "Brak w torbach", "Nada nas bolsas", "В сумках нет"},
    ["Ready"] = {"Bereit", "Listo", "Prêt", "Gotowe", "Pronto", "Готово"},
    ["Ready in bags"] = {"In Taschen bereit", "Listo en las bolsas", "Prêt dans les sacs", "Gotowe w torbach", "Pronto nas bolsas", "Всё в сумках"},
    ["%d / %d ready in bags"] = {"%d / %d in Taschen bereit", "%d / %d listos en bolsas", "%d / %d prêts dans les sacs", "%d / %d gotowe w torbach", "%d / %d prontos nas bolsas", "%d / %d готовы в сумках"},
    ["%d ready · %d items to buy"] = {"%d bereit · %d kaufen", "%d listas · %d por comprar", "%d prêtes · %d à acheter", "%d gotowe · do kupienia: %d", "%d prontas · %d a comprar", "%d готово · купить: %d"},
    ["%d ready   %d to buy   %d unplanned"] = {
        "%d bereit   %d kaufen   %d offen", "%d listas   %d comprar   %d sin plan",
        "%d prêtes   %d à acheter   %d à voir", "%d got.   %d kup   %d bez planu",
        "%d prontas   %d comprar   %d sem plano", "%d готово   %d купить   %d без плана"
    },
    ["%d crates need a choice"] = {"%d Kisten offen", "%d cajas sin elegir", "%d caisses à compléter", "Skrzynie bez wyboru: %d", "%d caixas sem escolha", "Без выбора: %d"},
    ["%d unplanned · not included"] = {"%d offen · nicht enthalten", "%d sin plan · excluidas", "%d sans choix · exclues", "Bez planu: %d · pominięto", "%d sem plano · excluídas", "%d без плана · исключены"},
    ["Ready means all materials are in your bags. Click for pickups and purchases."] = {
        "Bereit: Alle Materialien sind in deinen Taschen. Klicken für Abholungen und Einkäufe.",
        "Listo: tienes todos los materiales en las bolsas. Haz clic para ver qué retirar y comprar.",
        "Prêt : tous les matériaux sont dans vos sacs. Cliquez pour voir les retraits et les achats.",
        "Gotowe: masz wszystkie materiały w torbach. Kliknij, aby sprawdzić, co odebrać i kupić.",
        "Pronto: todos os materiais estão nas bolsas. Clique para ver o que retirar e comprar.",
        "Готово: все материалы в сумках. Нажмите, чтобы узнать, что забрать и купить."
    },
    ["Collect"] = {"Abholen", "Retirar", "Retirer", "Odbierz", "Retirar", "Забрать"},
    ["Back"] = {"Zurück", "Atrás", "Retour", "Wstecz", "Voltar", "Назад"},
    ["View"] = {"Ansehen", "Ver", "Voir", "Pokaż", "Ver", "Открыть"},
    ["Compare"] = {"Vergleichen", "Comparar", "Comparer", "Porównaj", "Comparar", "Сравнить"},
    ["Auto"] = {"Auto", "Auto", "Auto", "Auto", "Auto", "Авто"},
    ["Pin"] = {"Fix", "Fijar", "Épingler", "Przypnij", "Fixar", "Закрепить"},
    ["Choose a bundle"] = {"Paket wählen", "Elige un lote", "Choisir un lot", "Wybierz zestaw", "Escolha um lote", "Выберите набор"},
    ["Choose one bundle · click to pin"] = {"Ein Paket per Klick fixieren", "Haz clic para fijar un lote", "Cliquez pour fixer un lot", "Kliknij zestaw, aby go przypiąć", "Clique para fixar um lote", "Нажмите, чтобы выбрать набор"},
    ["Pinned · click again for Auto"] = {"Fixiert · erneut klicken für Auto", "Fijado · pulsa de nuevo para Auto", "Épinglé · recliquez pour Auto", "Przypięto · kliknij ponownie: Auto", "Fixo · clique de novo para Auto", "Закреплено · ещё раз для авто"},
    ["Click to compare all bundles."] = {
        "Klicken, um alle Pakete zu vergleichen.", "Haz clic para comparar todos los lotes.",
        "Cliquez pour comparer tous les lots.", "Kliknij, aby porównać zestawy.",
        "Clique para comparar todos os lotes.", "Нажмите, чтобы сравнить все наборы."
    },
    ["%d × %s"] = {"%d × %s", "%d × %s", "%d × %s", "%d × %s", "%d × %s", "%d × %s"},
    ["%d × %s · buy %d"] = {"%d × %s · %d kaufen", "%d × %s · comprar %d", "%d × %s · acheter %d", "%d × %s · kup %d", "%d × %s · comprar %d", "%d × %s · купить %d"},
    ["%d × %s · collect %d"] = {"%d × %s · %d holen", "%d × %s · retirar %d", "%d × %s · retirer %d", "%d × %s · odbierz %d", "%d × %s · retirar %d", "%d × %s · взять %d"},
    ["%d reserved for other crates."] = {
        "%d für andere Kisten reserviert.", "%d reservados para otras cajas.",
        "%d réservés pour d’autres caisses.", "Zarezerwowano dla innych skrzyń: %d.",
        "%d reservados para outras caixas.", "Для других ящиков отложено: %d."
    },
    ["Use %d bags · %d bank · %d alts · buy %d"] = {
        "Taschen %d · Bank %d · Twinks %d · Kaufen %d", "Bolsas %d · Banco %d · Otros %d · Comprar %d",
        "Sacs %d · Banque %d · Rerolls %d · Acheter %d", "Torby %d · Bank %d · Alty %d · Kup %d",
        "Bolsas %d · Banco %d · Outros %d · Comprar %d", "Сумки %d · Банк %d · Альты %d · Купить %d"
    },
    ["Bags %d   Bank %d   Alts %d   Buy %d"] = {
        "Taschen %d  Bank %d  Alts %d  Kauf %d", "Bolsas %d  Banco %d  Alts %d  Compra %d",
        "Sacs %d  Banque %d  Alts %d  Achat %d", "Torby %d   Bank %d   Alty %d   Kup %d",
        "Bolsas %d  Banco %d  Alts %d  Compra %d", "Сумки %d  Банк %d  Альты %d  Купить %d"
    },
    ["%d in bags · %d bank · %d alts"] = {
        "Taschen %d · Bank %d · Twinks %d", "Bolsas %d · Banco %d · Otros %d",
        "Sacs %d · Banque %d · Rerolls %d", "Torby %d · Bank %d · Alty %d",
        "Bolsas %d · Banco %d · Outros %d", "Сумки %d · Банк %d · Альты %d"
    },
    ["%s: %d in bags · %s"] = {"%s: %d in Taschen · %s", "%s: %d en bolsas · %s", "%s : %d en sacs · %s", "%s: %d w torbach · %s", "%s: %d nas bolsas · %s", "%s: %d в сумках · %s"},
    ["%s: %d in bank · %s"] = {"%s: %d auf der Bank · %s", "%s: %d en banco · %s", "%s : %d en banque · %s", "%s: %d w banku · %s", "%s: %d no banco · %s", "%s: %d в банке · %s"},
    ["Item not cached · check stock"] = {
        "Nicht geladen · Bestand prüfen", "Sin cargar · revisa existencias",
        "Non chargé · vérifier les stocks", "Nie wczytano · sprawdź zapasy",
        "Não carregado · confira o estoque", "Не загружено · проверьте запас"
    },
    ["Item not cached. Counts unverified."] = {
        "Gegenstand nicht geladen. Bestand ungeprüft.", "Objeto sin cargar. Cantidades sin verificar.",
        "Objet non chargé. Quantités non vérifiées.", "Nie wczytano przedmiotu. Ilości niepotwierdzone.",
        "Item não carregado. Quantidades não verificadas.", "Предмет не загружен. Количество не проверено."
    },

    ["Price sources"] = {"Preisquellen", "Fuentes de precios", "Sources des prix", "Źródła cen", "Fontes de preços", "Источники цен"},
    ["Auction estimates"] = {"Geschätzte Preise", "Precios estimados", "Prix estimés", "Szacowane ceny", "Preços estimados", "Оценка цен"},
    ["No price"] = {"Kein Preis", "Sin precio", "Prix inconnu", "Brak ceny", "Sem preço", "Нет цены"},
    ["No stock"] = {"Vergriffen", "Agotado", "Épuisé", "Brak ofert", "Esgotado", "Нет лотов"},
    ["Low stock"] = {"Zu wenig", "Insuficiente", "Insuffisant", "Za mało", "Insuficiente", "Мало лотов"},
    ["Unpriced"] = {"Ohne Preis", "Sin precio", "Sans prix", "Brak wyceny", "Sem preço", "Без цены"},
    ["No auction data"] = {"Keine Auktionsdaten", "Sin datos de subasta", "Aucune donnée d’enchères", "Brak danych z aukcji", "Sem dados de leilão", "Нет данных аукциона"},
    ["Scan recommended"] = {"Scan empfohlen", "Escaneo recomendado", "Analyse conseillée", "Zalecane skanowanie", "Varredura recomendada", "Нужно сканирование"},
    ["%d old · %d unknown · %d limited"] = {
        "%d alt · %d fehlen · %d knapp", "%d antiguos · %d sin datos · %d escasos",
        "%d anciens · %d inconnus · %d limités", "Stare: %d · Brak: %d · Mało: %d",
        "%d antigos · %d sem dados · %d raros", "%d старых · %d без цен · %d мало"
    },
    ["%d missing"] = {"%d fehlen", "Faltan %d", "Manque : %d", "Brakuje: %d", "Faltam %d", "Не хватает: %d"},
    ["Refresh auction prices"] = {"Auktionspreise aktualisieren", "Actualizar precios de subasta", "Actualiser les prix d’enchères", "Odśwież ceny aukcji", "Atualizar preços de leilão", "Обновить цены аукциона"},
    ["Refresh prices"] = {"Preise aktualisieren", "Actualizar precios", "Actualiser les prix", "Odśwież ceny", "Atualizar preços", "Обновить цены"},
    ["Check prices"] = {"Preise prüfen", "Ver precios", "Voir les prix", "Sprawdź ceny", "Ver preços", "Проверить цены"},
    ["Recheck"] = {"Prüfen", "Revisar", "Vérifier", "Sprawdź", "Verificar", "Проверить"},
    ["Scan again"] = {"Neu scannen", "Reescanear", "Réanalyser", "Skanuj znów", "Reescanear", "Сканировать"},
    ["Scan the auction house"] = {"Auktionshaus scannen", "Escanear las subastas", "Analyser les enchères", "Skanuj dom aukcyjny", "Escanear leilões", "Сканировать аукцион"},
    ["Old, missing or limited listings"] = {
        "Alte, fehlende oder knappe Angebote", "Ofertas antiguas, escasas o sin datos",
        "Offres anciennes, absentes ou rares", "Nieaktualne lub brakujące oferty",
        "Ofertas antigas, ausentes ou escassas", "Лоты устарели, отсутствуют или редки"
    },
    ["Run a full scan in Auctionator or Mastercraft, then click to reread prices. No scan starts automatically."] = {
        "Vollständigen Scan in Auctionator oder Mastercraft ausführen. Dann hier klicken, um die Preise neu zu laden. Kein automatischer Scan.",
        "Escanea todo en Auctionator o Mastercraft y pulsa aquí para releer los precios. El escaneo no es automático.",
        "Lancez une analyse complète dans Auctionator ou Mastercraft puis cliquez ici pour relire les prix. Aucune analyse automatique.",
        "Wykonaj pełny skan w Auctionator lub Mastercraft i kliknij tutaj, aby odświeżyć ceny. Skan nie uruchamia się sam.",
        "Faça uma varredura completa no Auctionator ou Mastercraft e clique aqui para reler os preços. Não há varredura automática.",
        "Запустите полное сканирование в Auctionator или Mastercraft, затем нажмите здесь для обновления цен. Автосканирования нет."
    },
    ["today"] = {"heute", "hoy", "aujourd’hui", "dziś", "hoje", "сегодня"},
    ["unknown"] = {"unbekannt", "desconocido", "inconnu", "nieznane", "desconhecido", "неизвестно"},
    ["%s  ·  %s  ·  %s each%s"] = {
        "%s  ·  %s  ·  je %s%s", "%s  ·  %s  ·  %s c/u%s", "%s  ·  %s  ·  %s l’unité%s",
        "%s  ·  %s  ·  %s/szt.%s", "%s  ·  %s  ·  %s cada%s", "%s  ·  %s  ·  %s за шт.%s"
    },
    [" (rescan)"] = {" (neu scannen)", " (reescanear)", " (réanalyser)", " (ponów skan)", " (reescanear)", " (обновите)"},
    ["%d listed at scan time"] = {
        "%d beim Scan angeboten", "%d en venta durante el escaneo", "%d en vente lors de l’analyse",
        "Na sprzedaż podczas skanu: %d", "%d à venda na varredura", "На момент сканирования в продаже: %d"
    },
    ["No price. Scan in Mastercraft or Auctionator."] = {
        "Kein Preis. In Mastercraft oder Auctionator scannen.", "Sin precio. Escanea con Mastercraft o Auctionator.",
        "Prix inconnu. Analysez avec Mastercraft ou Auctionator.", "Brak ceny. Zeskanuj w Mastercraft lub Auctionator.",
        "Sem preço. Escaneie com Mastercraft ou Auctionator.", "Нет цены. Запустите сканирование в Mastercraft или Auctionator."
    },

    ["Shopping list"] = {"Einkaufsliste", "Lista de compras", "Liste de courses", "Lista zakupów", "Lista de compras", "Список покупок"},
    ["Buy %d × %s"] = {"Kaufe %d × %s", "Compra %d × %s", "Acheter %d × %s", "Kup %d × %s", "Compre %d × %s", "Купить %d × %s"},
    ["Buy %d"] = {"Kaufe %d", "Compra %d", "Acheter %d", "Kup %d", "Compre %d", "Купить %d"},
    ["Pick up %d × %s"] = {"Hole %d × %s", "Retira %d × %s", "Retirer %d × %s", "Odbierz %d × %s", "Retire %d × %s", "Взять %d × %s"},
    ["Only the selected bundles"] = {"Nur gewählte Pakete", "Solo los lotes elegidos", "Lots sélectionnés uniquement", "Tylko wybrane zestawy", "Só os lotes escolhidos", "Только выбранные наборы"},
    ["Send to Auctionator"] = {"An Auctionator senden", "Enviar a Auctionator", "Envoyer à Auctionator", "Wyślij do Auctionatora", "Enviar ao Auctionator", "В Auctionator"},
    ["Replace Crate Expectations list"] = {
        "Ersetzt die Liste Crate Expectations", "Reemplaza la lista Crate Expectations",
        "Remplace la liste Crate Expectations", "Zastąpi listę Crate Expectations",
        "Substitui a lista Crate Expectations", "Заменит список Crate Expectations"
    },
    ["Replace only the Auctionator list named Crate Expectations. No automatic purchases."] = {
        "Ersetzt nur die Auctionator-Liste Crate Expectations. Kein automatischer Kauf.",
        "Solo reemplaza la lista Crate Expectations de Auctionator. No compra nada automáticamente.",
        "Remplace uniquement la liste Crate Expectations d’Auctionator. Aucun achat automatique.",
        "Zastępuje tylko listę Crate Expectations w Auctionatorze. Nie kupuje automatycznie.",
        "Substitui apenas a lista Crate Expectations do Auctionator. Sem compras automáticas.",
        "Заменит только список Crate Expectations в Auctionator. Без автоматических покупок."
    },
    ["Review list"] = {"Liste prüfen", "Revisar lista", "Vérifier la liste", "Sprawdź listę", "Revisar lista", "Сверить список"},
    ["Prices changed. Review before export."] = {
        "Preise geändert. Vor dem Export prüfen.", "Los precios cambiaron. Revisa la lista antes de exportar.",
        "Les prix ont changé. Vérifiez avant l’export.", "Ceny się zmieniły. Sprawdź przed eksportem.",
        "Os preços mudaram. Confira antes de exportar.", "Цены изменились. Проверьте список перед экспортом."
    },
    ["Stock or prices changed. Review the list before exporting."] = {
        "Bestand oder Preise geändert. Prüfe die Liste vor dem Export.",
        "Han cambiado las existencias o los precios. Revisa la lista antes de exportar.",
        "Stocks ou prix modifiés. Vérifiez la liste avant l’export.",
        "Zmieniły się zapasy lub ceny. Sprawdź listę przed eksportem.",
        "O estoque ou os preços mudaram. Confira a lista antes de exportar.",
        "Запасы или цены изменились. Проверьте список перед экспортом."
    },
    ["Enable Auctionator to export a shopping list."] = {
        "Aktiviere Auctionator für den Export der Einkaufsliste.", "Activa Auctionator para exportar la lista de compras.",
        "Activez Auctionator pour exporter la liste de courses.", "Włącz Auctionator, aby wyeksportować listę zakupów.",
        "Ative o Auctionator para exportar a lista de compras.", "Для экспорта списка покупок включите Auctionator."
    },
    ["Nothing to buy."] = {"Nichts zu kaufen.", "Nada que comprar.", "Rien à acheter.", "Nic do kupienia.", "Nada para comprar.", "Покупки не нужны."},
    ["Incomplete shopping list."] = {"Einkaufsliste unvollständig.", "Lista de compras incompleta.", "Liste de courses incomplète.", "Niepełna lista zakupów.", "Lista de compras incompleta.", "Неполный список покупок."},
    ["Incomplete shopping list. Check item names and quantities."] = {
        "Liste unvollständig. Prüfe Namen und Mengen.", "Lista incompleta. Revisa los nombres y las cantidades.",
        "Liste incomplète. Vérifiez les noms et les quantités.", "Lista niepełna. Sprawdź nazwy i ilości przedmiotów.",
        "Lista incompleta. Confira os nomes e as quantidades.", "Список неполный. Проверьте названия и количество."
    },
    ["Auctionator could not encode the full list."] = {
        "Auctionator konnte nicht alle Einträge umwandeln.", "Auctionator no pudo convertir toda la lista.",
        "Auctionator n’a pas pu convertir toute la liste.", "Auctionator nie zdołał przekonwertować całej listy.",
        "O Auctionator não conseguiu converter a lista inteira.", "Auctionator не удалось преобразовать весь список."
    },
    ["Auctionator could not save the list."] = {
        "Auctionator konnte die Liste nicht speichern.", "Auctionator no pudo guardar la lista.",
        "Auctionator n’a pas pu enregistrer la liste.", "Auctionator nie zdołał zapisać listy.",
        "O Auctionator não conseguiu salvar a lista.", "Auctionator не удалось сохранить список."
    },
    ["Open Crate Expectations in Auctionator’s Shopping tab."] = {
        "Öffne Crate Expectations im Einkaufstab von Auctionator.", "Abre Crate Expectations en la pestaña de compras de Auctionator.",
        "Ouvrez Crate Expectations dans l’onglet Achats d’Auctionator.", "Otwórz Crate Expectations na karcie zakupów w Auctionatorze.",
        "Abra Crate Expectations na aba de compras do Auctionator.", "Откройте Crate Expectations на вкладке покупок Auctionator."
    },
    ["Current profession"] = {"Aktueller Beruf", "Profesión actual", "Métier actuel", "Bieżąca profesja", "Profissão atual", "Текущая профессия"},
    ["Right-click: find in the open Skillet profession."] = {
        "Rechtsklick: im offenen Skillet-Beruf suchen.", "Clic derecho: buscar en la profesión abierta en Skillet.",
        "Clic droit : chercher dans le métier ouvert dans Skillet.", "PPM: szukaj w otwartej profesji w Skillet.",
        "Clique direito: buscar na profissão aberta no Skillet.", "ПКМ: найти в открытой профессии Skillet."
    },
    ["Wait for the item name to load."] = {
        "Warte, bis der Gegenstandsname geladen ist.", "Espera a que se cargue el nombre del objeto.",
        "Attendez le chargement du nom de l’objet.", "Poczekaj na wczytanie nazwy przedmiotu.",
        "Aguarde o carregamento do nome do item.", "Подождите, пока загрузится название предмета."
    },
    ["Open the matching profession in Skillet first."] = {
        "Öffne zuerst den passenden Beruf in Skillet.", "Abre primero la profesión adecuada en Skillet.",
        "Ouvrez d’abord le métier correspondant dans Skillet.", "Najpierw otwórz właściwą profesję w Skillet.",
        "Primeiro abra a profissão certa no Skillet.", "Сначала откройте нужную профессию в Skillet."
    },
    ["Skillet could not search for this item."] = {
        "Skillet konnte nicht nach diesem Gegenstand suchen.", "Skillet no pudo buscar este objeto.",
        "Skillet n’a pas pu rechercher cet objet.", "Skillet nie zdołał wyszukać tego przedmiotu.",
        "O Skillet não conseguiu buscar este item.", "Skillet не удалось найти этот предмет."
    },

    ["To do"] = {"Aufgaben", "Pendientes", "À faire", "Do zrobienia", "A fazer", "Задачи"},
    ["Bags"] = {"Taschen", "Bolsas", "Sacs", "Torby", "Bolsas", "Сумки"},
    ["Bank"] = {"Bank", "Banco", "Banque", "Bank", "Banco", "Банк"},
    ["Alts"] = {"Twinks", "Alts", "Rerolls", "Alty", "Alts", "Альты"},
    ["AH"] = {"AH", "Subasta", "HV", "AH", "Leilão", "Аукцион"},
    ["Need"] = {"Bedarf", "Total", "Requis", "Trzeba", "Total", "Нужно"},
    ["Buy"] = {"Kauf", "Falta", "Achat", "Kup", "Falta", "Куп."},
    ["Cost"] = {"Kosten", "Coste", "Coût", "Koszt", "Custo", "Цена"},
    ["Material"] = {"Material", "Material", "Matériau", "Materiał", "Material", "Материал"},
    ["Source"] = {"Quelle", "Origen", "Source", "Źródło", "Origem", "Источник"},
    ["Save plan"] = {"Plan speichern", "Guardar plan", "Enregistrer le plan", "Zapisz plan", "Salvar plano", "Сохранить план"},
    ["Plan saved"] = {"Plan gespeichert", "Plan guardado", "Plan enregistré", "Plan zapisany", "Plano salvo", "План сохранён"},
    ["Skip"] = {"Auslassen", "Omitir", "Ignorer", "Pomiń", "Pular", "Пропустить"},
    ["Resume"] = {"Fortsetzen", "Reanudar", "Reprendre", "Wznów", "Retomar", "Вернуть"},
    ["Skipped"] = {"Ausgelassen", "Omitida", "Ignorée", "Pominięto", "Ignorada", "Пропущено"},
    ["Wait for %d"] = {"Auf %d warten", "Esperar %d", "Attendre %d", "Czekaj na %d", "Aguardar %d", "Подождать: %d"},
    ["Fill crate"] = {"Kiste füllen", "Llenar caja", "Remplir la caisse", "Wypełnij skrzynię", "Encher caixa", "Наполнить ящик"},
    ["Withdraw %d"] = {"%d abheben", "Retirar %d", "Retirer %d", "Wyjmij %d", "Retirar %d", "Взять из банка: %d"},
    ["Fetch %d"] = {"%d holen", "Recoger %d", "Récupérer %d", "Odbierz %d", "Buscar %d", "Забрать: %d"},
    ["Read label"] = {"Etikett lesen", "Leer etiqueta", "Lire l’étiquette", "Odczytaj etykietę", "Ler etiqueta", "Прочесть этикетку"},
    ["Pick a bundle"] = {"Paket wählen", "Elige un lote", "Choisir un lot", "Wybierz zestaw", "Escolha um lote", "Выберите набор"},
    ["Select a crate"] = {"Kiste wählen", "Elige una caja", "Choisir une caisse", "Wybierz skrzynię", "Escolha uma caixa", "Выберите ящик"},
    ["Visit your bank"] = {"Zur Bank gehen", "Ve al banco", "Aller à la banque", "Odwiedź bank", "Vá ao banco", "Сходите в банк"},
    ["Materials"] = {"Materialien", "Materiales", "Matériaux", "Materiały", "Materiais", "Материалы"},
    ["Show plan"] = {"Plan anzeigen", "Ver plan", "Voir le plan", "Pokaż plan", "Ver plano", "Открыть план"},
    ["No purchases needed"] = {"Kein Einkauf nötig", "No hace falta comprar", "Aucun achat nécessaire", "Nie trzeba nic kupować", "Nada a comprar", "Покупки не нужны"},
    ["Choose an alt"] = {"Twink wählen", "Elige otro personaje", "Choisir un reroll", "Wybierz alta", "Escolha outro personagem", "Выберите альта"},
    ["Not in combat"] = {"Nicht im Kampf", "Fuera de combate", "Hors combat", "Poza walką", "Fora de combate", "Вне боя"},
    ["Saved"] = {"Gespeichert", "Guardado", "Enregistré", "Zapisano", "Salvo", "Сохранено"},
    ["Use bags first, then the selected source."] = {
        "Erst Taschen, dann die gewählte Quelle nutzen.", "Usa primero las bolsas y luego el origen elegido.",
        "Utiliser les sacs en premier, puis la source choisie.", "Najpierw użyj zapasów z toreb, potem wybranego źródła.",
        "Use primeiro as bolsas e depois a origem escolhida.", "Сначала из сумок, затем из выбранного источника."
    },
    ["Click to save the current material on every planned crate."] = {
        "Klicken, um das Material für jede geplante Kiste zu speichern.", "Haz clic para guardar el material de cada caja del plan.",
        "Cliquez pour enregistrer le matériau choisi pour chaque caisse du plan.", "Kliknij, aby zapisać materiał dla każdej skrzyni w planie.",
        "Clique para salvar o material escolhido para cada caixa do plano.", "Нажмите, чтобы сохранить материал для каждого ящика в плане."
    },
    ["Ready to fill"] = {"Füllbereit", "Lista para llenar", "Prête à remplir", "Gotowa", "Pronta", "К заполнению"},
    ["Short"] = {"Es fehlt etwas", "Falta material", "Incomplet", "Brakuje", "Falta material", "Не хватает"},
    ["Skipped crates are excluded from shopping."] = {
        "Ausgelassene Kisten zählen nicht zum Einkauf.", "Las cajas omitidas no se incluyen en la compra.",
        "Les caisses ignorées sont exclues des achats.", "Pominięte skrzynie nie trafiają na listę zakupów.",
        "Caixas ignoradas não entram na lista de compras.", "Пропущенные ящики не входят в список покупок."
    },
    ["Shopping list updated."] = {
        "Einkaufsliste aktualisiert.", "Lista de compras actualizada.",
        "Liste de courses actualisée.", "Zaktualizowano listę zakupów.",
        "Lista de compras atualizada.", "Список покупок обновлён."
    },
    ["Select materials in your bags."] = {
        "Wähle Material in deinen Taschen.", "Elige materiales de tus bolsas.",
        "Choisissez les matériaux dans vos sacs.", "Wybierz materiały z toreb.",
        "Escolha os materiais nas bolsas.", "Выберите материалы в сумках."
    },
    ["Combine into one stack."] = {
        "Zu einem Stapel zusammenlegen.", "Agrupa en una sola pila.",
        "Regroupez tout en une pile.", "Połącz w jeden stos.",
        "Junte tudo em uma pilha.", "Объедините в одну стопку."
    },
    ["Close other interactions first."] = {
        "Schließe erst die anderen Dialoge.", "Cierra antes las demás interacciones.",
        "Fermez d’abord les autres dialogues.", "Najpierw zamknij inne okna interakcji.",
        "Feche as outras interações primeiro.", "Сначала закройте другие диалоги."
    },
    ["Check your bags and try again."] = {
        "Prüfe deine Taschen und versuche es erneut.", "Revisa tus bolsas e inténtalo de nuevo.",
        "Vérifiez vos sacs et réessayez.", "Sprawdź torby i spróbuj ponownie.",
        "Confira as bolsas e tente de novo.", "Проверьте сумки и повторите попытку."
    },
    ["Open your character bank first."] = {
        "Öffne zuerst deine persönliche Bank.", "Abre primero el banco del personaje.",
        "Ouvrez d’abord la banque du personnage.", "Najpierw otwórz bank postaci.",
        "Abra primeiro o banco do personagem.", "Сначала откройте банк персонажа."
    },
    ["Finish combat or clear your cursor first."] = {
        "Beende erst den Kampf oder leere den Mauszeiger.", "Sal del combate o suelta el objeto del cursor.",
        "Terminez le combat ou libérez le curseur.", "Zakończ walkę lub odłóż przedmiot z kursora.",
        "Saia do combate ou solte o item do cursor.", "Выйдите из боя или освободите курсор."
    },
    ["The crate or stock changed. Refresh and try again."] = {
        "Kiste oder Bestand geändert. Aktualisieren und erneut versuchen.", "Cambió la caja o el inventario. Actualiza e inténtalo de nuevo.",
        "La caisse ou le stock a changé. Actualisez et réessayez.", "Zmieniła się skrzynia lub zapasy. Odśwież i spróbuj ponownie.",
        "A caixa ou o estoque mudou. Atualize e tente de novo.", "Ящик или запасы изменились. Обновите и повторите попытку."
    },
    ["No unlocked stack in your character bank."] = {
        "Kein verfügbarer Stapel in deiner persönlichen Bank.", "No hay pilas desbloqueadas en el banco del personaje.",
        "Aucune pile disponible dans la banque du personnage.", "Brak dostępnego stosu w banku postaci.",
        "Não há pilhas disponíveis no banco do personagem.", "В банке персонажа нет доступных стопок."
    },
    ["Make room in your bags first."] = {
        "Schaffe zuerst Platz in deinen Taschen.", "Haz sitio en tus bolsas primero.",
        "Libérez d’abord de la place dans vos sacs.", "Najpierw zrób miejsce w torbach.",
        "Abra espaço nas bolsas primeiro.", "Сначала освободите место в сумках."
    },
    ["Transfer failed. Check your bags and cursor."] = {
        "Transfer fehlgeschlagen. Prüfe Taschen und Mauszeiger.", "Error al transferir. Revisa las bolsas y el cursor.",
        "Échec du transfert. Vérifiez les sacs et le curseur.", "Przenoszenie nie powiodło się. Sprawdź torby i kursor.",
        "Falha na transferência. Confira as bolsas e o cursor.", "Не удалось перенести. Проверьте сумки и курсор."
    },
    ["In your bags"] = {"In deinen Taschen", "En tus bolsas", "Dans vos sacs", "W torbach", "Nas suas bolsas", "В сумках"},
    ["Select a bundle first."] = {
        "Wähle zuerst ein Paket.", "Elige primero un lote.",
        "Choisissez d’abord un lot.", "Najpierw wybierz zestaw.",
        "Escolha um lote primeiro.", "Сначала выберите набор."
    },
    ["Next step"] = {"Nächster Schritt", "Siguiente paso", "Étape suivante", "Następny krok", "Próximo passo", "Далее"},
    ["Pick up"] = {"Abholen", "Recoger", "Récupérer", "Odbierz", "Retirar", "Забрать"},
    ["Plan"] = {"Plan", "Plan", "Plan", "Plan", "Plano", "План"},
    ["Auto · click to change"] = {
        "Auto · per Klick ändern", "Auto · clic para cambiar",
        "Auto · cliquez pour changer", "Auto · kliknij, aby zmienić",
        "Auto · clique para mudar", "Авто · нажмите для смены"
    },
    ["Save your choices"] = {"Auswahl speichern", "Guardar selección", "Enregistrer vos choix", "Zapisz wybór", "Salvar escolhas", "Сохранить выбор"},
    ["Use your bags, bank and alts first."] = {
        "Erst Taschen, Bank und Twinks nutzen.", "Usa primero bolsas, banco y otros personajes.",
        "Utilisez d’abord les sacs, la banque et les rerolls.", "Najpierw użyj zapasów z toreb, banku i altów.",
        "Use bolsas, banco e outros personagens primeiro.", "Сначала из сумок, банка и от альтов."
    },
    ["Select a material to plan this crate."] = {
        "Wähle ein Material für diese Kiste.", "Elige un material para esta caja.",
        "Choisissez un matériau pour cette caisse.", "Wybierz materiał do tej skrzyni.",
        "Escolha um material para esta caixa.", "Выберите материал для ящика."
    },
    ["Review purchases"] = {"Einkäufe prüfen", "Revisar compras", "Vérifier les achats", "Sprawdź zakupy", "Revisar compras", "Проверить покупки"},
    ["Follow prices"] = {"Preise verfolgen", "Seguir precios", "Suivre les prix", "Śledź ceny", "Acompanhar preços", "Следить за ценами"},

    ["AH cost"] = {"AH-Kosten", "Subasta: coste", "Coût à l’HV", "Koszt na AH", "Custo no leilão", "На аукционе"},
    ["AH estimate"] = {"AH-Schätzung", "Subasta: estimación", "Estimation à l’HV", "Wycena na AH", "Estimativa no leilão", "Оценка на аукционе"},
    ["Auto uses"] = {"Auto nutzt", "Auto usa", "Auto utilise", "Auto używa", "Auto usa", "Авто берёт"},
    ["Auto: use bank"] = {"Auto: Bank nutzen", "Auto: usar el banco", "Auto : utiliser la banque", "Auto: uwzględnij bank", "Auto: usar o banco", "Авто: учесть банк"},
    ["Auto: use alts"] = {"Auto: Twinks nutzen", "Auto: usar alts", "Auto : utiliser les rerolls", "Auto: uwzględnij alty", "Auto: usar alts", "Авто: учесть альтов"},
    ["Character bank only"] = {"Nur persönliche Bank", "Solo el banco del personaje", "Banque du personnage", "Tylko bank postaci", "Só o banco do personagem", "Только банк персонажа"},
    ["Same realm and faction"] = {"Gleicher Realm, gleiche Fraktion", "Mismo reino y facción", "Même royaume et même faction", "Ten sam serwer i frakcja", "Mesmo reino e facção", "Тот же мир и та же фракция"},
    ["Use your character bank before buying. Guild and account banks are excluded."] = {
        "Nutze vor dem Kauf deine persönliche Bank. Gilden- und Accountbank zählen nicht.",
        "Usa primero el banco de tu personaje. No cuentan los bancos de hermandad ni de cuenta.",
        "Utilisez la banque du personnage avant d’acheter. Les banques de guilde et de compte sont exclues.",
        "Przed zakupem sięgnij do banku postaci. Banki gildii i konta nie są uwzględniane.",
        "Use o banco do personagem antes de comprar. Os bancos da guilda e da conta não entram no cálculo.",
        "До покупки используйте запасы из банка персонажа. Банки гильдии и учётной записи не учитываются."
    },
    ["Use unbound items last seen in the bags and banks of same-realm, same-faction alts."] = {
        "Nutze ungebundene Gegenstände aus den zuletzt erfassten Taschen und Banken deiner Twinks auf demselben Realm und in derselben Fraktion.",
        "Usa los objetos sin vincular del último registro de bolsas y bancos de tus alts del mismo reino y facción.",
        "Utilisez les objets non liés du dernier relevé des sacs et banques de vos rerolls du même royaume et de la même faction.",
        "Uwzględnij niezwiązane przedmioty z ostatniego odczytu toreb i banków altów z tego samego serwera i tej samej frakcji.",
        "Use os itens não vinculados do último registro das bolsas e dos bancos dos seus alts do mesmo reino e da mesma facção.",
        "Учитывать непривязанные предметы по последним данным о сумках и банках альтов из того же игрового мира и той же фракции."
    },
    ["Source buttons override Auto for that crate."] = {
        "Die gewählte Quelle ersetzt Auto nur für diese Kiste.", "El origen elegido sustituye a Auto solo para esta caja.",
        "Le choix d’une source remplace le mode Auto pour cette caisse.", "Wybór źródła zastępuje tryb Auto dla tej skrzyni.",
        "A origem escolhida substitui o modo Auto só nesta caixa.", "Выбранный источник заменяет режим «Авто» только для этого ящика."
    },
    ["Only purchases are priced. Owned items cost nothing here."] = {
        "Nur Einkäufe zählen. Vorhandene Gegenstände kosten hier nichts.",
        "Solo se suman las compras. Lo que ya tienes no tiene coste.",
        "Seuls les achats comptent. Les objets déjà en votre possession ne coûtent rien ici.",
        "Koszt obejmuje tylko zakupy. Za posiadane przedmioty nic tu nie płacisz.",
        "Só as compras entram no custo. Os itens que você já tem não custam nada aqui.",
        "В сумму входят только покупки. Свои предметы считаются бесплатными."
    },
    ["Allocated items"] = {"Eingeplante Gegenstände", "Objetos asignados", "Objets affectés", "Przydzielone przedmioty", "Itens alocados", "Выделенные предметы"},
    ["Buy at AH"] = {"Im AH kaufen", "Comprar en subasta", "Acheter à l’HV", "Kup na AH", "Comprar no leilão", "Купить на аукционе"},
    ["Waiting for stock: %d"] = {"Warten auf Nachschub: %d", "En espera de material: %d", "En attente de stock : %d", "Czekają na materiały: %d", "Aguardando estoque: %d", "Ждут пополнения: %d"},
    ["Skipped: %d"] = {"Übersprungen: %d", "Omitidas: %d", "Ignorées : %d", "Pominięto: %d", "Ignoradas: %d", "Пропущено: %d"},
    ["No bundle selected: %d"] = {"Kein Paket gewählt: %d", "Sin lote elegido: %d", "Sans lot sélectionné : %d", "Bez wybranego zestawu: %d", "Sem lote escolhido: %d", "Набор не выбран: %d"},
    ["Manual sources: %d"] = {"Manuelle Quellen: %d", "Orígenes manuales: %d", "Sources manuelles : %d", "Źródła wybrane ręcznie: %d", "Origens manuais: %d", "Источник задан вручную: %d"},
    ["Some purchases have no price. The total is unknown."] = {
        "Für einige Einkäufe fehlen Preise. Die Gesamtkosten sind unbekannt.", "Faltan precios de algunas compras. Se desconoce el total.",
        "Il manque le prix de certains achats. Total inconnu.", "Brak cen części zakupów. Łączny koszt jest nieznany.",
        "Faltam preços de algumas compras. O total é desconhecido.", "Нет цен на часть покупок. Итоговая сумма неизвестна."
    },
    ["≈ Old or undated prices. Scan again before buying."] = {
        "≈ Alte Preise oder Preise ohne Datum. Vor dem Kauf erneut scannen.", "≈ Precios antiguos o sin fecha. Vuelve a escanear antes de comprar.",
        "≈ Prix anciens ou non datés. Relancez l’analyse avant d’acheter.", "≈ Ceny są nieaktualne lub bez daty. Ponów skan przed zakupem.",
        "≈ Preços antigos ou sem data. Faça outra varredura antes de comprar.", "≈ Цены устарели или не датированы. Обновите их перед покупкой."
    },
    ["Click to review pickups, purchases and Auto settings."] = {
        "Klicken, um Abholungen, Einkäufe und Auto-Einstellungen zu prüfen.",
        "Haz clic para revisar las recogidas, las compras y los ajustes de Auto.",
        "Cliquez pour vérifier les retraits, les achats et les réglages du mode Auto.",
        "Kliknij, aby sprawdzić odbiory, zakupy i ustawienia trybu Auto.",
        "Clique para conferir as retiradas, as compras e os ajustes do modo Auto.",
        "Нажмите, чтобы проверить, что забрать и купить, и настроить режим «Авто»."
    },
    ["Click to return to your crates."] = {
        "Klicken, um zu deinen Kisten zurückzukehren.", "Haz clic para volver a tus cajas.",
        "Cliquez pour revenir à vos caisses.", "Kliknij, aby wrócić do swoich skrzyń.",
        "Clique para voltar às suas caixas.", "Нажмите, чтобы вернуться к ящикам."
    },
    ["One bundle fills one crate. The price below is per item."] = {
        "Ein Paket füllt eine Kiste. Unten steht der Stückpreis.", "Un lote llena una caja. Debajo se muestra el precio por unidad.",
        "Un lot remplit une caisse. Le prix ci-dessous est unitaire.", "Jeden zestaw wypełnia jedną skrzynię. Poniżej widzisz cenę za sztukę.",
        "Um lote enche uma caixa. O preço abaixo é por unidade.", "Один набор заполняет один ящик. Ниже указана цена за штуку."
    },
    ["Combined quantities for the selected bundles."] = {
        "Gesamtmengen für die gewählten Pakete.", "Cantidades totales de los lotes elegidos.",
        "Quantités totales des lots sélectionnés.", "Łączne ilości dla wybranych zestawów.",
        "Quantidades totais dos lotes escolhidos.", "Общее количество для выбранных наборов."
    },
    ["Total items required, before using your stock."] = {
        "Gesamtbedarf vor Abzug deiner Vorräte.", "Cantidad necesaria antes de descontar tus existencias.",
        "Quantité nécessaire avant déduction de vos stocks.", "Łączna liczba potrzebnych sztuk przed odjęciem zapasów.",
        "Total necessário antes de descontar seu estoque.", "Сколько нужно до вычета ваших запасов."
    },
    ["In your bags, including the reagent bag."] = {
        "In deinen Taschen, einschließlich der Reagenzientasche.", "En tus bolsas, incluida la de componentes.",
        "Dans vos sacs, y compris celui des composants.", "W twoich torbach, w tym w torbie na materiały.",
        "Nas suas bolsas, incluindo a de reagentes.", "В ваших сумках, включая сумку для реагентов."
    },
    ["In your character bank, even if disabled for Auto."] = {
        "In deiner persönlichen Bank, auch wenn sie für Auto deaktiviert ist.", "En el banco de tu personaje, aunque esté desactivado en Auto.",
        "Dans la banque du personnage, même si elle est désactivée en mode Auto.", "W banku postaci, nawet jeśli tryb Auto go pomija.",
        "No banco do personagem, mesmo se estiver desativado no modo Auto.", "В банке персонажа, даже если он отключён в режиме «Авто»."
    },
    ["Last known transferable stock, even if disabled for Auto."] = {
        "Zuletzt erfasste übertragbare Vorräte, auch wenn Auto sie nicht nutzt.",
        "Últimas existencias transferibles registradas, aunque Auto las ignore.",
        "Dernier stock transférable connu, même si le mode Auto l’ignore.",
        "Ostatni znany stan zapasów do przekazania, nawet jeśli tryb Auto je pomija.",
        "Último estoque transferível registrado, mesmo se o modo Auto o ignorar.",
        "Доступные для передачи запасы по последним данным, даже если режим «Авто» их не учитывает."
    },
    ["These columns show items allocated to this plan, not everything you own."] = {
        "Diese Spalten zeigen nur die für diesen Plan reservierten Mengen, nicht deinen gesamten Vorrat.",
        "Estas columnas muestran lo asignado al plan, no todo lo que tienes.",
        "Ces colonnes indiquent les quantités affectées à ce plan, pas tout votre stock.",
        "Te kolumny pokazują tylko przedmioty przydzielone do tego planu, a nie całe zapasy.",
        "Estas colunas mostram os itens alocados para este plano, não tudo que você tem.",
        "В этих столбцах показаны предметы, выделенные для этого плана, а не все ваши запасы."
    },
    ["Quantity to buy after reservations. Waiting items are not ordered."] = {
        "Kaufmenge nach Berücksichtigung der Reservierungen. Ausstehende Gegenstände werden nicht bestellt.",
        "Cantidad que comprar tras las reservas. Lo que está en espera no se pide.",
        "Quantité à acheter après réservation. Les objets en attente ne sont pas commandés.",
        "Liczba sztuk do kupienia po uwzględnieniu rezerwacji. Oczekujące przedmioty nie trafiają na listę zakupów.",
        "Quantidade a comprar após as reservas. Itens em espera ficam fora da lista de compras.",
        "Сколько купить с учётом резерва. Предметы в ожидании не попадают в список покупок."
    },
    ["Estimated cost of the Buy column, not the whole bundle. Prices can vary by quantity."] = {
        "Geschätzte Kosten für die Spalte „Kauf“, nicht für das ganze Paket. Preise können je nach Menge variieren.",
        "Coste estimado de la columna «Falta», no del lote entero. Los precios pueden variar según la cantidad.",
        "Coût estimé de la colonne « Achat », pas du lot entier. Les prix peuvent varier selon la quantité.",
        "Szacowany koszt z kolumny „Kup”, nie całego zestawu. Ceny mogą zależeć od liczby sztuk.",
        "Custo estimado da coluna “Falta”, não do lote inteiro. Os preços podem variar conforme a quantidade.",
        "Оценка затрат по столбцу «Куп.», а не за весь набор. Цена может зависеть от количества."
    },
    ["Bags first, then enabled bank and alts, then AH."] = {
        "Zuerst Taschen, dann Bank und Twinks, falls aktiviert, zuletzt das AH.",
        "Primero bolsas, luego banco y alts si están activados y por último la subasta.",
        "D’abord les sacs, puis la banque et les rerolls si activés, enfin l’HV.",
        "Najpierw torby, potem włączone źródła (bank i alty), na końcu AH.",
        "Primeiro as bolsas, depois banco e alts se ativados e, por fim, o leilão.",
        "Сначала сумки, затем банк и альты, если включены, и в конце аукцион."
    },
    ["Wait for the full bundle in your bags. No purchases."] = {
        "Warte, bis das ganze Paket in deinen Taschen ist. Keine Einkäufe.", "Espera a tener el lote entero en tus bolsas. Sin compras.",
        "Attendez d’avoir le lot complet dans vos sacs. Aucun achat.", "Poczekaj na pełny zestaw w torbach. Bez zakupów.",
        "Espere ter o lote completo nas bolsas. Sem compras.", "Дождитесь полного набора в сумках. Без покупок."
    },
    ["Use bags and your bank only. Wait for any shortfall."] = {
        "Nutze nur Taschen und deine Bank. Warte auf fehlende Gegenstände.",
        "Usa solo tus bolsas y tu banco. Espera a tener lo que falte.",
        "Utilisez seulement vos sacs et votre banque. Attendez les objets manquants.",
        "Użyj tylko toreb i banku. Poczekaj na brakujące przedmioty.",
        "Use só as bolsas e o seu banco. Aguarde os itens que faltam.",
        "Используйте только сумки и свой банк. Дождитесь недостающих предметов."
    },
    ["Use bags and alts only. Choose a sender if several have stock."] = {
        "Nutze nur Taschen und Twinks. Bei mehreren Twinks mit Vorräten wähle den Absender.",
        "Usa solo bolsas y alts. Si varios tienen existencias, elige quién las envía.",
        "Utilisez seulement vos sacs et vos rerolls. Si plusieurs ont du stock, choisissez l’expéditeur.",
        "Użyj tylko toreb i altów. Jeśli kilka altów ma zapasy, wybierz nadawcę.",
        "Use só bolsas e alts. Se vários tiverem estoque, escolha quem envia.",
        "Используйте только сумки и альтов. Если запасы есть у нескольких альтов, выберите отправителя."
    },
    ["Use bags, then buy the rest. Ignore bank and alts."] = {
        "Nutze deine Taschen und kaufe den Rest. Bank und Twinks zählen nicht.",
        "Usa tus bolsas y compra el resto. Ignora el banco y los alts.",
        "Utilisez vos sacs et achetez le reste. Ignorez la banque et les rerolls.",
        "Użyj zapasów z toreb i dokup resztę. Pomiń bank i alty.",
        "Use as bolsas e compre o restante. Ignore o banco e os alts.",
        "Используйте запасы из сумок, остальное купите. Банк и альты не учитываются."
    },
    ["%s each"] = {"je %s", "%s c/u", "%s l’unité", "%s/szt.", "%s cada", "%s за шт."},
    ["Click to toggle. Saved for this character."] = {
        "Zum Umschalten klicken. Wird für diesen Charakter gespeichert.", "Haz clic para cambiar. Se guarda para este personaje.",
        "Cliquez pour activer ou désactiver. Réglage propre à ce personnage.", "Kliknij, aby przełączyć. Ustawienie zapisuje się dla tej postaci.",
        "Clique para alternar. A opção fica salva para este personagem.", "Нажмите для переключения. Настройка сохранится для этого персонажа."
    },
}

function A.L(key, ...)
    local row = column and A.phrases[key]
    local text = row and row[column] or key
    if select("#", ...) > 0 then return string.format(text, ...) end
    return text
end

function A.bindLanguage(db, onChange)
    local function apply(code, initial)
        db.language = code
        local locale = code or GetLocale()
        column = columns[aliases[locale] or locale]
        if not initial then onChange() end
    end
    if SwicUI.bindLanguage then return SwicUI.bindLanguage(addonName, db.language, apply) end
    apply(db.language, true)
    return apply
end
