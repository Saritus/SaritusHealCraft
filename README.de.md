# SaritusHealCraft (SHC)

[English – User guide](README.md)

**World of Warcraft: Forever · Heilungs- und Effizienzrechner**

SaritusHealCraft hilft dir, vor einem Schlachtzug die passenden Heilzauber und Zauberränge auszuwählen. Der Rechner vergleicht erwartete Heilung, Manakosten, Wirkzeit, Heilung pro Sekunde (HPS) und Heilung pro Mana (HPM) anhand der tatsächlichen Werte deines Charakters, seiner Talente, Ausrüstung und unterstützten Setboni.

SHC unterstützt Priester, Schamanen und Druiden von Stufe 1 bis 60 und erkennt die Klasse automatisch. Der Schwerpunkt liegt auf Stufe 60. Das Addon dient der Vorbereitung außerhalb des Kampfes, nicht der Unterstützung während des Kampfes. Es wirkt keine Zauber, verändert keine Aktionsleisten und benötigt weder ElvUI noch andere Addons.

[CurseForge](https://www.curseforge.com/wow/addons/saritushealcraft) · [GitHub](https://github.com/Saritus/SaritusHealCraft) · [Problem melden](https://github.com/Saritus/SaritusHealCraft/issues)

## Installation und Aktualisierung

Installiere SaritusHealCraft über CurseForge oder lade die Installations-ZIP von [GitHub Releases](https://github.com/Saritus/SaritusHealCraft/releases) herunter.

Manuelle Installation:

1. Beende das Spiel oder kehre zur Charakterauswahl zurück.
2. Entpacke die ZIP-Datei in den Ordner `Interface/AddOns` deiner Forever-Installation. Der resultierende Pfad muss `Interface/AddOns/SaritusHealCraft/SaritusHealCraft.toc` lauten. Vermeide einen zusätzlich verschachtelten Addon-Ordner.
3. Aktiviere **SaritusHealCraft** in der Addon-Liste der Charakterauswahl und melde dich mit deinem Charakter an.
4. Gib `/shc` im Chat ein oder klicke mit der linken Maustaste auf das Minikarten-Symbol, um das Fenster zu öffnen.

Ersetze bei einer manuellen Aktualisierung den alten Addon-Ordner durch den neuen. WoW speichert deine Einstellungen separat, sodass sie erhalten bleiben.

## Schnellstart

1. Lege die für den Schlachtzug vorgesehene Ausrüstung an und wähle deine Talente.
2. Öffne `/shc` außerhalb des Kampfes. Nutze **Aktualisieren**, wenn du gerade Ausrüstung gewechselt hast.
3. Prüfe unter **Charakter** die erfassten Werte, Talente und Setboni. Wähle, ob Buffs einbezogen werden sollen.
4. Öffne **Zauber** und wähle **Einzelziel** oder **Mehrere Ziele**. Klicke auf **HPS** oder **HPM**, um nach Durchsatz oder Effizienz zu sortieren. Klicke auf eine Zauberzeile für Details.
5. Öffne **Analyse**, um leistungsstarke Zauberränge und Effizienzgrenzen zu ermitteln.
6. Wähle deine Zauber und Ränge manuell und schließe SHC vor dem Schlachtzug.

Das Fenster schließt sich automatisch zu Kampfbeginn und kann erst nach Kampfende wieder geöffnet werden. Ziehe die Titelleiste, um das Fenster zu verschieben, oder die untere rechte Ecke, um seine Größe zu ändern. Skalierung und Minikarten-Symbol kannst du unter Einstellungen anpassen.

## Zauber

Die Haupttabelle enthält eine Zeile pro Zauberrang und zeigt folgende Kennzahlen:

| Spalte | Bedeutung |
| --- | --- |
| Zauber / Rang | Heilzauber und Rang. Der Name folgt der gewählten SHC-Sprache; verfügbare offizielle Zaubernamen und Symbole werden vom Spiel bezogen. |
| Ø Heilung | Erwartete potenzielle Gesamtwirkung einschließlich zutreffender kritischer Treffer und Absorption. |
| Manakosten | Erwartete Netto-Manakosten unter Berücksichtigung modellierter Erstattungen und Manarückfluss-Effekte. |
| Wirkzeit | Modifizierte Wirk- oder Kanalisierungszeit; Sofortzauber werden als „Sofort“ angezeigt. |
| HPS | Erwartetes Heilungspotenzial pro belegter Wirksekunde einschließlich der zutreffenden globalen Abklingzeit. |
| HPM | Erwartetes Heilungspotenzial pro ausgegebenem Netto-Mana. Kostenlose Zauber haben keinen endlichen HPM-Wert. |

Klicke auf eine Spaltenüberschrift, um danach zu sortieren. Klicke erneut, um die Reihenfolge umzukehren. Die höchsten verfügbaren normalen HPS- und HPM-Werte der sichtbaren Tabelle sind hervorgehoben.

### Ansichten und Filter

- **Einzelziel:** Geringe Heilung, Heilung, Große Heilung, Blitzheilung, Erneuerung, Sühne, Machtwort: Schild und zutreffende Volksfähigkeiten. Bei entsprechendem Talent ist die Selbstheilung durch Heilige Bindung in der potenziellen Blitzheilung enthalten. Schamanen sehen Welle der Heilung, Geringe Welle der Heilung, Springflut und manabezogene Fähigkeiten. Druiden sehen Heilende Berührung, Verjüngung, Nachwachsen, Rasche Heilung und Anregen.
- **Mehrere Ziele:** Gebet der Heilung und Heilige Nova haben separate Zeilen für ein bis fünf Ziele. Gebet der Besserung setzt voraus, dass alle modellierten Aufladungen auslösen. Kettenheilung hat eigene Zeilen für ein, zwei oder drei Ziele; jeder Sprung heilt halb so viel wie der vorherige. Das Totem des heilenden Flusses hat Zeilen für ein bis fünf Gruppenmitglieder. Wildwuchs und Gelassenheit haben Zeilen für ein bis fünf betroffene Gruppenmitglieder.
- **Höchste Ränge:** Zeigt nur den höchsten Rang jeder Zauberfamilie unter Berücksichtigung von **Nur erlernte**. Ist dieser Filter aktiv, wird der höchste erlernte/verfügbare Rang angezeigt. Andernfalls wird der höchste modellierte Rang auch dann angezeigt, wenn er noch nicht verfügbar ist. Bei Rasche Heilung gilt dies separat für den Quellrang jedes HoT.
- **Nur erlernte:** Blendet nicht verfügbare Ränge aus. Deaktiviere den Filter, um hypothetische Zauber zu betrachten; sie erscheinen grau und zählen nicht zu den normalen Spitzenwerten.
- **Unterlegene ausbl.:** Blendet normale verfügbare Ränge aus, wenn ein anderer Rang sowohl bei HPS als auch HPM mindestens gleich gut und bei mindestens einer Kennzahl besser ist.
- **Suche:** Gib einen Zaubernamen oder Rang ein und bestätige mit der Eingabetaste. Leere das Feld und bestätige erneut, um die Suche zurückzusetzen. Englische Zaubernamen werden ebenfalls gefunden.
- **Buffs einbeziehen:** Nutzt aktuelle Effektivwerte oder zuvor erfasste Basiswerte ohne Buffs (siehe Charakter).
- **Aktive Bedingungen:** Zeigt separate hypothetische Ergebnisse für aktivierte Bedingungen. Lege die Bedingungen unter Einstellungen fest.

### Zeilenkennzeichnung

| Kennzeichnung | Bedeutung |
| --- | --- |
| `[A]` | Absorption statt direkter Heilung. |
| `[+A]` | Erwartete Absorption zusätzlich zur Heilung, etwa durch Göttliche Aegis. |
| `[+selbst]` | Potenzielle Selbstheilung durch Heilige Bindung ist enthalten. |
| `[Mana]` | Manaeffekt statt Heilung. |
| `*` | Aktivierte Bedingung oder durch Rückerstattung/Proc angepasste Kosten. |
| Graue Zeile | Nicht erlernter oder nicht verfügbarer Zauber. |

### Zauberdetails

Klicke auf eine Zeile oder einen Diagrammpunkt, um die Berechnung näher zu untersuchen. Die Details zeigen Heilung und Absorption getrennt, den nichtkritischen Heilungsbereich, Skalierungskoeffizienten, Rangabzug, kritische Trefferchance, Manaermäßigungen und Erstattungen, globale Abklingzeit, Wirkzeit, Abklingzeit und Effizienz bezogen auf den Manavorrat.

Erneuerung wird mit voller Dauer, Heilung pro Tick und Wirkungs-HPS angezeigt. Sühne umfasst einzelne Salven und die vollständige Kanalisierung. Gebet der Besserung verwendet die maximale modellierte Anzahl von Auslösungen. Absorption bleibt in der Berechnung aufgeschlüsselt, auch wenn sie in der Gesamtsumme enthalten ist. Kettenheilung zeigt die einzelnen Sprünge. Springflut zeigt periodische Heilung und Abklingzeit. Beim Totem des heilenden Flusses wird das Potenzial über die volle Dauer sowie die Wirkungs-HPS angegeben. Die Totems der Manaquelle und Manaflut zeigen den Bruttomanarückfluss pro Empfänger und das Gruppenmaximum. Wasserschild zeigt den potenziellen Rückfluss der Aufladungen einschließlich unterstützter Reliquieneffekte. Manaeffekte werden nicht als Heilzauber gewertet.

Druidische Zauberdetails trennen direkte Heilung, periodische Heilung und Blüte bei natürlichem Ablauf. Verjüngung und Nachwachsen berücksichtigen zusätzliche Ticks durch Pracht der Natur und zutreffende Ausrüstung; Wildwuchs zeigt sowohl den ersten und letzten als auch den durchschnittlichen Tick. Rasche Heilung besitzt für jeden Quellrang von Verjüngung oder Nachwachsen eine eigene Zeile. Der Zauber benötigt einen bestehenden eigenen HoT, verbraucht diesen nicht und rechnet dessen vorherige Kosten und Heilung nicht erneut an. Sind beide HoTs aktiv, wird die größere volle periodische Heilung verwendet. Mit ausgerüstetem Götzen der Synthese setzt die angezeigte Abklingzeit den benötigten Quell-HoT voraus; die Details zeigen die kürzeren Abklingzeiten bei weiteren eigenen HoTs auf dem Ziel. Anregen zeigt einen geschätzten willenskraftbasierten Bruttomanarückfluss; der tatsächliche Nutzen hängt von der Regeneration und dem fehlenden Mana des Ziels ab.

## Analyse

Die Diagramme HPS vs. HPM und Effizienzgrenzen lassen sich von 1x bis 16x vergrößern. Halte **Strg** gedrückt und scrolle mit dem Mausrad über das Diagramm, um den Bereich unter dem Mauszeiger zu vergrößern oder zu verkleinern. Halte zum Verschieben des vergrößerten Ausschnitts die **mittlere Maustaste** oder **Alt + linke Maustaste** gedrückt und ziehe das Diagramm. Verkleinere das Diagramm mit Strg + Mausrad, bis wieder die gesamte Grafik zu sehen ist. Jedes Diagramm und jede Kategorie bzw. Zauberfamilie behält ihren eigenen Zoom während der aktuellen Sitzung. Ohne Strg scrollt das Mausrad weiterhin das Fenster. Zoom und Verschieben verändern nur den sichtbaren Ausschnitt, nicht die Berechnung, Rangfolge oder Effizienzgrenzen.

### HPS vs. HPM

Das Punktdiagramm vergleicht verfügbare normale Zauberränge mit Manakosten. Die waagerechte Achse zeigt HPM, die senkrechte HPS. Türkise Punkte markieren effiziente Ränge ohne bessere Alternative: Kein anderer verglichener Rang ist in beiden Kennzahlen mindestens genauso gut und in einer besser. Graue Punkte sind unterlegen. Aktiviere **Zauber in HPS vs. HPM farblich unterscheiden** in den Einstellungen, um jeder Zauberfamilie für alle Ränge und Zielzahlen eine feste Farbe zuzuordnen. Die Legende erklärt die Farben; größere Punkte und die türkise Verbindungslinie kennzeichnen weiterhin die effizienten Ränge, kleinere Punkte die unterlegenen Ränge. Fahre mit der Maus über einen Punkt, um Zaubernamen, Rang und gegebenenfalls Zielzahl zu sehen. Klicke darauf, um die Zauberdetails zu öffnen.

Nutze die Kategorien, um ähnliche Wirkungen zu vergleichen. Eine kurze Wirkzeit, kleinere Heilung oder ein Schild kann auch dann nützlich sein, wenn sie mathematisch einem anderen Heilzauber unterlegen sind. Kostenlose, nicht erlernte und bedingte Zauber sowie Notfallfähigkeiten mit langer Abklingzeit zählen nicht zu den normalen Spitzenwerten. Das Totem des heilenden Flusses wird separat in der Kategorie Totem verglichen, da sein Fünf-Minuten-Potenzial nicht mit einer Sofortheilung gleichzusetzen ist. Gelassenheit wird in der Kategorie Kanalisiert verglichen; Rasche Heilung zählt wegen des benötigten bestehenden HoT nicht zu den bedingungslosen Spitzenwerten. Bei anderen Druiden-HoTs zeigen die Wirkungs-HPS, wie viel Heilung über die tatsächliche Dauer abgegeben wird, im Gegensatz zum Potenzial pro Zauber.

Die Zusammenfassung zeigt die höchsten HPS, höchsten HPM und eine ausgewogene Option. Diese gewichtet die relativen HPS und HPM gleich mithilfe ihres geometrischen Mittels.

### Effizienzgrenzen

Wähle einen Zauber, um die HPM-Kurven seiner Ränge bei steigender Heilkraft anzuzeigen. Die aktuelle Heilkraft ist markiert. Unterhalb des Diagramms stehen die geschätzten Punkte, an denen ein anderer Rang am effizientesten wird. Andere Charakterwerte bleiben unverändert. Mehrzielzauber werden hier für ein Ziel verglichen.

### Attributsgewichtung

Die **Attributsgewichtung** vergleicht den Einfluss zusätzlicher Ausrüstungsattribute auf deinen aktuellen Charakter, getrennt nach Zauberrang und Zielzahl. Die Spalten zeigen Heilkraft, Intelligenz, Willenskraft, Kritwertung, Tempowertung und MP5. Klicke auf eine Spaltenüberschrift, um danach zu sortieren. Die Berechnung nutzt die ausgewählten Charakterwerte, unterstützte Talent- und Ausrüstungseffekte sowie temporäre Anpassungen. Jeder Wert wird für genau einen zusätzlichen Ausrüstungsattributspunkt berechnet. Die Filter für Einzel-/Mehrzielzauber, erlernte Ränge und Suchtext entsprechen der Zaubertabelle. Mehrzielzauber lassen sich zusätzlich nach Zielzahl filtern.

Die einheitliche Anzeige ist der **Einflusswert (bp)**: absoluter Gewinn der gewählten Kennzahl / gemeinsame Referenz x 10.000. Ausgangspunkt der Referenz ist der beste Ausgangswert erlernter Zauber aus beiden Zielansichten; falls kein positiver erlernter Referenzwert vorhanden ist, werden modellierte Ränge herangezogen. Liegt der Median der von null verschiedenen absoluten Einflusswerte unter 1 bp, teilt SHC die gemeinsame Referenz so oft durch 10, bis dieser typische Wert mindestens 1 bp erreicht (auf Basis modellierter Zugewinne, wenn kein erlernter Zauber einen von null verschiedenen Gewinn hat). Das verbessert die Lesbarkeit, ohne die Verhältnisse zu verändern. Die über der Tabelle angezeigte Referenz gilt für beide Zielansichten und bleibt bei Sortierung, Suche und Filtern unverändert. Ein Basispunkt entspricht 0,01 % dieser gemeinsamen Referenz, **nicht** des einzelnen Zaubers. Der doppelte Einflusswert bedeutet bei gleichem Attributszuwachs und gleicher Kennzahl einen doppelt so hohen absoluten Gewinn. Heilkraft erhält keinen fest vorgegebenen Wert. Grün bedeutet Gewinn, Rot Verlust, Grau null; ein Strich bedeutet nicht anwendbar. Ein Klick auf eine beliebige Zelle, einschließlich des Zaubernamens, öffnet die Zauberdetails.

- **Gesamtheilung (Standard):** erwartete Heilung und unterstützte Absorption innerhalb der gewählten Kampfdauer bei vollem anfänglichem Manavorrat. Voreinstellungen sind 1, 3, 5, 8 und 10 Minuten; eine eigene Dauer zwischen 0,5 und 20 Minuten kann im danebenliegenden Feld eingegeben und mit der Eingabetaste bestätigt werden. Standard sind 5 Minuten.
- **HPS:** Heilung pro belegter Wirksekunde wie in der Zaubertabelle.
- **HPM:** Heilung pro erwartetem Nettomanaverbrauch.
- **Ø Heilung:** erwartete Gesamtwirkung pro Zauber.
- **Zauberausdauer:** geschätzte Sekunden wiederholten Wirkens, bis der Nettoverbrauch den anfänglichen Manavorrat erschöpft. Dauerhaft finanzierbare Zauber oder nicht endliche Vergleiche zeigen einen Strich.

Das Zeitmodell setzt die wiederholte Verwendung eines einzelnen Zaubers, volle Nutzung, keine externen Mana-Abklingzeiten oder Verbrauchsgegenstände und erwartete unterstützte Rückerstattungen voraus. Es berücksichtigt die Regenerationsunterschiede der Fünf-Sekunden-Regel einschließlich Talent- und Ausrüstungsbeiträgen, anteilige Erwartungswerte für häufige Zauber sowie tatsächliche Abklingzeit-Gelegenheiten für seltene Zauber. Es zählt nur Wirkungen innerhalb der Kampfdauer und nimmt an, dass HoTs ohne Überschreiben verteilt werden können. Schilde gelten als vollständig aufgebraucht. Zauber, die einen anderen Zauber oder unvorhersehbare Auslöser benötigen, bedingte Zeilen und kurzzeitige Wirkungsbuffs werden nicht über einen ganzen Kampf hochgerechnet. Reine Ressourcenfähigkeiten werden nicht gewertet. Das ist eine Planungsschätzung, keine Simulation gemischter Rotationen oder tatsächlicher Kämpfe. Attributsgewichte gelten für den aktuellen Charakter und die gewählte Kennzahl; neue Setboni oder besondere Gegenstandseffekte lassen sich daraus nicht ableiten.

## Charakter

SHC erfasst Charakterstufe, Volk, Heilkraft, klassenspezifische kritische Trefferchance (Heilig oder Natur), Tempo, Intelligenz, Willenskraft, Mana, Regeneration, Zauberverfügbarkeit, Ausrüstung, heilungsrelevante Talente und erkannte Setboni. Statische Ausrüstungs- und Verzauberungsboni, die bereits in den Client-Werten enthalten sind, werden nicht doppelt hinzugefügt. Bei simulierten Setbonus-Änderungen werden separat aufgeführte feste Boni als stapelbar angenommen; für den aktuellen Charakter gelten die tatsächlichen Client-Werte. Unterstützte Druiden-Ausrüstungseffekte umfassen die Gewandung des Hainhüters, Gabe der Natur aus den Sets „Herz der Wildnis“ und „Ungezähmtes Herz“, Stoff-Setboni der Gewänder des Gläubigen sowie mehrere Götzenbilder. Willenskraft-, Intelligenz- und Krit-Änderungen durch unterstützte Talente und Ausrüstung werden automatisch berücksichtigt.

### Mit und ohne Buffs

Mit aktivierter Option **Buffs einbeziehen** nutzt SHC die aktuellen effektiven Charakterwerte. Entferne für einen Vergleich ohne Buffs unerwünschte vorübergehende Attributsbuffs und nutze **Basis ohne Buffs erfassen** im Charakterfenster (oder `/shc baseline`). Anschließend kannst du die Buffs erneut erhalten und zwischen beiden Einstellungen wechseln.

Die Basiswerte gelten nur für dieselbe Ausrüstung, Talente und Stufe innerhalb der aktuellen Spielsitzung. Sind keine passenden Basiswerte verfügbar, zeigt SHC aktuelle Werte und eine Warnung an, anstatt zu raten, welche Buffs abzuziehen sind. Erfasse nach relevanten Charakteränderungen neue Basiswerte. Für den Einsatz des Rechners mit aktuellen Werten musst du keine Schlachtzugsbuffs entfernen.

### Temporäre manuelle Werte

Trage im Feld **Manueller Wert** einen absoluten Charakterwert ein und bestätige mit der Eingabetaste. Leere das Feld und bestätige, um die automatische Erfassung wieder zu aktivieren. Mit `+` und `-` kannst du einzelne Talentränge verändern; die Schalter bei Setboni simulieren deren Aktivierung oder Deaktivierung. Die Talentliste ist kein vollständiger Talentplaner und prüft keine Voraussetzungen.

Nutze **Werte zurücksetzen**, um den tatsächlich erfassten Charakter wiederherzustellen. Manuelle Werte verändern nicht deine echte Ausrüstung, Talente oder Zauber und werden beim Neuladen oder Ausloggen zurückgesetzt. Die Spalten **Erfasst** und **Effektiv** unterscheiden tatsächliche von simulierten Werten. Absolute manuelle Heilkraft-, Krit- oder Manawerte haben Vorrang vor abgeleiteten Änderungen.

## Einstellungen

- **Sprache:** Automatisch folgt dem Spielclient (Deutsch bei deDE, ansonsten Englisch). Wähle **English** oder **Deutsch**, um die Sprache fest einzustellen. Die Auswahl wird gespeichert und sofort übernommen, ohne die Benutzeroberfläche neu zu laden. Zaubernamen, Oberfläche, Talent- und Setbeschreibungen, Tooltips und Exporte folgen der ausgewählten Sprache. In deutschen Zahlenfeldern kannst du sowohl Komma als auch Punkt als Dezimaltrennzeichen verwenden. Diagnosen behalten technische Bezeichner bei; TSV-Zahlen verwenden für konsistente Exportformate einen Dezimalpunkt. Direkt vom Spiel gelieferte Gegenstands- und Aurennamen können weiterhin der Clientsprache entsprechen.
- **Anzeigeeinstellungen:** Fensterskalierung und Sichtbarkeit des Minikarten-Symbols. Zauberfilter befinden sich direkt im Zauber-Tab; Buffs und aktive Bedingungen können in Zauber und Analyse umgeschaltet werden. Mit **Fenster zurücksetzen** findest du ein schwer erreichbares oder ungünstig skaliertes Fenster wieder.
- Unterstützte Set-Manaeffekte werden automatisch in Nettokosten und HPM berücksichtigt. Zufällige Rückgewinnung wird gemittelt, sie ist keine garantierte Erstattung. Die Zauberdetails weisen ursprüngliche Kosten und erwarteten Rückfluss separat aus.
- **Aktive Bedingungen:** Vergleiche normale Ergebnisse mit zusätzlichen darunter gewählten Bedingungen, etwa Erneuerte Hoffnung auf einem Ziel mit Geschwächter Seele, Seele der Macht, Litanei des Lichts, Kettenheilung auf einem Ziel mit Springflut oder Schnelligkeit der Natur. Druiden können Schnelligkeit der Natur, Freizaubern, Anmut der Natur, eigene Verjüngung auf dem Ziel für das einschlägige Götzenbild, niedrigerrangiges Nachwachsen mit nur direkter Heilung und Traumzustand simulieren. Es werden nur die Bedingungen deiner Klasse gezeigt. Aktivierte Bedingungen werden gemeinsam ausgewertet; wähle nur die relevanten.
- **Diagnose und Export:** Kopiere die Charakterdiagnose oder alle Zauberdaten (Einzelziel und Mehrziel, unabhängig von Filtern). Die Tabelle verwendet Tabulatoren als Trennzeichen und eignet sich zum Einfügen in eine Tabellenkalkulation. Auch die Berechnung eines einzelnen Rangs lässt sich aus seinem Detailfenster kopieren. Nutze Strg+A und Strg+C (Cmd+A und Cmd+C auf dem Mac) im Kopierfenster.

Fenstereinstellungen und Filter werden lokal von WoW gespeichert. Zaubermechanik und Koeffizienten werden von SHC gepflegt und sind in der Oberfläche nicht manuell veränderbar.

## Ergebnisse richtig einordnen

SHC schätzt das **rohe Heilungspotenzial**, nicht die garantierte effektive Heilung im Schlachtzug. Die ausgewählten Ziele profitieren annahmegemäß von der vollen Heilung; alle modellierten Ticks und Sprünge erfolgen und Absorption wird vollständig verbraucht. Kritische Heilung wird nach ihrer Wahrscheinlichkeit gewichtet. Der angezeigte Durchschnitt muss daher nicht dem Wert eines einzelnen Zaubers entsprechen.

Die Wirkzeit-HPS messen das pro belegter Wirksekunde erzeugte Potenzial, das erheblich von der tatsächlich über Zeit abgegebenen Heilung abweichen kann. Nutze bei Erneuerung die separaten Wirkungs-HPS. Sühne, Gebet der Besserung und Springflut unterliegen Abklingzeiten. Das Totem des heilenden Flusses setzt voraus, dass alle Empfänger während der gesamten Dauer in Reichweite bleiben. Wasserschild-Erstattungen hängen von Auslösungen und einer internen Abklingzeit ab; sie werden daher nicht von den Manakosten jedes Heilzaubers abgezogen. Ein HPM-starker Rang kann für eine dringende Heilung zu klein sein; ein HPS-starker Rang kann unnötige Überheilung verursachen. Die Berechnungen des Manavorrats berücksichtigen weder Regeneration beim Zaubern noch Tränke oder externe Manaquellen.

Einige Koeffizienten, Rangabzugsregeln, Krit-Wechselwirkungen und Spezialeffekte sind geschätzte Modelle. Insbesondere verwendet das Totem des heilenden Flusses einen geschätzten Koeffizienten und ein konservatives Modell ohne kritische Wächterheilung. Sind Balanceänderungen einer Wartung nicht durch beobachtbare Client-Kosten oder Zeiten bestätigt, nutzt SHC das frühere Modell. Die Zauberdetails zeigen die zugrunde liegenden Annahmen; gewöhnliche Ausrüstungswerte werden über den Client einbezogen. Besondere Gegenstandseffekte sind nicht vollständig modelliert. Beim Druiden sind insbesondere der Stufenanstieg niedriger Ränge, die gemeinsame Rangabzugsregel, Tempo-Wechselwirkungen von Gelassenheit und die Regenerationsschätzung für Anregen näherungsweise. Gabe der Natur verwendet ihre gemessene durchschnittliche Proc-Rate; Freizaubern wird als eigenes aktiviertes Szenario berechnet, nicht als garantierte Erstattung für jeden Zauber. Blüte über volle HoT-Dauer setzt natürlichen Ablauf voraus; Erneuern löst sie nicht aus, und Bannung ergibt nur die halbe normale Blütenheilung. Hilfszauber ohne manabasierte Heilungsmenge (Wiederbelebung, Bannzauber und wutbasierte Tank-Selbstheilung) werden nicht gewertet. Betrachte sehr kleine Unterschiede in HPM oder HPS als Näherungswerte, nicht als eindeutiges Ergebnis.

## Befehle

| Befehl | Funktion |
| --- | --- |
| `/shc` oder `/saritushealcraft` | Rechner außerhalb des Kampfes öffnen oder schließen. |
| `/shc refresh` | Charakterdaten erneut erfassen. |
| `/shc baseline` | Aktuelle Werte als Basis ohne Buffs erfassen. |
| `/shc minimap` | Minikarten-Symbol ein- oder ausblenden. |
| `/shc help` | Verfügbare Befehle anzeigen. |

Linksklick auf das Minikarten-Symbol öffnet SHC, Ziehen verschiebt es, Rechtsklick blendet es aus. Mit `/shc minimap` kannst du es wieder anzeigen.

## Fehlerbehebung und Support

Fehlt SHC in der Addon-Liste, überprüfe den Forever-Installationsordner, die Ordnerverschachtelung und ob das Addon aktiviert ist. Wenn das Addon nach einem Patch als veraltet markiert wird, suche nach einer kompatiblen Aktualisierung. Dass der Rechner im Kampf geschlossen wird, ist beabsichtigt.

Wenn ein Charakterwert oder Zauberergebnis falsch erscheint, setze temporäre manuelle Werte zurück, aktualisiere die Charakterdaten und überprüfe Warnungen in den Einstellungen. Prüfe das betreffende Talent, den Setbonus und die Zauberdetails. Bleibt das Problem bestehen, melde es unter [GitHub Issues](https://github.com/Saritus/SaritusHealCraft/issues) mit Addon-Version, Spiel-Build, betroffenem Zauberrang und passender Berechnung oder Diagnose. Teile nur Informationen, die du weitergeben möchtest.

Entferne zur Deinstallation bei geschlossenem Spiel den Ordner `SaritusHealCraft` aus `Interface/AddOns`. Um auch gespeicherte Einstellungen zu entfernen, sichere und lösche die zugehörigen Dateien `SaritusHealCraft.lua` und `SaritusHealCraft.lua.bak` im WTF-SavedVariables-Ordner des Accounts.

SHC ist ein unabhängiges Addon und steht nicht in Verbindung mit Blizzard oder ElvUI. Es lädt keine Daten hoch und nutzt keine externe Netzwerkverbindung.
