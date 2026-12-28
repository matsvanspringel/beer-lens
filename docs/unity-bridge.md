# Unity ↔ Flutter berichtenprotocol

De Flutter-kant staat in `lib/pages/ar_scan.dart`. Dit document beschrijft wat de Unity-scene moet doen.
Het patroon volgt workshop 3 van de cursus (handshake met `sessionId`), maar **alle Firestore-schrijfacties gebeuren in Flutter**: Unity heeft geen token of REST-code nodig.

## Afspraken

- Eén leeg GameObject in de root van de scene met de naam **`FlutterBridge`**, met daarop het controller-script (bv. `BeerLensBridge.cs`).
- Elke methode die Flutter aanroept is `public void Methode(string json)` en krijgt **`[Preserve]`** (anders kan code stripping ze verwijderen).
- Unity → Flutter: `SendToFlutter.Send(json)`. In de Editor: `Debug.Log(json)`.
- Alle berichten zijn JSON en bevatten `sessionId`. Negeer berichten met een andere `sessionId`.
- De **naam van elk image target = het document-id in `beers`** (bv. `duvel`, `westmalle_tripel`). Zie `scripts/seed-beers/beers.json`.
- Parse getallen met `CultureInfo.InvariantCulture`. JSON lezen/schrijven met Newtonsoft (`JObject`).

## Flutter → Unity

| Methode | Inhoud | Wat Unity doet |
|---|---|---|
| `RequestReady` | `sessionId` als ruwe string (geen JSON) | Bij nieuwe sessie: alles resetten. Antwoord met `ready`. Flutter herhaalt dit elke seconde tot het antwoord binnen is. |
| `ShowBeer` | `{ sessionId, beer: { id, name, brewery, style, abv, color, colorName, flavorProfile: { bitter, sweet, sour, fruity, malty, hoppy } }, isFavorite, tasted, latestRating }` | Pop-up vullen, 3D-smaakprofiel opbouwen (elke as 0–5), knoppen in juiste staat zetten. `latestRating` kan `null` zijn. |
| `BeerNotFound` | `{ sessionId, beerId }` | Melding "Onbekend bier" tonen. |
| `ActionResult` | `{ sessionId, action: "favorite"\|"rate"\|"tasted", beerId, ok, message, isFavorite?, rating? }` | Pas nu de UI aanpassen (hartje, sterren, vinkje). Bij `ok: false` de oude staat houden en `message` tonen. Kan ook ongevraagd komen (`action: "rate"`) nadat de gebruiker het notitieformulier heeft bewaard: zet dan de sterren op `rating` en het vinkje aan. |
| `ClearSession` | `sessionId` als ruwe string | Lopend werk stoppen en de kaart leegmaken. |

## Unity → Flutter

| `type` | Extra velden | Wanneer |
|---|---|---|
| `ready` | – | Antwoord op `RequestReady`. |
| `scanned` | `beerId` | Etiket herkend terwijl er geen pop-up open is. Gebruik `ObserverBehaviour.TargetName` als `beerId`. |
| `closed` | `beerId` | De gebruiker sluit de pop-up met het kruisje. Een etiket dat uit beeld gaat, wordt niet gemeld: de pop-up blijft staan. |
| `favorite` | `beerId`, `value` (bool) | Tik op het hartje: de gewenste nieuwe staat. |
| `rate` | `beerId`, `rating` (int 1–5) | Tik op een ster. Geen notitie: typen in AR is onhandig. |
| `tasted` | `beerId` | Tik op "Geproefd". |
| `note` | `beerId` | Tik op de knop "Notitie". Flutter opent het notitieformulier over de AR-view. |
| `error` | `message` | Iets misgegaan in Unity. |

Voorbeeld: `{"type":"scanned","sessionId":"1732960000000000","beerId":"duvel"}`

## Volgorde van één scan

1. Flutter → `RequestReady(sessionId)` (herhaald), Unity → `ready`.
2. Etiket herkend → Unity → `scanned { beerId }`.
3. Flutter leest Firestore (`beers/{beerId}`, favoriet, laatste proefnotitie) → `ShowBeer`.
4. Gebruiker tikt op het hartje → Unity → `favorite { beerId, value: true }`; tikken blokkeren tot het resultaat binnen is.
5. Flutter schrijft `users/{uid}/favorites/{beerId}` → `ActionResult { action: "favorite", ok: true, isFavorite: true }` en toont een snackbar.
6. Terug-knop → Flutter → `ClearSession(sessionId)`.

## Proefnotities binnen één scansessie

Een scansessie = één bezoek aan de scanpagina (één `sessionId`). Per bier maakt Flutter in een sessie hoogstens **één** proefnotitie aan:

- Eerste `rate` of `tasted` → nieuwe notitie in `users/{uid}/tastings`.
- Volgende `rate` in dezelfde sessie → alleen de score van die notitie wordt bijgewerkt (3 → 4 sterren geeft dus geen tweede notitie).
- `tasted` als er al een sessienotitie is → niets nieuws, gewoon `ok: true`.
- `note` → het formulier bewerkt de sessienotitie als die er is, anders maakt het een nieuwe aan (die vanaf dan de sessienotitie is).

Een nieuwe sessie (scanner opnieuw openen) begint een nieuwe notitie: zo kan je hetzelfde bier op een andere dag opnieuw loggen.
Flutter voert AR-acties één voor één uit, dus snelle tikken geven geen dubbele notities. Unity blokkeert tikken nog steeds tot het `ActionResult` binnen is.

## Unity-instellingen (uit de cursus)

Unity 6.3 LTS, Vuforia 11.4.4 (`https://github.com/mcloots/vuforia_package_11.4.4.git`), AR Foundation, `flutter_embed_unity_6000_0.unitypackage`.
Player Settings: IL2CPP, alleen ARM64, min API 29, target API automatic, Application Entry Point = Activity, alleen OpenGLES3, Export Project aan.
In `Assets/FlutterEmbed/Editor/ProjectExportChecker.cs` het stuk `!architectures.HasFlag(AndroidArchitecture.ARMv7) ||` verwijderen.
Exporteren met **Flutter Embed → Export project to Flutter app** naar `android/unityLibrary`. Daarna in `android/unityLibrary/proguard-unity.txt` de regel `-ignorewarnings` uitcommentariëren.
Tikken op 3D-knoppen: New Input System (`EnhancedTouch`) + `Physics.Raycast` vanuit de ARCamera, zoals in workshop 3.
