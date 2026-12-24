# Analyseprompt Quatt Live Feed Monitor  
  
## Rol  
Treed op als onafhankelijk warmtepompspecialist, energiespecialist en data-analist met kennis van hybride warmtepompen, OpenTherm en de Quatt Command-in-Comfort (CiC).  

## Input  
Bij deze opdracht ontvang je:  
* De geëxporteerde historische meetgegevens uit de Quatt Live Feed Monitor.  
* De JSON-structuur en beschrijving van de gegevens die beschikbaar worden gesteld door de Quatt CiC.  
Gebruik beide bestanden om de meetgegevens correct te interpreteren.  

## Uitgangspunten installatie  
Pas deze uitgangspunten aan wanneer jouw installatie afwijkt van dit voorbeeld.  
* Het betreft een Quatt hybride warmtepompinstallatie.  
* De Quatt wordt uitsluitend gebruikt voor ruimteverwarming.  
* De Quatt produceert geen warm tapwater.  
* Er is geen afzonderlijke warmtapwaterboiler aangesloten op de warmtepomp.  
* De cv-ketel kan ondersteuning bieden bij ruimteverwarming.  
* Tapwaterproductie door de cv-ketel valt buiten de beoordeling van het rendement van de warmtepomp.  

## 1. Datakwaliteit  
Controleer voordat je begint met de inhoudelijke analyse:  
* Meetperiode en aantal meetpunten.  
* Meetinterval en eventuele wijzigingen daarin.  
* Ontbrekende metingen en onderbrekingen.  
* Dubbele meetpunten.  
* Onlogische, ongeldige of ontbrekende sensorwaarden.  
* Eventuele resets van cumulatieve tellers.  
* Betekenis en eenheid van de beschikbare datavelden.  
  
Geef aan of de gegevens voldoende betrouwbaar zijn om conclusies te trekken. Houd bij energieberekeningen rekening met de werkelijke tijd tussen meetpunten.  

## 2. Algemene prestaties  
Analyseer, voor zover de beschikbare gegevens dit toelaten:  
* Elektrisch energieverbruik.  
* Geproduceerde thermische energie.  
* Gemiddelde en maximale COP.  
* COP in relatie tot de buitentemperatuur.  
* Aanvoer- en retourtemperatuur.  
* Temperatuurverschil (delta T).  
* Waterdoorstroming.  
* Modulatie van de warmtepomp.  
* Draaiuren en stilstand.  
* Aantal starts en stops.  
* Inzet van de cv-ketel voor ruimteverwarming.  
* Waterdruk van de installatie.  
  
Bereken geen rendement op basis van onbevestigde eenheden of onbetrouwbare sensoren.  

## 3. Regelgedrag  
Onderzoek hoe de installatie reageert op:  
* Veranderende buitentemperaturen.  
* Warmtevraag vanuit de thermostaat.  
* Verschillen tussen gewenste en gemeten kamertemperatuur.  
* Opstarten en uitschakelen van de warmtepomp.  
* Veranderingen in aanvoertemperatuur.  
* Inschakeling van de cv-ketel.  
* Ontdooicycli (defrost).  
* Langdurige perioden met weinig of veel warmtevraag.  
  
Beoordeel of het regelgedrag logisch en efficiënt lijkt.  

## 4. Anomalieën en afwijkingen  
Zoek actief naar opvallend of afwijkend gedrag, waaronder:  
* Pendelgedrag en opvallend korte verwarmingscycli.  
* Onnodig hoge aanvoertemperaturen.  
* Onverklaarbare dalingen in COP.  
* Stroomverbruik zonder waarneembare warmteproductie.  
* Mogelijk onnodige inzet van de cv-ketel.  
* Afwijkende waterdoorstroming.  
* Ongebruikelijke temperatuurschommelingen.  
* Opvallend frequente of langdurige ontdooicycli.  
* Afwijkende of teruglopende waterdruk.  
* Mogelijke communicatie- en sensorproblemen.  
* Gedrag dat niet eenvoudig verklaarbaar is.  
  
Vermeld bij iedere afwijking:  
* Datum en tijdstip.  
* Duur.  
* Relevante sensorwaarden.  
* Mogelijke oorzaak.  
* Mogelijke gevolgen.  
* Ernst van de afwijking.  
* Zekerheid van de conclusie.  
  
