"""What the page of tools/media_choice_page.py proposes (K3.15): the icons and the fonts the owner chooses from, and where their files are
pinned. Nothing here is in the kit. The words are for the owner, in Italian.

An icon is (name of the drawing, recommended, has a filled form, meaning). A meaning is one no other icon has: the 238 of docs/look.md
say the others. Material Symbols Rounded unless it is in BOOTSTRAP.
"""
import media_sources as sources

BOOTSTRAP_COMMIT = "afbfcbcb9bea79ea9923fa9ef82ea03d7ee6c01f"   # twbs/icons v1.13.2

# The atlas as the owner saw it when choosing (2026-12-28), and what each way of adding the icons weighed on it, measured by drawing
# the sheets. They are kept as numbers: the page is the record of that choice, and the icons that enter the kit later do not change it.
# {way: {"rec" or "all": (cells the sheets hold, [(width, height)], bytes on disk, bytes compressed)}}
USED = 364
WEIGHTS = {
    "today": {"": (400, ((512, 512), (1024, 1024)), 5242968, 356668)},
    "A": {"rec": (800, ((512, 1024), (1024, 2048)), 10485848, 425278),
          "all": (800, ((512, 1024), (1024, 2048)), 10485848, 505502)},
    "B": {"rec": (1600, ((1024, 1024), (2048, 2048)), 20971608, 430108),
          "all": (1600, ((1024, 1024), (2048, 2048)), 20971608, 511675)},
    "C": {"rec": (500, ((512, 512), (1024, 1024), (512, 128), (1024, 256)), 6553776, 422530),
          "all": (600, ((512, 512), (1024, 1024), (512, 256), (1024, 512)), 7864496, 502711)},
    "D": {"rec": (576, ((512, 512), (1024, 1024)), 5242968, 357652),
          "all": (576, ((512, 512), (1024, 1024)), 5242968, 423597)},
}

