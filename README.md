# Quatt Hybride Live Feed Monitor - Manual  
#   
## 1. Over de applicatie  
De Quatt Hybride Live Feed Monitor is een zelfstandige macOS-applicatie waarmee je de werking en prestaties van een Quatt-warmtepomp realtime kunt monitoren via de lokale CiC-datafeed.

**⚠️ Let op!** Het gaat alleen over de Quatt Hybride. De all-electric variant data wordt (nog) niet geanalyseerd.

De applicatie is ontwikkeld voor woningeigenaren, energiecoaches, installateurs en technisch geïnteresseerden die meer inzicht willen krijgen in het gedrag, energieverbruik en rendement van hun warmtepomp.  
De applicatie werkt volledig lokaal, zonder account, abonnement of cloudverbinding. 

**⚠️ Let op!** Er wordt in principe **geen actief** onderhoud gepleegd op deze app, hij is zoals ie nu is. Alleen als ik zelf denk dat er een update nodig is (fout of nieuwe functionaliteit) dan zal ik de app updaten. 

<img width="1367" height="1357" alt="1 - Overzicht" src="https://github.com/user-attachments/assets/a016a1cf-34c5-49b4-a53f-12d7fca427f3" />

## 2. Waarvoor kun je de applicatie gebruiken?  
* ****Realtime monitoring:**** volgen wat de warmtepomp op ieder moment doet.  
* ****Rendementsanalyse:**** inzicht krijgen in de actuele COP en de verhouding tussen elektriciteitsverbruik en geproduceerde warmte.  
* ****Optimalisatie:**** beoordelen welk effect wijzigingen in de thermostaat, stooklijn en installatie-instellingen hebben.  
* ****Pendelen herkennen:**** signaleren wanneer de warmtepomp regelmatig in- en uitschakelt.  
* ****Hydraulische analyse:**** beoordelen van de waterflow, waterdruk en het temperatuurverschil tussen aanvoer en retour (delta T).  
* ****Hybride samenwerking:**** inzicht krijgen in de samenwerking tussen de warmtepomp en de cv-ketel.  
* ****Kostenanalyse:**** inzicht krijgen in energiekosten en de kosten per geproduceerde kWh warmte.  
* ****Storingsanalyse:**** afwijkende waarden en ongebruikelijk gedrag signaleren.  
* ****Historische analyse:**** prestaties over langere perioden vergelijken, bijvoorbeeld vóór en na een aanpassing.  
* ****Data-analyse:**** meetgegevens exporteren naar CSV voor verdere verwerking in bijvoorbeeld Excel.  
## 3. Systeemvereisten  
* macOS 11 of hoger.  
* Intel- of Apple Silicon-processor, afhankelijk van de aangeboden compilatie.  
* Een Quatt-warmtepomp met een toegankelijke lokale CiC-datafeed.  
* Een Mac die toegang heeft tot hetzelfde lokale netwerk als de Quatt CiC.  
* Het lokale IP-adres van de Quatt CiC.  
## 4. Installatie  
1. Download de nieuwste versie van de applicatie via ****Releases**** op GitHub.  
2. Pak het gedownloade ZIP-bestand uit.  
3. Sleep de applicatie naar de map ****Programma’s**** op je Mac.  
4. Open de applicatie.  
5. Als macOS het openen blokkeert, ga dan naar ****Systeeminstellingen → Privacy en beveiliging → Open toch****, mits je de herkomst van de download vertrouwt.  
6. Geef de applicatie indien gevraagd toestemming voor toegang tot het lokale netwerk.  
## 5. Werking van de applicatie  
### Meten starten  
1. Open de Quatt Hybride Live Feed Monitor.  
2. Voer het lokale IP-adres van de Quatt CiC in (zoek in je router naar het apparaat met de naam CIC- en noteer het bijbehorende IP-adres.).  
3. Klik op ****Start meten****.  
De applicatie maakt rechtstreeks verbinding met de lokale datafeed van de Quatt. De actuele gegevens worden ongeveer iedere seconde opgehaald en iedere tien seconden opgeslagen in een lokale SQLite-database, mits geldige meetgegevens beschikbaar zijn. Het dashboard en de grafieken worden tijdens de meting automatisch bijgewerkt.  
  
### Meten stoppen  
Klik op ****Stop**** om de meting te beëindigen. De eerder verzamelde meetgegevens blijven bewaard en kunnen opnieuw worden bekeken of geëxporteerd naar een CSV-bestand.  
Bij een volgende meetsessie wordt de registratie hervat vanaf het actuele tijdstip.  
  
