# BeerLens

Scan het etiket van een bier en krijg een AR-ervaring met alle info: brouwerij, stijl, alcoholpercentage en een 3D-weergave van het smaakprofiel. Bewaar favorieten en houd een proeflogboek bij.

Flutter (UI, Firebase) + Unity/Vuforia (image tracking), ingebed met `flutter_embed_unity`.

## Versies (volgens de cursus)

| Tool | Versie |
|---|---|
| Flutter | 3.44.0 |
| Unity | 6.3 LTS (6000.3.x) |
| Vuforia Engine | 11.4.4 |
| flutter_embed_unity | 2.0.0 |
| Android | minSdk 29, compileSdk/targetSdk 36, NDK 28.2.13676358 |

## Structuur

```
lib/
  models/        Beer, FlavorProfile, Tasting, UserStats
  repositories/  BeerRepository, FavoriteRepository, TastingRepository (Firestore)
  services/      AuthService (Firebase Authentication)
  pages/         login, bierlijst, detail, scan + AR, favorieten, logboek + formulier, profiel
  widgets/       BeerTile, FlavorBars, RatingStars
docs/unity-setup.md    stappenplan Unity/Vuforia-project + export naar Flutter
docs/unity-bridge.md   berichtenprotocol tussen Flutter en Unity
firestore.rules        security rules (deploy: firebase deploy --only firestore)
scripts/seed-beers/    dataset met 10 bieren + seed-script
unity/                 (komt nog) Unity-project met de Vuforia-scene
```

## Firestore

```
beers/{beerId}                       naam, brouwerij, stijl, abv, kleur, beschrijving, flavorProfile (0-5)
users/{uid}/favorites/{beerId}       createdAt
users/{uid}/tastings/{id}            beerId, beerName, beerStyle, rating (1-5 of null), note, tastedAt
```

`beerId` = naam van het Vuforia image target.

## Starten

```powershell
flutter pub get
flutter run
```

Zonder Unity-export bouwt de app gewoon; de scanner werkt pas na de export naar `android/unityLibrary` (zie `docs/unity-bridge.md`). AR werkt alleen op een fysiek Android-toestel.