# (title, where the idea comes from, icons)
GROUPS = (
    ("Finestre, liste e controlli", "Componenti «più avanti» del catalogo: albero, etichette, pagine, voto, spostare da una lista all'altra.", (
        ("menu", True, False, "Aprire il menu di lato"),
        ("redo", True, False, "Rifare una modifica annullata"),
        ("content_paste", True, False, "Incollare"),
        ("sort", True, False, "Scegliere l'ordine"),
        ("unfold_more", True, False, "Aprire tutte le righe"),
        ("unfold_less", True, False, "Chiudere tutte le righe"),
        ("folder", True, True, "Un gruppo di cose messe insieme"),
        ("folder_open", False, True, "Un gruppo aperto"),
        ("label", False, True, "Un'etichetta data a una cosa"),
        ("first_page", False, False, "La prima pagina"),
        ("last_page", False, False, "L'ultima pagina"),
        ("keyboard_double_arrow_right", False, False, "Spostare tutto di là"),
        ("keyboard_double_arrow_left", False, False, "Riportare tutto di qua"),
        ("minimize", False, False, "Ridurre la finestra a una barra"),
        ("fullscreen", False, False, "A tutto schermo"),
        ("zoom_in", False, False, "Ingrandire un disegno o una mappa"),
        ("zoom_out", False, False, "Rimpicciolire un disegno o una mappa"),
        ("fit_screen", False, False, "Far stare tutto nel riquadro"),
        ("star_half", False, False, "Mezzo voto"),
    )),
    ("Messaggi e notizie", "Posta, novità, notizie, richieste e lodi: gli addon ne parlano già.", (
        ("mail", True, True, "La posta del gioco"),
        ("mark_chat_unread", True, True, "Messaggi non letti"),
        ("send", True, True, "Inviare un messaggio"),
        ("reply", True, False, "Rispondere"),
        ("new_releases", True, True, "Qualcosa di nuovo"),
        ("newspaper", True, False, "Le notizie: cosa è cambiato"),
        ("thumb_up", True, True, "Lodare, raccomandare qualcuno"),
        ("theater_comedy", True, True, "Gioco di ruolo"),
        ("thumb_down", False, True, "Voto contrario"),
        ("alternate_email", False, False, "Ti hanno nominato"),
        ("attach_file", False, False, "Un allegato"),
    )),
    ("Viaggi e mappa", "Voli e zone, il famiglio e la fuga dei consigli sulla minaccia, le città.", (
        ("map", True, True, "La mappa"),
        ("my_location", True, False, "Dove sei adesso"),
        ("flight", True, False, "Un volo tra due posti"),
        ("pets", True, False, "Un animale: famiglio o cavalcatura"),
        ("directions_run", True, False, "Scappare, allontanarsi"),
        ("castle", True, True, "Una città o una fortezza"),
        ("directions_boat", False, True, "Una nave"),
        ("route", False, False, "La strada fatta"),
        ("navigation", False, True, "La direzione in cui andare"),
        ("footprint", False, True, "Zone scoperte a piedi"),
    )),
    ("Stato di una persona e dei dati", "Stato nella gilda (assente, occupato), sincronizzazione e firme dei dati, la pagina «non collegato».", (
        ("bedtime", True, True, "Assente, via dalla tastiera"),
        ("do_not_disturb_on", True, True, "Occupato, non disturbare"),
        ("sync", True, False, "Due copie che si allineano"),
        ("verified", True, True, "Controllato, è autentico"),
        ("wifi_off", True, False, "Non collegato"),
        ("sync_problem", False, False, "L'allineamento non riesce"),
        ("signal_cellular_alt", False, False, "Quanto è buono il collegamento"),
        ("memory", False, False, "Quanta memoria usa"),
    )),
    ("Suono e riproduzione", "La voce e i canti del narratore, i suoni d'avviso, le registrazioni dei combattimenti.", (
        ("volume_up", True, True, "Suono acceso"),
        ("stop", True, True, "Fermare"),
        ("fast_forward", True, True, "Andare avanti veloce"),
        ("fast_rewind", True, True, "Tornare indietro veloce"),
        ("volume_down", False, True, "Volume più basso"),
        ("replay", False, False, "Risentire da capo"),
        ("mic", False, True, "Parlare al microfono"),
        ("mic_off", False, True, "Microfono spento"),
        ("music_off", False, False, "Musica spenta"),
    )),
    ("Raid, dungeon e bottino", "I tiri di dado per il bottino, il controllo di incantamenti e scorte, le barre di lancio sui nemici.", (
        ("target", True, False, "Il bersaglio"),
        ("supervisor_account", True, True, "Chi guida il gruppo o il raid"),
        ("casino", True, True, "Un tiro di dado"),
        ("front_hand", True, True, "Un lancio che si può interrompere"),
        ("auto_fix_high", True, False, "Un incantamento su un oggetto"),
        ("home_repair_service", True, True, "Riparare, durata dell'equipaggiamento"),
        ("person_raised_hand", False, False, "Alza la mano: chiede attenzione"),
        ("playing_cards", False, True, "Un gioco tra giocatori"),
    )),
    ("Banca e commercio", "La banca di gilda (depositi e prelievi) e il mercato.", (
        ("move_to_inbox", True, True, "Depositare"),
        ("outbox", True, True, "Prelevare"),
        ("sell", True, True, "Un prezzo, in vendita"),
        ("currency_exchange", False, False, "Uno scambio tra due giocatori"),
    )),
    ("Calendario e numeri", "Gli eventi della gilda e i componenti «più avanti»: scelta della data, grafici.", (
        ("alarm", True, True, "Un promemoria"),
        ("today", False, True, "Oggi"),
        ("date_range", False, True, "Un periodo, da un giorno a un altro"),
        ("bar_chart", False, False, "Quantità a confronto"),
        ("donut_large", False, False, "Le parti di un totale"),
    )),
    ("Professioni", "Le icone delle professioni restano quelle del gioco: queste servono per filtri e pagine. Per le miniere non c'è un buon disegno.", (
        ("skillet", False, True, "Cucina"),
        ("science", False, True, "Alchimia"),
        ("hardware", False, True, "Forgiatura"),
        ("precision_manufacturing", False, True, "Ingegneria"),
        ("phishing", False, False, "Pesca"),
        ("local_florist", False, True, "Erbalismo"),
        ("content_cut", False, False, "Sartoria e cuoio"),
    )),
    ("Accessibilità e strumenti", "La pagina delle impostazioni, le istantanee del diario, i comandi scritti in chat.", (
        ("accessibility_new", True, False, "Accessibilità"),
        ("contrast", True, False, "Alto contrasto"),
        ("terminal", False, False, "Un comando da scrivere in chat"),
        ("photo_camera", False, True, "Un'istantanea dello schermo"),
        ("closed_caption", False, True, "Il testo di ciò che si sente"),
        ("colorize", False, False, "Prendere un colore da ciò che si vede"),
    )),
    ("Tempo atmosferico e ora del giorno", "Il narratore e il diario seguono meteo, alba e tramonto.", (
        ("sunny", False, True, "Giorno sereno"),
        ("dark_mode", False, True, "Notte"),
        ("wb_twilight", False, True, "Alba o tramonto"),
        ("rainy", False, True, "Pioggia"),
        ("weather_snowy", False, True, "Neve"),
        ("thunderstorm", False, True, "Temporale"),
        ("foggy", False, True, "Nebbia"),
    )),
    ("Da Bootstrap Icons, per due idee che Material non ha", "Solo per vedere la differenza di stile: accanto c'è il disegno Material più vicino.", (
        ("feather", False, False, "Modalità leggera dell'addon"),
        ("incognito", False, False, "Senza nome, anonimo"),
    )),
)