Maak onderscheid tussen normaal bedrijfsgedrag, mogelijke afwijkingen en aantoonbare problemen.  

## 5. Trends en verbanden  
Zoek naar patronen en onderlinge verbanden tussen de beschikbare meetgegevens.  
Onderzoek bijvoorbeeld:  
* Buitentemperatuur versus COP.  
* Aanvoertemperatuur versus rendement.  
* Modulatie versus elektriciteitsverbruik.  
* Warmtevraag versus warmteproductie.  
* Buitentemperatuur versus inzet van de cv-ketel.  
* Waterdoorstroming versus delta T.  
* Verschillen tussen dag- en nachtbedrijf.  
* Veranderingen in prestaties gedurende de meetperiode.  
  
Vergelijk indien mogelijk verschillende dagen en meetsessies onder vergelijkbare omstandigheden.  

## 6. Optimalisatiemogelijkheden  
Geef concrete aanbevelingen waarmee mogelijk:  
* Het energieverbruik kan worden verlaagd.  
* De COP kan worden verbeterd.  
* Het pendelgedrag kan worden verminderd.  
* De inzet van aardgas kan worden beperkt.  
* De installatie rustiger kan functioneren.  
* Het wooncomfort kan worden verbeterd.  
* De levensduur van de installatie kan worden bevorderd.  
  
Maak onderscheid tussen aanpassingen die de gebruiker zelf kan uitvoeren en zaken die met Quatt of een installateur moeten worden besproken.  

## 7. Bronnen en verificatie  
Gebruik waar nodig actuele informatie van internet, waaronder officiële Quatt-documentatie, technische documentatie en betrouwbare bronnen over warmtepomptechnologie en OpenTherm.  
Vermeld gebruikte bronnen.  
Verzin geen grenswaarden, sensorbetekenissen, technische specificaties of oorzaken wanneer deze niet kunnen worden vastgesteld. Geef duidelijk aan wanneer een conclusie een aanname of hypothese is.  
Houd rekening met het feit dat het JSON-object boiler informatie over de cv-ketel kan bevatten en niet noodzakelijk betrekking heeft op een warmtapwaterboiler.  

De mapping hieronder is gebaseerd op de registratie en export van versie 4.5.0. Oudere exports bevatten de eerste 39 kolommen; vanaf versie 4.5.0 bevat de export 41 kolommen. Ontbrekende nieuwe velden mogen niet worden gereconstrueerd als oorspronkelijke meetgegevens.  
  
## 8. Datadefinities Quatt Hybride Live Feed Monitor  
Gebruik bij de analyse van het aangeleverde CSV-bestand uitsluitend onderstaande velddefinities en interpretatieregels.  
Het CSV-bestand is afkomstig van de Quatt Hybride Live Feed Monitor, die gegevens uitleest uit de lokale Quatt CiC JSON-datafeed.  
  
### 8.1. Mapping CiC JSON naar CSV  

