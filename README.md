# Quatt Hybride Live Feed Monitor

Volg het stroomverbruik, de warmteproductie en het rendement van je Quatt Hybride op je Mac. De app leest de lokale CiC-datafeed uit en bewaart je metingen op je Mac. Je hebt geen account of abonnement nodig.

**[Download versie 4.4 voor Apple Silicon (ZIP)](https://github.com/flighter123/LSV-Quatt-Live-Feed-Monitor/releases/download/v1/Quatt.Hybride.Live.Feed.Monitor.zip)** · [Handleiding](HANDLEIDING.md) · [Versiegegevens](CHANGELOG.md)

## Aan de slag

1. Controleer of je Mac een Apple Silicon-chip heeft. De download werkt niet op Intel-Macs. De app ondersteunt alleen de Quatt Hybride.
2. Pak de ZIP uit en sleep de app naar Programma’s. Geef de app toegang tot het lokale netwerk als macOS daarom vraagt.
3. Verbind je Mac met hetzelfde netwerk als de CiC, vul het lokale IP-adres van de CiC in en klik op **Start meten**.

Laat je Mac wakker en de app open tijdens het meten. Je kunt later de historie bekijken of gegevens naar CSV exporteren.

<img width="1427" height="1402" alt="1 - Overzicht" src="https://github.com/user-attachments/assets/42fd9d52-e975-4106-a270-981ffb843901" />

## Controleer de download

Open Terminal en voer dit uit als de ZIP in Downloads staat.

```sh
shasum -a 256 ~/Downloads/Quatt.Hybride.Live.Feed.Monitor.zip
```

Vergelijk de uitkomst met [SHA256SUMS](SHA256SUMS). Gebruik het bestand alleen als de waarden overeenkomen. Deze controle bevestigt de bestandsinhoud, maar verifieert de identiteit van de uitgever niet.

## Broncode en onderhoud

De Swift-code staat in [Sources](Sources). Het dashboard, pictogram en de app-instellingen staan in [Resources](Resources). Zie [Zelf bouwen](BUILD.md) voor een lokale build.

LSV Consultancy onderhoudt deze app incidenteel. Er is geen vaste planning voor updates. [GPL versie 3](LICENSE).
