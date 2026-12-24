# Universal-app bouwen

Gebruik de [Universal-workflow](https://github.com/flighter123/LSV-Quatt-Live-Feed-Monitor/actions/workflows/macos.yml) als de Swift-bibliotheken op je Mac geen Intel ondersteunen. Log in op GitHub, open een geslaagde Universal-build en download onder **Artifacts** het pakket **Quatt-Universal**. Pak het buitenste archief uit.

## Lokaal bouwen

### Apple Silicon (M1, M2, M3, M4 en later)

Gebruik voor een lokale test zonder Intel-ondersteuning:

```sh
bash build.sh --arm64
```

Het script compileert uitsluitend arm64, ondertekent en valideert de app en schrijft `build/arm64/Quatt-Monitor-4.5.0-AppleSilicon.zip` met `SHA256SUMS`. Pak het ZIP-bestand uit en open de app. Je hebt hiervoor geen Intel Swift-bibliotheken of Rosetta nodig. Publicatie vindt niet plaats.

### Universal (voor uiteindelijke distributie)

Open Terminal in de projectmap op een Mac met Swift en een macOS SDK die zowel arm64 als x86_64 ondersteunen.

```sh
bash build.sh
```

Het script combineert de twee tijdelijke programma’s met lipo. Het ondertekent de app lokaal, pakt de ZIP ter controle weer uit en controleert de handtekening en beide architecturen. Ontbreekt een architectuur, dan stopt de build. Een eerdere geslaagde build blijft staan.

In `build/universal/` vind je voor deze versie `Quatt-Monitor-4.5.0-Universal.zip` en `SHA256SUMS`. Het versienummer komt uit Info.plist. Controleer het bestand met `(cd build/universal && shasum -a 256 -c SHA256SUMS)`.

### Registratie- en CSV-regressietest (lokaal op macOS)

```bash
xcrun swiftc -swift-version 5 Sources/Collector.swift Sources/FeedStore.swift Tests/Registration/main.swift -framework AppKit -lsqlite3 -o /tmp/quatt-registration-test
/tmp/quatt-registration-test
```

Deze test gebruikt een tijdelijke database, niet de echte meetdatabase.

### Hervatbare meetsessies testen (lokaal op macOS)

```bash
xcrun swiftc -swift-version 5 Sources/Collector.swift Sources/FeedStore.swift Sources/Continuation.swift Tests/Continuation/main.swift -framework AppKit -lsqlite3 -o /tmp/quatt-continuation-test
/tmp/quatt-continuation-test
```

Praktijktest: importeer een oude CSV, kies alleen analyseren en annuleer een tweede import; controleer dat er niets is gewijzigd. Importeer daarna dezelfde CSV, kies voortzetten, bevestig het juiste CiC-adres, neem enkele meetpunten op en stop. Controleer het meetgat en de afzonderlijke aantallen. Exporteer de volledige hervatte sessie en importeer de export opnieuw. Sluit/open de app, open de sessie ook via **Hervatte sessies**, en keer via **Hervatte sessie sluiten** terug naar de normale database. Test beide CSV-headers. Controleer dat de eerste nieuwe rij duur nul en geen compressorstart heeft.

## Voor publicatie

Test op beide processortypen de lokale CiC-verbinding, opslag, herstart en CSV-import en -export. De build gebruikt een ad-hocondertekening. Voor distributie met Developer ID onderteken je de app met hardened runtime en laat je Apple deze notariseren. Voeg het ticket toe met stapler en controleer met Gatekeeper. Maak daarna de definitieve Universal-ZIP en bereken de SHA-256 opnieuw. Werk de downloadlink en de versiegegevens bij.

