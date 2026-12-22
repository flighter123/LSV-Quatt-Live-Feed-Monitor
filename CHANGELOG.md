# Versies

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
