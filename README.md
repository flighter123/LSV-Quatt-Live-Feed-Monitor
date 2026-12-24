# Quatt Hybride Live Feed Monitor

**Versie 4.5.0 (build 10)** — nieuwe registratie, hervatbare CSV-meetsessies en een voorbeeldprompt voor AI-analyse.

Volg het stroomverbruik, de warmteproductie en het rendement van je Quatt Hybride op je Mac. De app leest de lokale CiC-datafeed uit en bewaart je metingen op je Mac. Je hebt geen account of abonnement nodig.

**[Download v4.5.0 Universal voor Intel en Apple Silicon](https://github.com/flighter123/LSV-Quatt-Live-Feed-Monitor/releases/download/v4.5.0/Quatt-Monitor-4.5.0-Universal.zip)** · [Handleiding](HANDLEIDING.md) · [Analyseprompt](ANALYSEPROMPT.md) · [Versiegegevens](CHANGELOG.md)

Download ook de [SHA-256-controlesom](https://github.com/flighter123/LSV-Quatt-Live-Feed-Monitor/releases/download/v4.5.0/SHA256SUMS). De app is lokaal ondertekend en niet door Apple genotariseerd. macOS kan bij het openen een waarschuwing tonen.

## Aan de slag

1. Gebruik een Mac met Intel of Apple Silicon en een Quatt Hybride met een bereikbare CiC.
2. Pak de ZIP uit en sleep de app naar Programma’s. Geef de app toegang tot het lokale netwerk als macOS daarom vraagt.
3. Verbind je Mac met hetzelfde netwerk als de CiC, vul het lokale IP-adres van de CiC in en klik op **Start meten**.

Laat je Mac wakker en de app open tijdens het meten. Je kunt later de historie bekijken of gegevens naar CSV exporteren.

<img width="1427" height="1402" alt="1 - Overzicht" src="https://github.com/user-attachments/assets/42fd9d52-e975-4106-a270-981ffb843901" />

## Controleer de download

Open Terminal in de map met `Quatt-Monitor-4.5.0-Universal.zip` en `SHA256SUMS`. Controleer vóór het uitpakken of de uitkomst **OK** is.

```sh
shasum -a 256 -c SHA256SUMS
```

## Broncode en onderhoud

De Swift-code staat in [Sources](Sources). Het dashboard, pictogram en de app-instellingen staan in [Resources](Resources). Zie [Zelf bouwen](BUILD.md) voor een lokale build.

LSV Consultancy onderhoudt deze app incidenteel. Er is geen vaste planning voor updates. [GPL versie 3](LICENSE).

