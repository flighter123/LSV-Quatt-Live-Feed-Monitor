# Versies

## 4.5.0 (build 10)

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
- Nieuwe [analyseprompt](ANALYSEPROMPT.md) met de volledige CiC-naar-CSV-mapping, rekenregels en aanwijzingen voor datakwaliteit, trends en anomalieën.

## 4.4.2 (build 8)

- De CiC wordt direct bij de start uitgelezen en daarna eenmaal per ingesteld interval (standaard 10 seconden). De app slaat elke geldige meting op.
- Na de slaapstand gaat een actieve meting verder in dezelfde sessie. De eerste geldige meting na het ontwaken telt voor nul seconden. Een gestopte meting blijft gestopt.

## 4.4.1 (build 7)
- Rendement toont per periode de geschatte gasbesparing, stroomkosten en het verschil in euro’s.

- Waterdruk onder 1,3 bar verschijnt rood en vet met een uitroepteken.
- De statusbalk en verbindingsbediening blijven zichtbaar tijdens het scrollen.
- De grafieken per buitentemperatuurbereik tonen elk interval eenmaal, met waarden boven de staven en een schaal vanaf nul.

## 4.4 (build 5)

De Universal-build bevat één app voor Apple Silicon en Intel. Het bouwscript controleert beide architecturen en maakt één SHA-256-controlesom. De eerdere release met tag `v1` bevat alleen Apple Silicon.

De bronbestanden zijn ongewijzigd overgenomen uit [Source.zip op commit ddb9548](https://github.com/flighter123/LSV-Quatt-Live-Feed-Monitor/blob/ddb9548/Source.zip). De nieuwe mappenstructuur en het lokale bouwscript wijzigen de gepubliceerde app niet.