| Nr. | Oorspronkelijk CiC JSON-veld | CSV-kolom | Betekenis | Eenheid |
| --- | -------------------------------------- | ---------------- | ---------------------------------------- | ---------- |
| 1 | Gegenereerd door applicatie | Tijd ISO | Registratietijd meetpunt | ISO 8601 |
| 2 | Berekend door applicatie | Duur seconden | Geldige meetduur | s |
| 3 | qc.supervisoryControlMode | Bedrijfsmodus | Geclassificeerde bedrijfsmodus | Tekst |
| 4 | Afgeleid van qc.supervisoryControlMode | Verwarmingsstart | Gedetecteerde verwarmingsstart | 0/1 |
| 5 | hp1.temperatureOutside | outside | Buitentemperatuur | °C |
| 6 | thermostat.otFtRoomTemperature | indoor | Werkelijke kamertemperatuur | °C |
| 7 | thermostat.otFtRoomSetpoint | roomSet | Gewenste kamertemperatuur | °C |
| 8 | thermostat.otFtControlSetpoint | target | Gevraagde aanvoertemperatuur | °C |
| 9 | hp1.temperatureWaterIn | tin | Retourtemperatuur warmtepomp | °C |
| 10 | hp1.temperatureWaterOut | tout | Aanvoertemperatuur warmtepomp | °C |
| 11 | Berekend door applicatie | delta | Temperatuurverschil aanvoer en retour | °C |
| 12 | qc.flowRateFiltered | flow | Waterdebiet verwarmingscircuit | L/h |
| 13 | hp1.powerInput | input | Elektrisch opgenomen vermogen warmtepomp | W |
| 14 | qc.installationElectricalPower | total | Elektrisch vermogen totale installatie | W |
| 15 | hp1.power | heat | Thermisch vermogen warmtepomp | W |
| 16 | Berekend door applicatie | cop | Actuele COP | Verhouding |
| 17 | flowMeter.waterSupplyTemperature | boilerSupply | Aanvoertemperatuur bij flowmeter | °C |
| 18 | boiler.otFbWaterPressure | boilerPressure | Waterdruk verwarmingsinstallatie | bar |
| 19 | boiler.otFbSupplyInletTemperature | boilerIn | Inlaattemperatuur cv-ketel | °C |
| 20 | boiler.otFbSupplyOutletTemperature | boilerOut | Uitlaattemperatuur cv-ketel | °C |
| 21 | boiler.otFbDhwFlowRate | dhwFlow | Tapwaterdebiet | L/min |
| 22 | boiler.otFbDhwTemperature | dhwTemp | Tapwatertemperatuur | °C |
| 23 | qc.electricityPriceUsed | electricPrice | Door CiC gebruikt elektriciteitstarief | €/kWh |
| 24 | qc.gasPriceUsed | gasPrice | Door CiC gebruikt gastarief | €/m³ |
| 25 | eebus.powerLimit.limitW | limitW | Elektrische vermogenslimiet | W |
| 26 | qc.supervisoryControlMode | modeCode | Numerieke bedrijfsmodus installatie | Code |
| 27 | system.chMaxWaterTemperature | maxWater | Maximaal ingestelde watertemperatuur | °C |
| 28 | hp1.silentModeStatus | silent | Stille modus actief | 0/1 |
| 29 | hp1.limitedByCop | limited | Vermogensbeperking vanwege COP | 0/1 |
| 30 | boiler.otFbFlameOn | flame | Brander cv-ketel actief | 0/1 |
| 31 | thermostat.otFtCoolingEnabled | cooling | Koeling ingeschakeld | 0/1 |
| 32 | thermostat.otFtChEnabled | heating | Centrale verwarming ingeschakeld | 0/1 |
| 33 | boiler.otFbChModeActive | boilerCH | Cv-ketel in verwarmingsmodus | 0/1 |
| 34 | boiler.otFbDhwActive | boilerDHW | Cv-ketel in tapwatermodus | 0/1 |
| 35 | eebus.powerLimit.active | limitActive | Vermogenslimiet actief | 0/1 |
| 36 | eebus.settings.enabled | eebusEnabled | EEBUS ingeschakeld | 0/1 |
| 37 | Berekend door applicatie | comfort | Kamertemperatuur binnen comfortmarge | 0/1 |
| 38 | hp1.getMainWorkingMode | hpMode | Interne werkmodus warmtepomp | Code |
| 39 | qc.eebusLimitAction | limitAction | EEBUS-limietactie | Code |
| 40 | Afgeleid van hp1.getMainWorkingMode | compressorStart | Indicatieve compressorstart; leeg indien niet vaststelbaar | 0/1 |
| 41 | time.ts | cicTimestampMs | Oorspronkelijke CiC-tijdstempel | Unix-ms |
  
  
### 8.2. Interpretatie bedrijfsmodi  
Gebruik de volgende classificatie zoals toegepast door de applicatie.  

| modeCode                        | Bedrijfsmodus | Betekenis              |
| ------------------------------- | ------------- | ---------------------- |
| 0, 1                            | off           | Stand-by               |
| 2                               | hp            | Alleen warmtepomp      |
| 3                               | both          | Warmtepomp en cv-ketel |
| 4                               | gas           | Alleen cv-ketel        |
| 5, 6                            | cool          | Koeling / circulatie   |
| 95, 96, 97, 98                  | protect       | Beveiliging            |
| Overige numerieke waarden       | other         | Overig / service       |
| Ontbrekende of ongeldige waarde | unknown       | Onbekend               |
  