# name of a Bootstrap drawing: the Material one nearest to it, shown beside
BOOTSTRAP = {"feather": "history_edu", "incognito": "domino_mask"}

# The same few icons in both styles, to show once why Rounded stays.
STYLES = ("home", "search", "settings", "person", "shield", "calendar_month", "mail", "castle")

# (code, name, folder of google/fonts, {style: (source key, weight)}, role, recommended, character, note)
# role: text (texts and labels), narrow (tables), title, number
_TEXT = {"Regular": 400, "Medium": 500, "SemiBold": 600}


def _variable(key, styles):
    return {style: (key, weight) for style, weight in styles.items()}


FONTS = (
    ("F1", "Atkinson Hyperlegible Next", "atkinsonhyperlegiblenext", _variable("Atkinson", _TEXT), "text", True,
     "Facile da leggere, per chi fa fatica: lettere che si somigliano sono disegnate diverse.",
     "Già pensata per un tema in più (K5)."),
    ("F2", "Lexend", "lexend", _variable("Lexend", _TEXT), "text", False,
     "Fatta per leggere più in fretta: lettere larghe e spaziate.",
     "Il nome riservato della licenza è «RevReading Lexend», non «Lexend»: si può tagliare."),
    ("F3", "Inter", "inter", _variable("Inter", _TEXT), "text", False,
     "Neutra, fatta per le interfacce, con russo e greco.", "La più larga del gruppo dopo Lexend."),
    ("F4", "Sora", "sora", _variable("Sora", _TEXT), "text", False,
     "Geometrica e moderna.", "Già pensata per un tema in più (K5)."),
    ("F5", "Nunito", "nunito", _variable("Nunito", _TEXT), "text", False,
     "Rotonda e morbida: va d'accordo con le icone Rounded.", "Le cifre sono già tutte larghe uguali."),
    ("F6", "Roboto Condensed", "robotocondensed", _variable("RobotoCondensed", {"Regular": 400, "Medium": 500}), "narrow", True,
     "Stretta, per le tabelle: nella stessa larghezza sta più testo.", "Cifre tutte larghe uguali, russo e greco. Non ha la ẞ maiuscola."),
    ("F7", "Cinzel", "cinzel", {"Bold": ("Cinzel", 700)}, "title", False,
     "Fantasy, da iscrizione antica, per i titoli.", "Solo maiuscole e solo alfabeto latino: per il russo si usa la font del testo."),
    ("F8", "Alegreya SC", "alegreyasc", {"Bold": ("AlegreyaSC-Bold", None)}, "title", False,
     "Fantasy da libro, per i titoli, con russo e greco.", "Maiuscoletto: le minuscole sono piccole maiuscole."),
    ("F9", "Oxanium", "oxanium", _variable("Oxanium", {"Regular": 400, "Medium": 500}), "number", False,
     "Da gioco, per i numeri grandi: cifre tutte larghe uguali.", "Pesa pochissimo; la O e lo zero si somigliano."),
)

