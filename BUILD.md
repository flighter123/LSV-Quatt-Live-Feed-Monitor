# Universal-app bouwen

Gebruik de [Universal-workflow](https://github.com/flighter123/LSV-Quatt-Live-Feed-Monitor/actions/workflows/macos.yml) als de Swift-bibliotheken op je Mac geen Intel ondersteunen. Log in op GitHub, open een geslaagde Universal-build en download onder **Artifacts** het pakket **Quatt-Universal**. Pak het buitenste archief uit.

## Lokaal bouwen

Open Terminal in de projectmap op een Mac met Swift en een macOS SDK die zowel arm64 als x86_64 ondersteunen.

```sh
bash build.sh
```

Het script combineert de twee tijdelijke programma’s met lipo. Het ondertekent de app lokaal, pakt de ZIP ter controle weer uit en controleert de handtekening en beide architecturen. Ontbreekt een architectuur, dan stopt de build. Een eerdere geslaagde build blijft staan.

In `build/universal/` vind je alleen `Quatt-Monitor-4.4.1-Universal.zip` en `SHA256SUMS`. Het versienummer komt uit Info.plist. Controleer het bestand met `(cd build/universal && shasum -a 256 -c SHA256SUMS)`.

## Voor publicatie

Test op beide processortypen de lokale CiC-verbinding, opslag, herstart en CSV-import en -export. De build gebruikt een ad-hocondertekening. Voor distributie met Developer ID onderteken je de app met hardened runtime en laat je Apple deze notariseren. Voeg het ticket toe met stapler en controleer met Gatekeeper. Maak daarna de definitieve Universal-ZIP en bereken de SHA-256 opnieuw. Werk de downloadlink en de versiegegevens bij.