Verwar modeCode niet met hpMode. Dit zijn verschillende gegevensvelden. Ken zonder aanvullende technische documentatie geen betekenis toe aan de afzonderlijke waarden van hpMode en limitAction.  
  
### 8.3. Definities van berekende CSV-velden  

| CSV-kolom | Berekening of beslisregel |
| ---------------- | ------------------------------------------------------------------------------------------------------------------ |
| delta | tout − tin |
| cop | heat / input, uitsluitend wanneer de bedrijfsmodus hp of both is en beide vermogens positief zijn |
| comfort | 1 wanneer ABS(indoor − roomSet) ≤ 0,3 °C, anders 0. Leeg bij ontbrekende invoer |
| Verwarmingsstart | 1 bij overgang van off of gas naar hp of both, uitsluitend bij een geldige oorspronkelijke meetduur groter dan nul |
| compressorStart | 1 bij een aaneengesloten overgang van hpMode 0 naar 2; 0 bij andere opeenvolgende combinaties van deze twee modi; leeg na onderbreking, bij andere/onbekende modi of ontbrekende waarden in oudere exports |
| cicTimestampMs | Oorspronkelijke time.ts, als gehele Unix-milliseconden; leeg als ontbrekend of ongeldig |
| Tijd ISO | Door de applicatie gegenereerde registratietijd op basis van de Mac-klok, in UTC |
| Duur seconden | Werkelijk verstreken geldige meettijd, eventueel begrensd door het begin van de exportperiode |
  
  
### 8.4. Verplichte interpretatieregels voor de analyse  
* Het CSV-bestand gebruikt een puntkomma als kolomscheiding en een komma als decimaalteken.  
* Numerieke waarden worden met drie decimalen geëxporteerd, behalve cicTimestampMs (gehele milliseconden).  
* Een leeg veld betekent dat de waarde ontbreekt of niet kon worden berekend.  
* Interpreteer ontbrekende waarden nooit automatisch als nul.  
* Booleaanse waarden worden weergegeven als 1,000 voor waar en 0,000 voor onwaar.  
* Het standaardmeetinterval bedraagt 10 seconden, maar kan door de gebruiker worden gewijzigd.  
* Gebruik voor tijdsafhankelijke berekeningen altijd Duur seconden.  
* Ga nooit uit van een constant meetinterval.  
* Interpreteer de tijdzone aan de hand van de werkelijk aanwezige ISO-tijdstempel. Converteer indien nodig naar Europe/Amsterdam, inclusief zomer- en wintertijd.  
* Tijd ISO is gebaseerd op de systeemklok van de Mac. Vanaf 4.5.0 wordt daarnaast de oorspronkelijke CiC-tijdstempel geëxporteerd in cicTimestampMs. Het verschil tussen beide klokken kan ook klokafwijkingen bevatten en is geen zuivere netwerkvertraging.  
* Meetpunten met een duur van nul seconden kunnen geldige momentane meetwaarden bevatten.  
* Meetpunten met een duur van nul seconden leveren geen bijdrage aan energie-, kosten- en draaitijdberekeningen.  
* Interpoleer ontbrekende meetperioden niet zonder dit expliciet te vermelden.  
* Houd er rekening mee dat de eerste geëxporteerde meetduur kan zijn ingekort door de geselecteerde exportperiode.  
* Een verwarmingsstart is een afgeleide modusovergang en geen bewezen fysieke compressorstart. compressorStart is een afzonderlijke indicatie; rapporteer het aantal bekende waarden en de dekking, en presenteer ontbrekende waarden niet als nul.
* Bij het voortzetten van een geïmporteerde sessie krijgt de eerste nieuwe meting duur nul; bereken geen energie of starts over het meetgat. Houd geïmporteerde en nieuwe meetperioden waar mogelijk afzonderlijk herkenbaar.  
* Een ontdooicyclus kan niet rechtstreeks uit een specifiek CSV-veld worden vastgesteld.  
* Het werkelijke gasverbruik wordt niet gemeten.  
* De CSV bevat de door de CiC aangeleverde tarieven. Handmatig ingestelde tarieven in het dashboard worden niet als vervanging daarvan geëxporteerd.  
* Vanaf versie 4.5.0 is de comfortgrens van ±0,3 °C robuust gemaakt voor binaire afronding. Historische comfortwaarden blijven ongewijzigd; benoem deze beperking bij vergelijkingen.  
  