## 6. Belangrijk: actieve monitoring  
De Quatt Live Feed Monitor is ****geen achtergrondservice of permanent registratiesysteem****.  
Om meetgegevens te verzamelen moet:  
* De Mac ingeschakeld zijn.  
* De applicatie geopend zijn.  
* De meting handmatig gestart zijn.  
* De Mac niet in slaapstand staan. Caffeine kan hierbij helpen (https://github.caffeine-app.net).  
* De Quatt CiC bereikbaar zijn via het lokale netwerk.  
Wanneer je de applicatie afsluit, de meting stopt of de Mac in slaapstand gaat, worden er geen nieuwe meetgegevens geregistreerd.  
Ontbrekende meetgegevens worden achteraf niet aangevuld. Onderbrekingen blijven zichtbaar als gaten in de historische grafieken.  
De applicatie is daarmee bijzonder geschikt voor gerichte meetsessies, prestatieonderzoek en het analyseren van de effecten van wijzigingen aan de verwarmingsinstallatie.  
  
## 7. Gegevensopslag en privacy  
Alle verzamelde meetgegevens worden lokaal op de Mac opgeslagen in een SQLite-database. Er worden geen gegevens door de applicatie naar externe servers verzonden.  
De gebruiker bepaalt zelf wanneer metingen worden gestart, gestopt, geëxporteerd of verwijderd. 

Met de CSV-exportfunctie kun je na het stoppen van de meting de verzamelde meetgegevens van de geselecteerde periode exporteren naar een CSV-bestand.
Deze gegevens kun je verder analyseren in bijvoorbeeld Excel of een AI, delen met anderen of later opnieuw importeren in de applicatie.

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
4. De applicatie toont automatisch de historische meetgegevens, grafieken, tijdlijnen en rendementsanalyses.

Na het importeren kun je verschillende meetperioden selecteren en de prestaties van de warmtepomp achteraf analyseren.

### Let op
Tijdens het bekijken van geïmporteerde meetgegevens vindt geen live-monitoring plaats.
Wanneer je opnieuw op **Start meten** klikt, vraagt de applicatie eerst toestemming om de geïmporteerde gegevens uit de tijdelijke database te wissen. Hiermee wordt voorkomen dat historische CSV-gegevens worden vermengd met nieuwe live-metingen.
Het oorspronkelijke CSV-bestand en de eerder lokaal opgeslagen live-metingen blijven behouden.
Geïmporteerde gegevens zijn tijdelijk beschikbaar en worden niet permanent opgeslagen. Na het afsluiten van de applicatie moet het CSV-bestand opnieuw worden geïmporteerd.

### Toepassingen
- Eerdere meetsessies opnieuw analyseren.
- Prestaties vóór en na een aanpassing vergelijken.
- Het gedrag van de warmtepomp onder verschillende weersomstandigheden onderzoeken.
- Meetgegevens met andere gebruikers, energiecoaches of installateurs delen en analyseren.
- Historische gegevens bekijken zonder verbinding met de Quatt CiC.

De applicatie ondersteunt ongewijzigde CSV-exports vanaf versie 4.2.
  
## 10. Beperkingen en disclaimer  
* De applicatie is uitsluitend bedoeld voor monitoring en analyse.  
* De applicatie wijzigt geen instellingen van de Quatt-warmtepomp.  
* De beschikbare gegevens zijn afhankelijk van de lokale CiC-datafeed.  
* Energie- en kostenberekeningen zijn indicatief.  
* Het gasverbruik van de cv-ketel wordt niet rechtstreeks gemeten.  
* De applicatie is geen vervanging voor professionele diagnose- of meetapparatuur.  

<img width="1370" height="1363" alt="7 - Instellingen" src="https://github.com/user-attachments/assets/5ffdfa6c-1f2e-475c-bb37-9c22ca9342ff" />
<img width="1368" height="1368" alt="6 - Stooklijn en Analyse" src="https://github.com/user-attachments/assets/50187bdf-d116-4db0-bf5e-ca3f5d69ab58" />
<img width="1368" height="1360" alt="5 - Hybride bedrijfsvoering" src="https://github.com/user-attachments/assets/c41cb516-d281-48d5-b15a-a97b479b54ea" />
<img width="1368" height="1363" alt="4 - Rendement" src="https://github.com/user-attachments/assets/29c600ea-cbd1-4153-af04-90f26fee10e8" />
<img width="1367" height="1365" alt="3 - Vermogen en Energie" src="https://github.com/user-attachments/assets/7b58900b-3e06-41d7-a5bc-7d2cb95e55e7" />
<img width="1369" height="1363" alt="2 - Temperatuur en Flow" src="https://github.com/user-attachments/assets/67e7824f-4da6-48d5-9548-923ee24a9e25" />

****Quatt Hybrid Live Feed Monitor****  
Bedacht en ontwikkeld door LSV Consultancy – 2026.