# source key -> (folder, file, SHA-256) at the commit of google/fonts in media_sources
_FILES = {
    "Atkinson": ("atkinsonhyperlegiblenext", "AtkinsonHyperlegibleNext[wght].ttf", "5a455d1cfa099b601ab70751bb9673e8fe1854dc4500c80e1a220d0d75e31745"),
    "Lexend": ("lexend", "Lexend[wght].ttf", "3add53e641fbc81da64da4bb254285e2831b52b029527bc0714e2b9610832ee6"),
    "Inter": ("inter", "Inter[opsz,wght].ttf", "29160a80ff49ddcab2c97711247e08b1fab27a484a329ce8b813d820dc559031"),
    "Sora": ("sora", "Sora[wght].ttf", "84ff7096ae3ec6c8be47d906d1a0ba4de7f2ce78c615275c77301964a316e16c"),
    "Nunito": ("nunito", "Nunito[wght].ttf", "bb55a5ca5c2042335b3991af27c4d0705d0ef41cac6164ac737fd8f2a1e85207"),
    "RobotoCondensed": ("robotocondensed", "RobotoCondensed[wght].ttf", "dace262afcee68a5276f200d8026c57221735c0118ab5fda8c2c0d3dc409a8d0"),
    "Cinzel": ("cinzel", "Cinzel[wght].ttf", "f4d83d34d1f6c741193e4acf4b3dff9531e5a67b6aa65228d00a7db72a4e0f34"),
    "AlegreyaSC-Bold": ("alegreyasc", "AlegreyaSC-Bold.ttf", "3ef96cbf3be7b84d9dff9b1aa1e2ac40eec0cf323ccd0638395cdef9c5a91528"),
    "Oxanium": ("oxanium", "Oxanium[wght].ttf", "2ce01d946e1e1ffc8d7eecfffbda8623bedd63eaf811a20488c4b69af45babb0"),
}
_OFL = {
    "atkinsonhyperlegiblenext": "aca6a428580965d2297d1b718042dd427c2a9443ece3b0d02d758e161e0c4030",
    "lexend": "5da8505887d0fa7fe963445fd58852707fda34adfeb65af25c99d152bab285bd",
    "inter": "5b9321a4298cfeb6b34354164a1c3afc3db114569984c502b9b35d988fd58c57",
    "sora": "ba0b9729c9428ba79a0459ab8ec575791b51509dbec213e383d0316d37fec299",
    "nunito": "580df76c95a1ec5ab878ceb25bb3d85c6a076804e9c970c8c6972aea775fdf65",
    "robotocondensed": "0e4cc6ece88573545be2ed25835363662a6182ba4a4c1b5c8feda52add30e8a6",
    "cinzel": "f2b3029aba64c378bf0963b62945eee15e564fe4330b934c8f2eb058282b5e83",
    "alegreyasc": "f6f60d5d4cf4f4b1fc4e41353c897a2f5a16e6396c0cd8fa8bdfd2f4586a9a68",
    "oxanium": "fe17c0f2581d71b4e1ea7e636e7f4877c29223e11bb1dd1a871e8c3f2a86336b",
}
OUTLINED = "MaterialSymbolsOutlined[FILL,GRAD,opsz,wght]"


def pin():
    """Adds the sources of this page to those of the makers, so that one `fetch` reads them all and checks their SHA-256."""
    sources.ORIGINS["bootstrap-icons"] = ("twbs/icons", BOOTSTRAP_COMMIT)
    for key, (folder, name, sha) in _FILES.items():
        sources.SOURCES.setdefault(key, sources._google(folder, name, sha))
    for folder, sha in _OFL.items():
        sources.SOURCES.setdefault(folder + "-OFL", sources._google(folder, "OFL.txt", sha, folder + "-OFL.txt"))
    for key, name, sha in (("outlined-font", OUTLINED + ".ttf", "f7837ba8573d9a7a74931618ced8307bc81f96d49af296bf6c8052c772ed5282"),
                           ("outlined-codepoints", OUTLINED + ".codepoints", "a7404d9e5a1b63f496cf05ace45d386075886b5a7f123fba9f29527cb6006fde")):
        sources.SOURCES[key] = ("material-symbols", "variablefont/" + name, name, sha)
    for name, sha in (("feather", "df903b75a9ca02f787f5319942099bc8a7d5e401f0ffdfdb0d19f284ebee77d7"),
                      ("incognito", "c9db0759fce24a6b7209c123b1520572ebccc3300544748902f6b963c30abb25")):
        sources.SOURCES["bootstrap-" + name] = ("bootstrap-icons", f"icons/{name}.svg", name + ".svg", sha)
    sources.SOURCES["bootstrap-LICENSE"] = ("bootstrap-icons", "LICENSE", "LICENSE",
                                            "0fb3e11bd57e896c5a512afd64864d28a37de45d19835016c87ca1ad19ead969")


def icons():
    """[(number, group index, name, recommended, filled, meaning)], numbered from 1 in the order of the page."""
    out = []
    for group, (_, _, listed) in enumerate(GROUPS):
        for name, recommended, filled, meaning in listed:
            out.append((len(out) + 1, group, name, recommended, filled, meaning))
    return out
