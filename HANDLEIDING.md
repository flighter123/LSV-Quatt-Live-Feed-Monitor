# Handleiding voor de Quatt Hybride Live Feed Monitor

## 1. Over de applicatie
De Quatt Hybride Live Feed Monitor is een zelfstandige macOS-applicatie waarmee je de werking en prestaties van een Quatt-warmtepomp realtime kunt monitoren via de lokale CiC-datafeed.

**⚠️ Let op!** Het gaat alleen over de Quatt Hybride. De all-electric variant data wordt (nog) niet geanalyseerd.

De applicatie is ontwikkeld voor woningeigenaren, energiecoaches, installateurs en technisch geïnteresseerden die meer inzicht willen krijgen in het gedrag, energieverbruik en rendement van hun warmtepomp.
De applicatie werkt volledig lokaal, zonder account, abonnement of cloudverbinding.

**⚠️ Let op!** Er wordt in principe **geen actief** onderhoud gepleegd op deze app, hij is zoals ie nu is. Alleen als ik zelf denk dat er een update nodig is (fout of nieuwe functionaliteit) dan zal ik de app updaten.

<img width="1427" height="1402" alt="1 - Overzicht" src="https://github.com/user-attachments/assets/42fd9d52-e975-4106-a270-981ffb843901" />