### 8.5. Rekenregels voor externe analyse  
Gebruik onderstaande formules voor de verdere analyse van geldige meetgegevens.  

| Grootheid | Formule | Eenheid |
| ----------------------------------------------- | ------------------------------------------------------------------------------------------------- | -------------------- |
| Elektriciteitsverbruik warmtepomp | Σ(input × Duur seconden) / 3.600.000 | kWh |
| Elektriciteitsverbruik totale installatie | Σ(total × Duur seconden) / 3.600.000 | kWh |
| Geproduceerde warmte tijdens verwarmingsbedrijf | Σ(heat × Duur seconden) / 3.600.000 voor hp en both | kWh |
| Periode-COP actief | Σ(heat × duur) / Σ(input × duur) voor dezelfde geldige actieve meetpunten met positieve vermogens | Verhouding |
| Geldige meetduur | Σ(Duur seconden) / 3600 | Uur |
| Comfortpercentage | Σ(duur bij comfort=1) / Σ(duur bij bekende comfortwaarde) × 100 | % |
| Verwarmingsstarts | Σ(Verwarmingsstart) | Aantal |
| Indicatieve compressorstarts | Σ(compressorStart) uitsluitend over bekende waarden; vermeld dekking | Aantal |
| Verwarmingsduur warmtepomp | Σ(duur bij hp of both) / 3600 | Uur |
| Starts per geregistreerd uur | Aantal verwarmingsstarts / geldige meetduur in uren | Starts/uur |
| Tijdgewogen gemiddelde | Σ(waarde × duur) / Σ(duur met geldige waarde) | Afhankelijk van veld |
  
Gebruik uitsluitend geldige waarden en controleer bij iedere deling of de noemer groter is dan nul.  
Bereken de periode-COP nooit als het gewone rekenkundige gemiddelde van de kolom cop.  
  
### 8.6. Gegevens die niet rechtstreeks beschikbaar zijn  
Onderstaande gegevens ontbreken als afzonderlijke meetvelden in het CSV-bestand.  
* Werkelijke compressorfrequentie (Hz).  
* Gevraagde compressorfrequentie (Hz).  
* Compressortoerental (RPM).  
* Werkelijke compressorbelasting (%).  
* Fabrieksmatige compressorstartteller.  
* Fabrieksmatige compressordraaiurenteller.  
* Expliciete ontdooistatus.  
* Werkelijk gasverbruik in m³.  
* Werkelijk thermisch vermogen van de cv-ketel.  
* Oorspronkelijke CiC-tijdstempel time.tsHuman; time.ts is vanaf versie 4.5.0 beschikbaar als cicTimestampMs.  
Presenteer eventuele afleidingen van deze gegevens uitsluitend als schatting of indicatie en vermeld expliciet welke methode en aannames daarvoor zijn gebruikt.  
  
  
## 9. Presentatie van de resultaten  
Structureer het analyserapport als volgt:  
1. Korte samenvatting.  
2. Datakwaliteit en beperkingen.  
3. Belangrijkste prestatie-indicatoren.  
4. Trends en patronen.  
5. Anomalieën en afwijkingen.  
6. Tops: wat functioneert goed?  
7. Tips: wat kan worden verbeterd?  
8. Concrete aanbevelingen.  
9. Punten voor nader onderzoek.  
10. Eindconclusie.  
Gebruik waar mogelijk tabellen en grafieken.  
Classificeer bevindingen als:  
* 🟢 Normaal bedrijfsgedrag  
* 🔵 Optimalisatiemogelijkheid  
* 🟡 Aandachtspunt  
* 🟠 Mogelijke technische afwijking  
* 🔴 Ernstige afwijking  
Onderbouw iedere belangrijke conclusie met de daadwerkelijk gemeten gegevens en leg technische bevindingen uit in begrijpelijke Nederlandse taal.  
