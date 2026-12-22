# Zelf bouwen op macOS

Gebruik een Mac met de Xcode Command Line Tools. Installeer deze zo nodig met `xcode-select --install`. Open Terminal in de hoofdmap van de repository en voer uit

```sh
./build.sh
```

Als de Swift-bibliotheken van de Command Line Tools geen x86_64 bevatten, bewaart de standaardopdracht alleen de Apple Silicon-versie in `build/apple-silicon/`. De foutdetails staan in `build/intel.log`. Eerdere ZIP-bestanden direct in `build/` blijven dan ongewijzigd. Met `bash build.sh arm64` sla je Intel bewust over.

Voor alle drie de versies kun je in [GitHub Actions](https://github.com/flighter123/LSV-Quatt-Live-Feed-Monitor/actions) de geslaagde macOS ZIP-run openen en onder Artifacts **Quatt-macOS** downloaden terwijl je bent ingelogd. De opdracht `bash build.sh all` vereist dat beide architecturen slagen.

Gebruik een macOS SDK met ondersteuning voor arm64 en x86_64. Het script compileert beide versies en combineert ze met lipo. In `build/` verschijnen voor versie 4.4 de volgende bestanden.

- `Quatt-Monitor-4.4-Apple-Silicon.zip` voor Apple Silicon
- `Quatt-Monitor-4.4-Intel.zip` voor Intel
- `Quatt-Monitor-4.4-Universal.zip` voor beide
- `SHA256SUMS` voor de drie archieven

De versie en het minimale systeem komen uit Info.plist. Iedere ZIP bevat dezelfde appnaam. Pak de varianten voor tests in aparte mappen uit. Het script controleert de architecturen, de lokale ad-hocondertekening en de ZIP-integriteit. Bestaande bestanden met dezelfde naam worden na de controles vervangen.

Controleer de archieven achteraf met `(cd build && shasum -a 256 -c SHA256SUMS)`. De controlesommen in de hoofdmap horen bij de bestaande GitHub-release.

## Controle voor publicatie

- Controleer de versie en het buildnummer in `Resources/Info.plist`. Test de app met een lokale CiC en controleer opslag, herstart en CSV-export en -import.
- Controleer de architectuur met `file` op `Contents/MacOS/QuattFeed` in de app. Vermeld de geteste macOS-versies afzonderlijk van het technische minimum.
- Onderteken de distributieversie met Developer ID Application en hardened runtime. Laat Apple de app via notarytool controleren en voeg het ticket met stapler toe. Controleer daarna met Gatekeeper op een andere Mac.
- Maak de definitieve ZIP, bereken de SHA-256 met `shasum -a 256` en werk SHA256SUMS, de downloadlink en CHANGELOG.md bij. Gebruik voor nieuwe releases een tag die bij de appversie past en bewaar oudere downloads.
