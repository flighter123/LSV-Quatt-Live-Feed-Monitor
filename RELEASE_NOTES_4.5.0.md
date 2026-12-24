## Nieuw in versie 4.5.0 (build 10)

- Het lokale bouwscript ondersteunt `--arm64` voor een Apple Silicon-testversie zonder Intel-compilatie. De Universal-optie blijft behouden.
- Bij CSV-import verschijnt na validatie een keuze: analyseren, voortzetten of annuleren. De aanbeveling is gebaseerd op het tijdsverschil sinds de laatste meting.
- Voortgezette sessies krijgen een eigen permanente database. De oorspronkelijke CSV en normale live-historie blijven onaangetast.
- Bevestig bij de eerste hervatting of gewijzigd CiC-adres dat het dezelfde installatie betreft. Het eerste nieuwe meetpunt na een onderbreking telt nul seconden.
- Hervatte sessies kunnen worden heropend na afsluiten van de app. Toon geïmporteerde/nieuwe meetpunten, meetduur en onderbrekingen; exporteer het geheel als één CSV.
- Comfortmarge van ±0,3 °C robuust gemaakt voor afronding van kommagetallen.
- Indicatieve compressorstarts afzonderlijk geregistreerd bij een aaneengesloten overgang van `hpMode` 0 naar 2. Geen directe compressormeting.
- De oorspronkelijke CiC-tijdstempel `time.ts` wordt aanvullend opgeslagen als `cicTimestampMs`. `Tijd ISO` blijft de UTC-ontvangsttijd van de Mac.
- CSV-export behoudt de oorspronkelijke 39 kolommen, met `compressorStart` en `cicTimestampMs` als laatste twee kolommen. Ontbrekende waarden blijven leeg. Import ondersteunt beide formaten.
- De bestaande SQLite-database wordt uitgebreid met twee nullable kolommen; historische meetwaarden worden niet herschreven.

- Handleiding uitgebreid met hervatbare CSV-sessies, registratie en externe AI-analyse.
- Nieuwe [analyseprompt](https://github.com/flighter123/LSV-Quatt-Live-Feed-Monitor/blob/v4.5.0/ANALYSEPROMPT.md) met de volledige CiC-naar-CSV-mapping, rekenregels en aanwijzingen voor datakwaliteit, trends en anomalieën.


## Installatie

Download de Universal-ZIP (Intel en Apple Silicon) en controleer de SHA-256. De app is ad-hoc ondertekend, niet door Apple genotariseerd. Zie de [handleiding](https://github.com/flighter123/LSV-Quatt-Live-Feed-Monitor/blob/v4.5.0/HANDLEIDING.md).
