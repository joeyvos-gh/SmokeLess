# SmokeLess (iOS)

Nederlandstalige native SwiftUI-app om dagelijkse sigarettenconsumptie stapsgewijs te verminderen. Alle gegevens worden lokaal bewaard in `UserDefaults`; er zijn geen accounts of netwerkverzoeken.

## Project openen

1. Open `SmokeLess.xcodeproj` in Xcode 15 of nieuwer.
2. Selecteer de `SmokeLess`-scheme en een iPhone-simulator of aangesloten iPhone.
3. Build en run. Deployment target: iOS 15.0.

Bundle identifier: `nl.smokeless.app` (pas deze aan als je een eigen identifier wilt gebruiken).

## Unsigned IPA via GitHub Actions

1. Maak een GitHub-repository en upload/push de volledige inhoud van deze map.
2. Push naar `main`/`master`, of open **Actions → Build SmokeLess unsigned IPA → Run workflow**.
3. Na een geslaagde run download je het artifact **SmokeLess-unsigned-IPA**.
4. Het artifact bevat `SmokeLess-unsigned.ipa` en `build.log`.

De workflow bouwt op een macOS-runner met `CODE_SIGNING_ALLOWED=NO` en verpakt de `.app` als `Payload/SmokeLess.app`. De IPA is bewust niet ondertekend: installeren op een gewone iPhone vereist later nog een passende signing-/sideloadmethode. De workflow gebruikt geen Apple Developer-certificaten of secrets.

## Functies

- Onboarding met startaantal, wektijd, bedtijd, einddoel en tempo.
- Fasenplan met instelbare reductiestappen; een fase schuift pas door na de minimale fasetijd én wanneer minstens vijf van de laatste zeven dagen in die fase binnen de daglimiet vallen. Een gemiste dag versnelt het schema niet. Fase vasthouden en pauzeren zijn beschikbaar.
- Rookvrije dagen kunnen expliciet worden bevestigd; niet-geregistreerde dagen worden niet automatisch als nul geïnterpreteerd.
- Rookmomenten worden op basis van resterende wakkere tijd en resterende daglimiet verdeeld. Overslaan vermindert het aantal geplande momenten; uitstellen verschuift het volgende moment en de daaropvolgende herinneringen.
- Lokale meldingen, maximaal 64 geplande rookmomenten per synchronisatie (onder de iOS-limiet van 64), zonder meldingen tijdens de ingestelde slaaptijd.
- Dashboard, registratie/ongedaan maken, geschiedenis, eenvoudige eigen grafiek en instellingen.
- Light/dark mode via de systeeminstelling.

## Belangrijke technische noot

Dit project is gegenereerd zonder een macOS/Xcode-buildomgeving in deze sessie. De projectbestanden en GitHub Actions-workflow zijn klaargezet, maar de daadwerkelijke Xcode-build moet door GitHub Actions of Xcode op macOS worden uitgevoerd. Controleer de buildlog na de eerste Actions-run.


## GitHub Actions

Workflowbestand: `.github/workflows/build-unsigned-ipa.yml`.

De workflow draait op `macos-15`, bouwt de `SmokeLess`-scheme met signing uitgeschakeld en verpakt het resultaat als een standaard IPA-structuur (`Payload/SmokeLess.app`). Het Actions-artifact bevat de IPA en de volledige `xcodebuild`-log.

Let op: een unsigned IPA is een bouwartefact, geen direct installeerbare App Store-app. Voor installatie op een iPhone is een passende ondertekenings-/sideloadmethode nodig.