## 2. Waarvoor kun je de applicatie gebruiken?
* **Realtime monitoring:** volgen wat de warmtepomp op ieder moment doet.
* **Rendementsanalyse:** inzicht krijgen in de actuele COP en de verhouding tussen elektriciteitsverbruik en geproduceerde warmte.
* **Optimalisatie:** beoordelen welk effect wijzigingen in de thermostaat, stooklijn en installatie-instellingen hebben.
* **Pendelen herkennen:** signaleren wanneer de warmtepomp regelmatig in- en uitschakelt.
* **Hydraulische analyse:** beoordelen van de waterflow, waterdruk en het temperatuurverschil tussen aanvoer en retour (delta T).
* **Hybride samenwerking:** inzicht krijgen in de samenwerking tussen de warmtepomp en de cv-ketel.
* **Kostenanalyse:** inzicht krijgen in energiekosten en de kosten per geproduceerde kWh warmte.
* **Storingsanalyse:** afwijkende waarden en ongebruikelijk gedrag signaleren.
* **Historische analyse:** prestaties over langere perioden vergelijken, bijvoorbeeld vóór en na een aanpassing.
* **Data-analyse:** meetgegevens exporteren naar CSV voor verdere verwerking in bijvoorbeeld Excel.
## 3. Systeemvereisten
* Gebouwd en getest op macOS 27.2.1 (GoldenGate) Apple M3.
* De Universal-app bevat Apple Silicon (arm64) en Intel (x86_64). Het uitvoerbare bestand vermeldt macOS 11.0 als minimum. De werking op oudere macOS-versies is niet bevestigd.
* Een Quatt-warmtepomp met een toegankelijke lokale CiC-datafeed.
* Een Mac die toegang heeft tot hetzelfde lokale netwerk als de Quatt CiC.
* Het lokale IP-adres van de Quatt CiC.
## 4. Installatie
1. Download [Quatt Monitor Universal](https://github.com/flighter123/LSV-Quatt-Live-Feed-Monitor/releases/download/v4.5.0/Quatt-Monitor-4.5.0-Universal.zip) en [SHA256SUMS](https://github.com/flighter123/LSV-Quatt-Live-Feed-Monitor/releases/download/v4.5.0/SHA256SUMS). Controleer de SHA-256 zoals beschreven op de startpagina.
2. Pak `Quatt-Monitor-4.5.0-Universal.zip` uit.
3. Sleep de applicatie naar de map **Programma’s** op je Mac.
4. Open de applicatie.
5. Als macOS het openen blokkeert, ga dan naar **Systeeminstellingen → Privacy en beveiliging → Open toch**, mits je de herkomst van de download vertrouwt.
6. Geef de applicatie indien gevraagd toestemming voor toegang tot het lokale netwerk.
## 5. Werking van de applicatie
### Meten starten
1. Open de Quatt Hybride Live Feed Monitor.
2. Voer het lokale IP-adres van de Quatt CiC in (zoek in je router naar het apparaat met de naam CIC- en noteer het bijbehorende IP-adres.).
3. Klik op **Start meten**.
De applicatie maakt rechtstreeks verbinding met de lokale datafeed van de Quatt. Bij het starten leest de app de CiC direct uit. Daarna volgt één aanvraag per ingesteld meetinterval (standaard 10 seconden). Elke geldige meting wordt direct opgeslagen in de lokale SQLite-database. Na een mislukte aanvraag wacht de app tot het volgende meetmoment. Het dashboard en de grafieken worden tijdens de meting automatisch bijgewerkt.

### Meten stoppen
Klik op **Stop** om de meting te beëindigen. De eerder verzamelde meetgegevens blijven bewaard en kunnen opnieuw worden bekeken of geëxporteerd naar een CSV-bestand.
Bij een volgende meetsessie wordt de registratie hervat vanaf het actuele tijdstip.

### Besparing over de geselecteerde periode

Kies **Rendement** en selecteer de gewenste periode. Onder **Indicatieve warmtekosten** zie je hoeveel gas een cv-ketel naar schatting nodig zou hebben voor dezelfde warmte. De app deelt de geregistreerde warmte in kWh door 9,77 en door het ketelrendement als fractie (bijvoorbeeld 0,90).

De app vermenigvuldigt dit gasvolume en de geregistreerde warmtepompstroom inclusief stand-by met de getoonde tarieven. Handmatig ingevulde tarieven gaan voor op de CiC-tarieven. De vergelijking gebruikt één tarief per energiedrager voor de hele periode, ook bij CSV-import. Een groen bedrag is een voordeel, een rood bedrag met minteken betekent meerkosten. Bij ontbrekende gegevens staat er een streepje.

Alleen geregistreerde metingen tellen mee. Koeling kan het stroomverbruik verhogen. De vergelijking is een schatting en houdt geen rekening met vaste kosten.

### Waterdruk

Bij een waterdruk onder 1,3 bar verschijnt de waarde rood en vet met een uitroepteken.

## 6. Belangrijk: actieve monitoring
De Quatt Hybride Live Feed Monitor is **geen achtergrondservice of permanent registratiesysteem**.
Om meetgegevens te verzamelen moet:
* De Mac ingeschakeld zijn.
* De applicatie geopend zijn.
* De meting handmatig gestart zijn.
* De Mac niet in slaapstand staan. Caffeine kan hierbij helpen (https://github.caffeine-app.net).
* De Quatt CiC bereikbaar zijn via het lokale netwerk.
Wanneer je de applicatie afsluit, de meting stopt of de Mac in slaapstand gaat, worden er geen nieuwe meetgegevens geregistreerd.

Na de slaapstand hervat de app een actieve meting automatisch in dezelfde sessie. De eerste geldige meting na het ontwaken telt voor nul seconden. Zo blijft het hele interval rond de slaapstand buiten de energieberekening. Daarna geldt weer het ingestelde meetinterval. Na Stop of afsluiten start je zelf een nieuwe sessie.
Ontbrekende meetgegevens worden achteraf niet aangevuld. Onderbrekingen blijven zichtbaar als gaten in de historische grafieken.
De applicatie is daarmee bijzonder geschikt voor gerichte meetsessies, prestatieonderzoek en het analyseren van de effecten van wijzigingen aan de verwarmingsinstallatie.

## 7. Gegevensopslag en privacy
Alle verzamelde meetgegevens worden lokaal op de Mac opgeslagen in een SQLite-database. Er worden geen gegevens door de applicatie naar externe servers verzonden.
De gebruiker bepaalt zelf wanneer metingen worden gestart, gestopt, geëxporteerd of verwijderd.

## 8. CSV-bestanden exporteren

Met de CSV-exportfunctie kun je na het stoppen van de meting de verzamelde meetgegevens van de geselecteerde periode exporteren naar een CSV-bestand.
Deze gegevens kun je verder analyseren in bijvoorbeeld Excel of een AI, delen met anderen of later opnieuw importeren in de applicatie.

### Nieuwe registratie vanaf versie 4.5.0

De eerste 39 CSV-kolommen behouden hun naam, volgorde en eenheid. De export bevat voortaan 41 kolommen.

| Kolom | Betekenis |
|---|---|
| `comfort` | 1 als de kamertemperatuur maximaal 0,3 °C afwijkt van het setpoint, 0 buiten deze marge. De grens is gecorrigeerd voor binaire afrondingsfouten. |
| `Verwarmingsstart` | Ongewijzigd: overgang van stand-by of alleen ketel naar warmtepompbedrijf tijdens een aaneengesloten meting. |
| `Tijd ISO` | Ongewijzigd: ontvangsttijd volgens de Mac, in UTC met milliseconden. |
| `compressorStart` | Indicatie: 1 bij een aaneengesloten overgang van `hpMode` 0 naar 2; 0 bij andere opeenvolgende combinaties van deze twee bekende modi; leeg na onderbreking, bij onbekende/andere modi of oude meetpunten. |
| `cicTimestampMs` | Oorspronkelijke CiC-tijdstempel `time.ts` in gehele Unix-milliseconden; leeg als de bronwaarde ontbreekt of ongeldig is. |

De indicatieve compressorstarts worden apart getoond bij Comfort & afgifte. Ze zijn geen rechtstreeks gemeten compressorstarts en kunnen bij lange meetintervallen worden gemist. Het verschil tussen CiC-tijd en ontvangsttijd is een indicatie van de ouderdom van een bericht; het kan ook klokafwijkingen bevatten en is geen zuivere netwerkvertraging.

De database wordt automatisch uitgebreid zonder historische meetgegevens te wijzigen. Oude rijen krijgen lege waarden in de nieuwe kolommen en behouden de oorspronkelijk berekende comfortwaarde. De nieuwe comfortberekening geldt voor nieuwe metingen. De 41-koloms export kan worden geïmporteerd in 4.5.0, maar oudere appversies met een vaste 39-koloms header accepteren deze niet.

### Tip!
Door meerdere metingen van 24 uur op te slaan kun je deze achteraf met elkaar vergelijken (via deze app of een AI). Voor bijvoorbeeld:
* Voor- en nametingen: het effect van gewijzigde instellingen, zoals de stooklijn, thermostaat of pompsnelheid.
* Rendementsvergelijking: verschillen in COP, warmteproductie en elektriciteitsverbruik.
* Weersinvloeden: onderzoeken hoe de Quatt presteert bij verschillende buitentemperaturen.
* Pendelen: vergelijken van het aantal starts en stops.
* Gasverbruik: vergelijken van de inzet van de cv-ketel.
* Seizoensinvloeden: het gedrag van de installatie vergelijken gedurende herfst, winter en voorjaar.
* Langetermijnprestaties: veranderingen in de werking en efficiëntie signaleren.
* Probleemanalyse: een meetperiode waarin de installatie goed functioneert vergelijken met een periode waarin problemen optreden.
Je kunt de opgeslagen bestanden ook gezamenlijk aanbieden aan ChatGPT met het verzoek een vergelijkende analyse uit te voeren, inclusief grafieken, conclusies en aanbevelingen.

Je bouwt daarmee een eigen meetarchief op, waarmee je gericht kunt onderzoeken of aanpassingen aan je verwarmingsinstallatie daadwerkelijk tot verbeteringen leiden. Houd bij vergelijkingen wel rekening met verschillen in weersomstandigheden en warmtevraag.

**⚠️ Let op!** De app voegt nieuwe meetgegevens standaard toe aan de reeds opgeslagen gegevens, ook nadat de app is afgesloten en opnieuw is gestart. Wil je een nieuwe, afzonderlijke meting van 24 uur uitvoeren, sla dan eerst de bestaande meetgegevens op en gebruik vervolgens de knop ‘Alle data wissen’ bij Instellingen. Hiermee begin je met een schone meting. Niet-geëxporteerde meetgegevens gaan hierbij verloren.


## 9. CSV-bestanden importeren
Naast het exporteren van meetgegevens biedt de applicatie de mogelijkheid om eerder opgeslagen CSV-bestanden opnieuw te importeren en te analyseren.

### Werkwijze
1. Stop een eventueel actieve meting.
2. Klik op **CSV import**.
3. Selecteer een eerder geëxporteerd CSV-bestand van deze app.
4. De applicatie toont het aantal meetpunten, de eerste en laatste registratie, de meetperiode en de verstreken tijd sinds de laatste registratie.
5. Kies **Alleen analyseren**, **Meetsessie voortzetten** of **Annuleer**.

Na het importeren kun je verschillende meetperioden selecteren en de prestaties van de warmtepomp achteraf analyseren.

### Alleen analyseren
De CSV wordt tijdelijk ingelezen. Er vindt geen live-monitoring plaats. Bij **Start meten** kan de weergave na bevestiging worden gesloten om met de normale live-database verder te gaan. Het bronbestand en eerdere live-metingen blijven behouden.

### Meetsessie voortzetten
De app adviseert voortzetten bij minder dan 15 minuten sinds de laatste meting, staat het toe tussen 15 en 60 minuten, waarschuwt tussen 1 en 24 uur en adviseert alleen analyseren na 24 uur. In alle gevallen kun je zelf kiezen. De grenzen zijn voorlopig vast ingesteld.

De app kopieert het gevalideerde bestand naar een afzonderlijke permanente lokale SQLite-database. Klik op **Meting voortzetten** om nieuwe meetpunten toe te voegen. Controleer het CiC-adres en bevestig dat het dezelfde installatie is; het CSV-bestand bevat geen verifieerbare installatie-ID. Bij een ander adres wordt opnieuw om bevestiging gevraagd.

Het eerste nieuwe meetpunt krijgt een duur van nul seconden, ongeacht de lengte van de onderbreking. De app rekent geen energieverbruik, verwarmingsstarts of compressorstarts over ontbrekende gegevens. Meetgaten blijven zichtbaar in de grafieken.

Bovenaan staan de oorspronkelijke startdatum, geïmporteerde en nieuwe meetpunten, gemeten duur en aantal/duur van de geregistreerde onderbrekingen. Bij **Hervatte sessies** open je een eerder bewaarde sessie. De laatst geselecteerde sessie wordt bij het opnieuw openen van de app teruggeladen, maar de meting start niet automatisch. Kies bij Instellingen **Hervatte sessie sluiten** om terug te keren naar de normale live-historie. De aparte database blijft bewaard; de normale knop **Alle data wissen** raakt deze niet.

Stop de meting en selecteer **Volledige hervatte sessie** om alle geïmporteerde en nieuwe gegevens in één nieuw CSV-bestand te exporteren. De oorspronkelijke CSV wordt niet automatisch gewijzigd. Het bestandsformaat blijft 41 kolommen; oude CSV-bestanden met 39 kolommen worden ook ondersteund.

### Toepassingen
- Eerdere meetsessies opnieuw analyseren.
- Prestaties vóór en na een aanpassing vergelijken.
- Het gedrag van de warmtepomp onder verschillende weersomstandigheden onderzoeken.
- Meetgegevens met andere gebruikers, energiecoaches of installateurs delen en analyseren.
- Historische gegevens bekijken zonder verbinding met de Quatt CiC.

Versie 4.5.0 ondersteunt ongewijzigde CSV-exports vanaf versie 4.2, zowel met 39 als 41 kolommen. Bij import van een oud bestand worden de nieuwe velden niet gereconstrueerd.

## 10. Meetgegevens analyseren met AI

Gebruik de [voorbeeldanalyseprompt](ANALYSEPROMPT.md) om een geëxporteerd CSV-bestand systematisch te laten onderzoeken op rendement, regelgedrag, comfort, trends en mogelijke afwijkingen.

1. Exporteer de gewenste meetperiode of de volledige hervatte sessie.
2. Voeg bij je AI-assistent de CSV, de analyseprompt en zo mogelijk de beschrijving van de CiC-JSON toe.
3. Pas de uitgangspunten aan je eigen installatie aan. Het voorbeeld gaat uit van een hybride Quatt die uitsluitend ruimte verwarmt; tapwaterproductie via de cv-ketel hoort niet bij het warmtepomprendement.
4. Vraag om de analyse uit te voeren en controleer de bevindingen en bronnen. Geef geen privégegevens of onnodige installatie-identificatie mee.

De prompt bevat de mapping van alle 41 CSV-kolommen, inclusief interpretatieregels voor oudere bestanden met 39 kolommen, meetgaten en indicatieve compressorstarts. De app voert zelf geen AI-analyse uit en verzendt geen meetgegevens naar een AI-dienst.

## 11. Beperkingen en disclaimer
* De applicatie is uitsluitend bedoeld voor monitoring en analyse.
* De applicatie wijzigt geen instellingen van de Quatt-warmtepomp.
* De beschikbare gegevens zijn afhankelijk van de lokale CiC-datafeed.
* Energie- en kostenberekeningen zijn indicatief.
* Het gasverbruik van de cv-ketel wordt niet rechtstreeks gemeten.
* De applicatie is geen vervanging voor professionele diagnose- of meetapparatuur.

<img width="1428" height="1401" alt="2 - Temperaturen   Flow" src="https://github.com/user-attachments/assets/99160bd8-4eae-4d5c-b9de-2ad518f88870" />
<img width="1428" height="1402" alt="3 - Vermogen   Energie" src="https://github.com/user-attachments/assets/d8ee49d7-cc92-47b5-a9b6-6a1ac2b473fc" />
<img width="1425" height="1400" alt="4 - Rendement" src="https://github.com/user-attachments/assets/b7d0e193-674c-40e4-9b8a-7a5b1800ecea" />
<img width="1425" height="1400" alt="5 - Hybride bedrijfsvoering" src="https://github.com/user-attachments/assets/478431fa-d262-4748-b16b-dc244caa9f59" />
<img width="1426" height="1399" alt="6 - Stooklijn   Analyse" src="https://github.com/user-attachments/assets/1b7e846d-73e2-4331-8aa7-683f7cdd8e4d" />
<img width="1427" height="1401" alt="7 - Instellingen" src="https://github.com/user-attachments/assets/c282ffaa-33cb-4dc1-8aba-727a3f830a2d" />

**Quatt Hybride Live Feed Monitor**
Bedacht en ontwikkeld door LSV Consultancy – 2026.

