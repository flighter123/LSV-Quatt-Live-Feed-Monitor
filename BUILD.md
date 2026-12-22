# Zelf bouwen op macOS

Gebruik een Mac met de Xcode Command Line Tools. Installeer deze zo nodig met `xcode-select --install`. Open Terminal in de hoofdmap van de repository en voer uit

```sh
./build.sh
```

Het script maakt een nieuwe map onder `build/` en toont aan het einde het pad naar de app. Het gebruikt de architectuur van je Terminal-sessie. Gebruik op Apple Silicon een native Terminal zonder Rosetta. Het script maakt een lokale ad-hocondertekening. Deze is alleen bedoeld voor eigen gebruik.

## Controle voor publicatie

- Controleer de versie en het buildnummer in `Resources/Info.plist`. Test de app met een lokale CiC en controleer opslag, herstart en CSV-export en -import.
- Controleer de architectuur met `file` op `Contents/MacOS/QuattFeed` in de app. Vermeld de geteste macOS-versies afzonderlijk van het technische minimum.
- Onderteken de distributieversie met Developer ID Application en hardened runtime. Laat Apple de app via notarytool controleren en voeg het ticket met stapler toe. Controleer daarna met Gatekeeper op een andere Mac.
- Maak de definitieve ZIP, bereken de SHA-256 met `shasum -a 256` en werk SHA256SUMS, de downloadlink en CHANGELOG.md bij. Gebruik voor nieuwe releases een tag die bij de appversie past en bewaar oudere downloads.
