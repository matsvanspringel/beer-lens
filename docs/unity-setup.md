# Unity opzetten voor BeerLens

Stappenplan om het Unity/Vuforia-deel van BeerLens te bouwen en in de Flutter-app te krijgen.
Het volgt de cursus ([Vuforia → Flutter integration](https://itf-mobiledevelopment.netlify.app/vuforia/flutter-integration) en workshop 3) en het berichtenprotocol in [unity-bridge.md](unity-bridge.md).

De Flutter-kant is al klaar: `lib/pages/ar_scan.dart`, Gradle, `MainActivity`, het manifest (Impeller uit, camera- en internetpermissie). Je hoeft in Flutter niets te veranderen. Je moet alleen de Unity-export in `android/unityLibrary` zetten.

**Werk in deze volgorde.** Test elke fase voor je verder gaat. Fouten zijn veel makkelijker te vinden in een kleine stap dan na de volledige export.

| Fase | Resultaat | Ongeveer |
|---|---|---|
| A. Voorbereiding | Unity, account, gsm klaar | 30 min |
| B. Unity-project | Leeg project met de juiste packages | 30 min |
| C. Image targets | Database met de etiketten | 45 min |
| D. Scene en scripts | Werkt in de Editor met de webcam | 2 u |
| E. Standalone Android-test | Tracking werkt op je gsm | 30 min |
| F. Export naar Flutter | Scanner werkt in de BeerLens-app | 45 min |

---

## A. Voorbereiding

### A1. Unity Editor
- Gebruik **Unity 6.3 LTS** (6000.3.x). Op deze pc staan `6000.3.23f1` en `6000.3.24f1`.
  - **Spreek met je teamgenoot één exacte versie af.** Het team moet dezelfde patch gebruiken, anders upgradet Unity het project bij elke clone.
- **Gebruik niet** `6000.0.42f1`: daar ontbreekt Android Build Support. Gebruik ook geen 6000.4: de embed-plugin ondersteunt dat niet.
- Controleer in Unity Hub → *Installs* → tandwiel bij de versie → *Add modules* dat deze modules aangevinkt staan:
  - Android Build Support
  - OpenJDK
  - Android SDK & NDK Tools

### A2. Git
Unity haalt Vuforia op via een git-URL. Daarvoor moet `git` in je PATH staan. Test dat in PowerShell:

```powershell
git --version
```

### A3. Vuforia-account en license key
1. Registreer op https://developer.vuforia.com met je Thomas More-mail.
2. Ga naar *Plan & Licenses* → *Generate Basic License*. Geef als naam `BeerLens`.
3. Open de license en kopieer de **License Key**. Die heb je nodig in stap B4.

### A4. Android-gsm
- Je hebt een fysiek toestel nodig met Android 10 of nieuwer en een ARM64-processor. AR werkt **niet** in een emulator.
- Zet Developer options aan: tik 7 keer op *Build number*. Zet daarna *USB debugging* aan.
- Verbind de gsm met een datakabel en aanvaard *Allow USB debugging*. Controleer of hij gevonden wordt:

```powershell
flutter devices
```

### A5. Firebase klaar
De app moet zonder AR al werken: je kan inloggen en de bierlijst toont de 10 bieren. Zo niet, doe dan eerst:
- Firebase console → Authentication → *Email/Password* aanzetten.
- De bieren seeden met `scripts/seed-beers` (zie de README in die map).

**De ids van de bieren zijn straks de namen van de image targets:**

| Bier | id = naam van het image target |
|---|---|
| Duvel | `duvel` |
| Westmalle Tripel | `westmalle_tripel` |
| Chimay Blauw | `chimay_blauw` |
| Orval | `orval` |
| Rochefort 10 | `rochefort_10` |
| La Chouffe | `la_chouffe` |
| Leffe Blond | `leffe_blond` |
| Pauwel Kwak | `kwak` |
| Brugse Zot Blond | `brugse_zot` |
| Tripel Karmeliet | `tripel_karmeliet` |

---

## B. Unity-project aanmaken

### B1. Nieuw project
1. Ga naar Unity Hub → *New project*.
2. Kies de Editor-versie uit A1 en het template **Universal 3D** (URP). Dat is nodig voor flutter_embed_unity.
3. Geef deze waarden in:
   - Project name: `BeerLensAR`
   - Location: `...\flutter\beer-lens\unity`

   Het project komt dan in `beer-lens/unity/BeerLensAR`, in dezelfde repository als de Flutter-app.
4. Vink *Connect to Unity Cloud* en *Use Unity Version Control* uit. Wij gebruiken GitHub.
5. Klik op *Create project*.

De `.gitignore` in de root sluit `Library/`, `Temp/`, `Logs/`, `UserSettings/`, builds en `*.csproj` onder `unity/` al uit.

### B2. Packages installeren
Open *Window → Package Management → Package Manager*.

1. **AR Foundation:** Unity Registry → zoek "AR Foundation" → *Install*. De cursus installeert dit ook; het levert onder meer de `xrmanifest.androidlib` die Gradle verwacht.
2. **Vuforia Engine 11.4.4:** klik op **+** → *Install package from git URL...* en geef deze URL in:
   ```
   https://github.com/mcloots/vuforia_package_11.4.4.git
   ```
   Vraagt Unity "Update project?", antwoord dan *Yes*.
3. **Newtonsoft JSON:** klik op **+** → *Install package by name...* → `com.unity.nuget.newtonsoft-json`.
4. **Input System:** dat zit normaal al in Universal 3D; controleer het in *In Project*. Zo niet: Unity Registry → "Input System" → *Install*.
5. Commit later `Packages/manifest.json` en `Packages/packages-lock.json`. Zo herstelt Unity bij je teamgenoot dezelfde packages. **Commit nooit** een `com.ptc.vuforia.engine-11.4.4.tgz`.

### B3. Platform naar Android
1. Ga naar *File → Build Profiles* → **Android** → *Switch Platform*.
2. Ga naar *Edit → Project Settings → Player → Android-tab → Other Settings*.
3. Zet bij **Configuration**:
   - Scripting Backend: **IL2CPP**
   - Target Architectures: **alleen ARM64** (vink ARMv7 uit)
   - Active Input Handling: **Input System Package (New)**. Zie je *Both*, dan mag dat ook. Laat Unity herstarten als het daarom vraagt.
4. Zet bij **Identification**:
   - Minimum API Level: **Android 10.0 (API level 29)**
   - Target API Level: **Automatic (highest installed)**
   - Package Name: `be.thomasmore.beerlens.ar`. Die naam dient alleen voor de standalone test; bij de export geldt de package-naam van de Flutter-app.
5. Zet onder **Application Entry Point** alleen **Activity** aan (geen GameActivity).
6. Zet bij **Rendering**:
   - *Auto Graphics API* **uit**.
   - Laat in de lijst **alleen OpenGLES3** staan. Verwijder Vulkan met de **–** knop.

### B4. Vuforia license key
1. Kies *GameObject → Vuforia Engine → AR Camera*. Aanvaard de Vuforia-voorwaarden. Verwijder daarna **Main Camera**.
2. Selecteer ARCamera en klik in de Inspector op *Open Vuforia Engine Configuration*. Dat kan ook met Ctrl+Shift+V.
3. Plak de key uit A3 in **App License Key**.

> De key komt in `Assets/Resources/VuforiaConfiguration.asset`. Dat bestand gaat mee in git. Het is een gratis Basic-key, dus dat kan, maar houd de repository privé.

### B5. Scene
1. Hernoem `Assets/Scenes/SampleScene` naar **`BeerScan`**.
2. In de hiërarchie hoort alleen dit te staan:
   - `ARCamera`
   - `Directional Light`
   - `Global Volume`

   Verwijder de andere voorbeeldobjecten.
3. Open *Build Profiles → Scene List*. Daar moet **alleen `BeerScan`** staan, aangevinkt en als eerste.

**Test:** druk op Play. Je webcambeeld verschijnt in de Game-view. Bovenaan staat geen license-foutmelding.

---

## C. Image targets (de etiketten)

### C1. Foto's van de etiketten
Maak per bier een foto van het **etiket**:
- Recht van voren, goed verlicht, zonder schittering.
- Bijgesneden tot alleen het etiket.
- Gebruik bv. Office Lens of de scanfunctie van je gsm-camera.

Eisen van Vuforia:
- JPG of PNG, RGB of grijswaarden, geen transparantie.
- Minstens 320 px breed, kleiner dan 2,25 MB.
- Veel detail en contrast, geen herhalende patronen.

> **Flessen zijn rond.** Een image target werkt het best als het etiket vrij plat in beeld is. Om te ontwikkelen kan je het etiket **afdrukken** of op een tweede scherm tonen. Op een echte fles: houd de camera recht voor het midden van het etiket. Werkt dat slecht, dan zijn *Cylinder Targets* een alternatief (workshop 3-1), maar het projectidee gebruikt image targets.

### C2. Database in de Target Manager
1. Ga naar https://developer.vuforia.com → *Target Manager* → **Generate Database**.
   - Name: `BeerLens`
   - Type: **Device**
2. Open de database en klik per bier op **Add Target**:
   - Type: **Image**
   - File: de foto van het etiket
   - Width: de **echte breedte van de geüploade afbeelding in meter**. Is de foto bijgesneden, dan is dat de breedte van het bijgesneden stuk, niet van het hele etiket. Meet ze met een lat op de fles of op je afdruk: 8 cm wordt `0.08`.
     - Geef **alle targets dezelfde width**. Kies één waarde die het dichtst bij de echte maten ligt, bv. `0.08` als de etiketten tussen 7 en 9 cm breed zijn. Er is maar één AR-inhoud, en die moet op elk bier even groot uitkomen. De maten in D4 gaan uit van `0.08`.
     - In de cursus staat dat je `5` kan nemen. **Doe dat hier niet:** Vuforia combineert de camera met de bewegingssensoren en rekent in echte meters. Met `5` denkt het dat het etiket 5 meter breed is. *BeerLens → Bouw scene* zet zulke waarden automatisch om naar `0.08` in `Beerlens.xml` (de verhouding blijft gelijk).
     - Gebruik een **foto van het etiket dat nu op de fles zit**, minstens 500 pixels breed. Een oud ontwerp van internet wordt traag en onstabiel herkend.
   - Name: **exact het id uit de tabel in A5**, bv. `westmalle_tripel`. Kleine letters en underscores. Een typfout = "Onbekend etiket" in de app.
3. Herlaad de pagina tot de status **Active** is. Kijk naar de **sterren**: mik op 4 of 5, 3 is het minimum.
   - Met *Show Features* zie je de gele herkenningspunten.
   - Bij een lage score: snijd lege randen weg of maak een betere foto.
4. Klik op **Download Database** → kies **Unity Editor** → *Download*. Je krijgt `BeerLens.unitypackage`.
5. Dubbelklik dat bestand terwijl het Unity-project open is → *Import*. De database komt in `Assets/StreamingAssets/Vuforia/`.

Een etiket toevoegen of vervangen? Dan download en importeer je de database opnieuw. De targets in de scene blijven gekoppeld zolang de namen gelijk blijven.

---

## D. Scene en scripts

### D1. Flutter Embed in Unity
1. Download **`flutter_embed_unity_6000_0.unitypackage`** (± 95 KB) van release **v2.0.0**. Die versie hoort bij `flutter_embed_unity: 2.0.0` in `pubspec.yaml`. Neem dus niet de nieuwste 2.2.x.
   - Rechtstreekse link: https://github.com/learntoflutter/flutter_embed_unity/releases/download/v2.0.0/flutter_embed_unity_6000_0.unitypackage
   - Of via de releases-pagina: https://github.com/learntoflutter/flutter_embed_unity/releases → **v2.0.0** → *Assets*. Kies het bestand **`_6000_0`**, niet `_2022_3`. Die naam is correct voor Unity 6.3.
2. Dubbelklik het bestand terwijl je Unity-project open is. Je kan het ook importeren via *Assets → Import Package → Custom Package...*. Laat in het importvenster alles aangevinkt en klik op *Import*. De map `FlutterEmbed` is verplicht. De map `Example` mag je uitvinken.
3. Als het menu **Flutter Embed** in de menubalk verschijnt, is de installatie klaar.
4. **ARMv7-patch uit de cursus:** de plugin weigert te exporteren als ARMv7 niet aanstaat. Vuforia 11.4.4 ondersteunt alleen ARM64, dus die controle moet weg.
   1. Ga in het Project-venster naar `Assets/FlutterEmbed/Editor/` en dubbelklik **`ProjectExportChecker.cs`**. Het opent in VS Code.
   2. Zoek met Ctrl+F naar `ARMv7`. Rond regel 65 staat:
      ```csharp
      if (!architectures.HasFlag(AndroidArchitecture.ARMv7) || !architectures.HasFlag(AndroidArchitecture.ARM64))
      ```
   3. Verwijder exact het stuk `!architectures.HasFlag(AndroidArchitecture.ARMv7) || `, zodat er dit overblijft:
      ```csharp
      if (!architectures.HasFlag(AndroidArchitecture.ARM64))
      ```
   4. Bewaar met Ctrl+S en ga terug naar Unity. Na het compileren mag de Console geen rode fouten tonen. De foutmelding eronder spreekt nog over "ARMv7 and ARM64". Die tekst mag blijven staan.

> **Snelle weg: D2 tot en met D5 zijn al gebeurd.** De vijf scripts staan in `Assets/Scripts`, en het menu
> ***BeerLens → Bouw scene*** (`Assets/Editor/BeerLensSceneBuilder.cs`) maakt alle image targets uit de
> Vuforia-database, `FlutterBridge` en `BeerContent` aan en koppelt de velden. Ga meteen naar **D6**.
>
> Gebruik het menu opnieuw als je de Vuforia-database wijzigt (bv. een extra bier). Let op: het **vervangt** de
> targets, `FlutterBridge` en `BeerContent`, dus handmatige aanpassingen daaraan gaan verloren. Pas maten en posities
> daarom aan in de bouwer. De maten daar wijken wat af van D4. D2 tot en met D5 blijven staan als uitleg.

### D2. De vijf scripts
Maak de map `Assets/Scripts` met de vijf scripts hieronder. Wat doen ze?

| Script | Hangt aan | Taak |
|---|---|---|
| `BeerLensBridge.cs` | `FlutterBridge` | Berichten van en naar Flutter, info tonen, knoppen bedienen, tikken detecteren |
| `BeerTarget.cs` | elk ImageTarget | Meldt aan de bridge wanneer het etiket gevonden of verloren is |
| `FlavorChart.cs` | `FlavorChart` | Zes 3D-staven die meegroeien met het smaakprofiel |
| `ScreenCard.cs` | `BeerContent` | Zet de info als pop-up vast voor de camera |
| `ArButton.cs` | elke 3D-knop | Zegt welke knop het is (favoriet, ster 1–5, geproefd, notitie) |

#### `Assets/Scripts/BeerTarget.cs`

```csharp
using UnityEngine;
using Vuforia;

/// Op elk ImageTarget, in plaats van DefaultObserverEventHandler.
/// De naam van het target (= beer-id in Firestore) gaat naar de bridge.
[RequireComponent(typeof(ObserverBehaviour))]
public class BeerTarget : MonoBehaviour
{
    [SerializeField] BeerLensBridge bridge;

    ObserverBehaviour observer;

    public string BeerId => observer.TargetName;

    public bool IsTracked => observer.TargetStatus.Status == Status.TRACKED;

    void Awake()
    {
        observer = GetComponent<ObserverBehaviour>();
        if (bridge == null) bridge = FindFirstObjectByType<BeerLensBridge>();
    }

    void OnEnable() => observer.OnTargetStatusChanged += OnStatusChanged;
    void OnDisable() => observer.OnTargetStatusChanged -= OnStatusChanged;

    void OnStatusChanged(ObserverBehaviour behaviour, TargetStatus status)
    {
        // Alleen TRACKED telt als gezien: bij EXTENDED_TRACKED is het etiket uit
        // beeld en schat Vuforia enkel nog waar het was.
        if (status.Status == Status.TRACKED) bridge.TargetFound(this);
        else bridge.TargetLost(this);
    }
}
```

#### `Assets/Scripts/ArButton.cs`

```csharp
using UnityEngine;

public enum ArButtonKind { Favorite, Star, Tasted, Note, Close }

/// Een 3D-knop in AR. Heeft een Collider nodig (BoxCollider).
public class ArButton : MonoBehaviour
{
    public ArButtonKind kind;
    [Tooltip("Alleen voor sterren: 1 tot 5")]
    public int value;
    [Tooltip("Renderer die van kleur verandert (leeg = eigen Renderer)")]
    [SerializeField] Renderer colorTarget;

    public void SetColor(Color color)
    {
        var r = colorTarget != null ? colorTarget : GetComponent<Renderer>();
        if (r != null) r.material.color = color;
    }
}
```

#### `Assets/Scripts/FlavorChart.cs`

```csharp
using Newtonsoft.Json.Linq;
using TMPro;
using UnityEngine;

/// 3D-smaakprofiel: zes staven die naast elkaar omhoog groeien.
/// Volgorde = FlavorProfile.axes in Flutter.
public class FlavorChart : MonoBehaviour
{
    public static readonly string[] Axes =
        { "bitter", "sweet", "sour", "fruity", "malty", "hoppy" };

    [Tooltip("6 kubussen, in de volgorde van Axes")]
    [SerializeField] Transform[] bars = new Transform[6];
    [Tooltip("6 teksten met de waarde (optioneel)")]
    [SerializeField] TMP_Text[] valueLabels = new TMP_Text[6];
    [Tooltip("Hoogte van een staaf met waarde 5")]
    [SerializeField] float maxHeight = 0.036f;
    [SerializeField] float growSpeed = 6f;

    readonly float[] targetHeights = new float[6];
    const float MinHeight = 0.002f;
    const float BaseZ = -0.007f;

    /// [restart]: laat de staven opnieuw vanaf nul groeien (nieuw bier).
    public void Show(JObject profile, Color color, bool restart)
    {
        for (int i = 0; i < Axes.Length; i++)
        {
            int value = Mathf.Clamp((int?)profile?[Axes[i]] ?? 0, 0, 5);
            targetHeights[i] = Mathf.Max(MinHeight, maxHeight * value / 5f);
            if (valueLabels[i] != null) valueLabels[i].text = value.ToString();
            var r = bars[i].GetComponent<Renderer>();
            if (r != null) r.material.color = color;
            if (restart) SetHeight(bars[i], MinHeight);
        }
    }

    void Update()
    {
        for (int i = 0; i < bars.Length; i++)
        {
            if (bars[i] == null) continue;
            float h = Mathf.Lerp(bars[i].localScale.z, targetHeights[i],
                                 Time.deltaTime * growSpeed);
            SetHeight(bars[i], h);
        }
    }

    // De staaf groeit naar boven (z), vanaf de onderrand van de grafiek.
    static void SetHeight(Transform bar, float h)
    {
        var s = bar.localScale;
        bar.localScale = new Vector3(s.x, s.y, h);
        var p = bar.localPosition;
        bar.localPosition = new Vector3(p.x, p.y, BaseZ + h / 2f);
    }
}
```

#### `Assets/Scripts/ScreenCard.cs`

```csharp
using UnityEngine;

/// Hangt aan BeerContent. Zet de info als pop-up vast voor de camera, zodat ze
/// stil op het scherm staat, los van de beweging van de fles of de gsm.
/// BeerContent moet een kind van de ARCamera zijn (de scenebouwer doet dat).
public class ScreenCard : MonoBehaviour
{
    [SerializeField] Camera arCamera;
    [Tooltip("Afstand tot de camera, in meter")]
    [SerializeField] float distance = 0.3f;
    [Tooltip("Breedte en hoogte van de kaart, in meter")]
    [SerializeField] Vector2 size = new(0.116f, 0.154f);
    [Tooltip("Deel van het camerabeeld dat de kaart hoogstens vult")]
    [SerializeField, Range(0.3f, 1f)] float fill = 0.92f;

    void OnEnable()
    {
        transform.localPosition = new Vector3(0, 0, distance);
        // De inhoud ligt in het XZ-vlak: y wijst naar de kijker, z is boven.
        transform.localRotation = Quaternion.LookRotation(Vector3.up, Vector3.back);
        Fit();
    }

    // Vuforia past het camerabeeld aan bij het starten en bij draaien.
    void LateUpdate() => Fit();

    void Fit()
    {
        var projection = arCamera.projectionMatrix;
        float viewWidth = 2f * distance / projection.m00;
        float viewHeight = 2f * distance / projection.m11;
        transform.localScale = Vector3.one *
            (fill * Mathf.Min(viewWidth / size.x, viewHeight / size.y));
    }
}
```

#### `Assets/Scripts/BeerLensBridge.cs`

```csharp
using System.Globalization;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using TMPro;
using UnityEngine;
using UnityEngine.InputSystem;
using UnityEngine.InputSystem.EnhancedTouch;
using UnityEngine.Scripting;
using Touch = UnityEngine.InputSystem.EnhancedTouch.Touch;

/// Hangt aan het GameObject "FlutterBridge" (exact die naam: Flutter roept
/// sendToUnity('FlutterBridge', methode, json) aan). Protocol: docs/unity-bridge.md
[Preserve]
public class BeerLensBridge : MonoBehaviour
{
    [Header("Scene")]
    [SerializeField] Camera arCamera;
    [Tooltip("BeerContent: de pop-up met de info")]
    [SerializeField] GameObject content;
    [Tooltip("Zo lang moet een weggeklikt etiket uit beeld zijn voor het opnieuw opent")]
    [SerializeField] float reopenSeconds = 2f;
    [SerializeField] FlavorChart flavorChart;

    [Header("Teksten")]
    [SerializeField] TMP_Text nameLabel;
    [SerializeField] TMP_Text breweryLabel;
    [SerializeField] TMP_Text detailsLabel;
    [SerializeField] TMP_Text statusLabel;

    [Header("Knoppen")]
    [SerializeField] ArButton favoriteButton;
    [SerializeField] ArButton tastedButton;
    [SerializeField] ArButton noteButton;
    [SerializeField] ArButton closeButton;
    [SerializeField] ArButton[] starButtons = new ArButton[5];

    [Header("Kleuren")]
    [SerializeField] Color offColor = new(0.85f, 0.85f, 0.85f);
    [SerializeField] Color onColor = new(0.85f, 0.64f, 0.25f);
    [SerializeField] Color favoriteColor = new(0.90f, 0.20f, 0.25f);

    [Header("Editor-test zonder Flutter")]
    [SerializeField] bool simulateFlutterInEditor = true;

    string sessionId = "";
    BeerTarget visibleTarget; // etiket dat nu in beeld is
    string cardBeerId;        // bier van de open pop-up (null = dicht)
    string shownBeerId;       // zelfde bier, maar pas als de gegevens er zijn
    string dismissedBeerId;   // net weggeklikt: niet meteen opnieuw openen
    float dismissedLostAt = -1f; // -1 = dat etiket is nog in beeld
    bool isFavorite, tasted, busy;
    int rating;
    float busySince;

    void Awake()
    {
        content.SetActive(false);
        UpdateButtons();
    }

    void OnEnable() => EnhancedTouchSupport.Enable();
    void OnDisable() => EnhancedTouchSupport.Disable();

    // ---------- Unity -> Flutter ----------

    void Emit(string type, JObject extra = null)
    {
        var json = new JObject { ["type"] = type, ["sessionId"] = sessionId };
        if (extra != null) json.Merge(extra);
        string text = json.ToString(Formatting.None);
#if UNITY_EDITOR
        Debug.Log("Naar Flutter: " + text);
        if (simulateFlutterInEditor) SimulateFlutter(type, json);
#else
        SendToFlutter.Send(text);
#endif
    }

    // ---------- Flutter -> Unity (namen = sendToUnity-methodes) ----------

    [Preserve]
    public void RequestReady(string newSessionId)
    {
        if (newSessionId != sessionId)
        {
            ResetExperience();
            sessionId = newSessionId;
        }
        Emit("ready");
        // Hangt er al een etiket in beeld? Meteen melden aan de nieuwe sessie.
        if (cardBeerId != null)
            Emit("scanned", new JObject { ["beerId"] = cardBeerId });
        else if (visibleTarget != null && visibleTarget.IsTracked)
            OpenCard(visibleTarget.BeerId);
    }

    [Preserve]
    public void ShowBeer(string json)
    {
        var data = JObject.Parse(json);
        if ((string)data["sessionId"] != sessionId) return;
        var beer = data["beer"] as JObject;
        string id = (string)beer?["id"];
        if (id == null || cardBeerId != id) return;

        bool isNewBeer = shownBeerId != id;
        shownBeerId = id;
        nameLabel.text = (string)beer["name"];
        breweryLabel.text = (string)beer["brewery"];
        float abv = (float?)beer["abv"] ?? 0f;
        string abvText = abv.ToString("0.0", CultureInfo.InvariantCulture).Replace('.', ',');
        detailsLabel.text = $"{(string)beer["style"]} · {abvText}%";

        if (!ColorUtility.TryParseHtmlString((string)beer["color"] ?? "", out Color color))
            color = onColor;
        flavorChart.gameObject.SetActive(true);
        flavorChart.Show(beer["flavorProfile"] as JObject, color, isNewBeer);

        isFavorite = (bool?)data["isFavorite"] ?? false;
        tasted = (bool?)data["tasted"] ?? false;
        rating = (int?)data["latestRating"] ?? 0;
        busy = false;
        statusLabel.text = "Tik op een knop";
        UpdateButtons();
    }

    [Preserve]
    public void BeerNotFound(string json)
    {
        var data = JObject.Parse(json);
        if ((string)data["sessionId"] != sessionId) return;
        if (cardBeerId == null || (string)data["beerId"] != cardBeerId) return;
        shownBeerId = null;
        nameLabel.text = "Onbekend bier";
        breweryLabel.text = "";
        detailsLabel.text = (string)data["beerId"] ?? "";
        statusLabel.text = "Dit etiket staat niet in de database";
        flavorChart.gameObject.SetActive(false);
        UpdateButtons();
    }

    [Preserve]
    public void ActionResult(string json)
    {
        var data = JObject.Parse(json);
        if ((string)data["sessionId"] != sessionId) return;
        if ((string)data["beerId"] != shownBeerId) return;
        busy = false;
        statusLabel.text = (string)data["message"] ?? "";
        if ((bool?)data["ok"] != true) return; // oude staat houden

        switch ((string)data["action"])
        {
            case "favorite":
                isFavorite = (bool?)data["isFavorite"] ?? isFavorite;
                break;
            case "rate":
                rating = (int?)data["rating"] ?? rating;
                tasted = true;
                break;
            case "tasted":
                tasted = true;
                break;
        }
        UpdateButtons();
    }

    [Preserve]
    public void ClearSession(string expectedSessionId)
    {
        if (expectedSessionId != sessionId) return;
        ResetExperience();
        sessionId = "";
    }

    // ---------- Tracking (vanuit BeerTarget) ----------

    public void TargetFound(BeerTarget target)
    {
        visibleTarget = target;
        if (cardBeerId != null) return; // de open pop-up blijft staan

        if (target.BeerId == dismissedBeerId)
        {
            bool wasAway = dismissedLostAt >= 0f
                        && Time.realtimeSinceStartup - dismissedLostAt >= reopenSeconds;
            dismissedLostAt = -1f;
            if (!wasAway) return;
        }
        OpenCard(target.BeerId);
    }

    public void TargetLost(BeerTarget target)
    {
        if (visibleTarget == target) visibleTarget = null;
        if (target.BeerId == dismissedBeerId && dismissedLostAt < 0f)
            dismissedLostAt = Time.realtimeSinceStartup;
    }

    // ---------- Pop-up ----------

    void OpenCard(string beerId)
    {
        cardBeerId = beerId;
        shownBeerId = dismissedBeerId = null;
        busy = false;
        nameLabel.text = "Laden...";
        breweryLabel.text = "";
        detailsLabel.text = "";
        statusLabel.text = "";
        flavorChart.gameObject.SetActive(false);
        content.SetActive(true);
        UpdateButtons();
        Emit("scanned", new JObject { ["beerId"] = beerId });
    }

    /// Kruisje: sluit de pop-up. Hetzelfde etiket opent pas opnieuw als het even
    /// uit beeld was, anders kwam de pop-up meteen terug.
    public void CloseCard()
    {
        if (cardBeerId == null) return;
        string closed = cardBeerId;
        cardBeerId = shownBeerId = null;
        busy = false;
        content.SetActive(false);
        dismissedBeerId = closed;
        bool stillVisible = visibleTarget != null && visibleTarget.BeerId == closed;
        dismissedLostAt = stillVisible ? -1f : Time.realtimeSinceStartup;
        Emit("closed", new JObject { ["beerId"] = closed });

        // Houd je intussen een ander bier voor de camera? Toon dat dan.
        if (visibleTarget != null && !stillVisible) OpenCard(visibleTarget.BeerId);
    }

    // ---------- Tikken ----------

    void Update()
    {
        // Vangnet: komt er geen antwoord, dan na 15 s weer tikken toelaten.
        if (busy && Time.realtimeSinceStartup - busySince > 15f)
        {
            busy = false;
            statusLabel.text = "Geen antwoord, probeer opnieuw";
        }
        if (cardBeerId == null || !TryGetTap(out Vector2 point)) return;
        if (!Physics.Raycast(arCamera.ScreenPointToRay(point), out RaycastHit hit)) return;
        var button = hit.collider.GetComponentInParent<ArButton>();
        if (button == null) return;
        if (button.kind == ArButtonKind.Close)
        {
            CloseCard(); // kan altijd, ook tijdens het laden of bewaren
            return;
        }
        if (busy || shownBeerId == null) return;

        var beerId = new JObject { ["beerId"] = shownBeerId };
        switch (button.kind)
        {
            case ArButtonKind.Favorite:
                StartBusy();
                beerId["value"] = !isFavorite;
                Emit("favorite", beerId);
                break;
            case ArButtonKind.Star:
                StartBusy();
                beerId["rating"] = Mathf.Clamp(button.value, 1, 5);
                Emit("rate", beerId);
                break;
            case ArButtonKind.Tasted:
                StartBusy();
                Emit("tasted", beerId);
                break;
            case ArButtonKind.Note:
                // Flutter opent een formulier; een antwoord volgt alleen bij bewaren.
                Emit("note", beerId);
                break;
        }
    }

    static bool TryGetTap(out Vector2 point)
    {
        foreach (var touch in Touch.activeTouches)
        {
            if (touch.phase != UnityEngine.InputSystem.TouchPhase.Began) continue;
            point = touch.screenPosition;
            return true;
        }
        if (Mouse.current != null && Mouse.current.leftButton.wasPressedThisFrame)
        {
            point = Mouse.current.position.ReadValue();
            return true;
        }
        point = default;
        return false;
    }

    void StartBusy()
    {
        busy = true;
        busySince = Time.realtimeSinceStartup;
        statusLabel.text = "Bewaren...";
    }

    void UpdateButtons()
    {
        bool hasBeer = shownBeerId != null;
        favoriteButton.gameObject.SetActive(hasBeer);
        tastedButton.gameObject.SetActive(hasBeer);
        noteButton.gameObject.SetActive(hasBeer);
        foreach (var star in starButtons) star.gameObject.SetActive(hasBeer);
        if (!hasBeer) return;

        favoriteButton.SetColor(isFavorite ? favoriteColor : offColor);
        tastedButton.SetColor(tasted ? onColor : offColor);
        noteButton.SetColor(offColor);
        foreach (var star in starButtons)
            star.SetColor(star.value <= rating ? onColor : offColor);
    }

    void ResetExperience()
    {
        content.SetActive(false);
        cardBeerId = shownBeerId = dismissedBeerId = null;
        busy = false;
        isFavorite = tasted = false;
        rating = 0;
        nameLabel.text = "";
        breweryLabel.text = "";
        detailsLabel.text = "";
        statusLabel.text = "";
        UpdateButtons();
        // visibleTarget blijft: het etiket kan nog in beeld zijn.
    }

#if UNITY_EDITOR
    // ---------- Doet alsof Flutter antwoordt (alleen in de Editor) ----------

    void SimulateFlutter(string type, JObject msg)
    {
        string id = (string)msg["beerId"];
        switch (type)
        {
            case "scanned":
                ShowBeer(new JObject
                {
                    ["sessionId"] = sessionId,
                    ["beer"] = new JObject
                    {
                        ["id"] = id, ["name"] = "Test: " + id,
                        ["brewery"] = "Testbrouwerij", ["style"] = "Tripel",
                        ["abv"] = 8.5, ["color"] = "#E2B13C",
                        ["flavorProfile"] = new JObject
                        {
                            ["bitter"] = 3, ["sweet"] = 2, ["sour"] = 1,
                            ["fruity"] = 4, ["malty"] = 3, ["hoppy"] = 2,
                        },
                    },
                    ["isFavorite"] = false, ["tasted"] = false, ["latestRating"] = null,
                }.ToString());
                break;
            case "favorite":
            case "rate":
            case "tasted":
                var result = new JObject
                {
                    ["sessionId"] = sessionId, ["action"] = type,
                    ["beerId"] = id, ["ok"] = true, ["message"] = "Bewaard (test)",
                };
                if (type == "favorite") result["isFavorite"] = msg["value"];
                if (type == "rate") result["rating"] = msg["rating"];
                ActionResult(result.ToString());
                break;
        }
    }
#endif
}
```

Wacht tot Unity compileert. In de Console mogen **geen rode fouten** staan.
- Fout over `TMPro`? Ga naar *Window → TextMeshPro → Import TMP Essential Resources*.
- Fout over `Newtonsoft`? Controleer B2.3.

### D3. Image targets in de scene
Herhaal dit **voor elk van de 10 bieren**:
1. *GameObject → Vuforia Engine → Image Target*.
2. Zet in de Inspector bij *Image Target Behaviour*:
   - Type: **From Database**
   - Database: **Beerlens**
   - Image Target: het bier
3. Hernoem het GameObject naar het id, bv. `duvel`. Dat dient alleen voor het overzicht: het script leest de naam uit de database.
4. **Verwijder** de component *Default Observer Event Handler*. Klik daarvoor op de drie puntjes → *Remove Component*.
5. *Add Component* → **Beer Target**. Het veld *Bridge* mag leeg blijven: het script zoekt de bridge zelf.

Leg de targets in de Scene-view naast elkaar, zodat je ze apart kan selecteren. Hun positie maakt voor Vuforia niet uit.

### D4. De bridge en de AR-inhoud bouwen
> De bouwer wijkt hier af van de beschrijving hieronder: `BeerContent` is een pop-up die als kind van de ARCamera
> stil op het scherm staat (**Screen Card** erop), met een kruisje (`CloseButton`) om ze te sluiten. De staven groeien
> omhoog in plaats van naar de kijker. Gebruik dus *BeerLens → Bouw scene* in plaats van dit met de hand te bouwen.

Maak eerst de bridge: een **leeg GameObject in de root** met de naam **`FlutterBridge`**, exact zo geschreven. Voeg de component **Beer Lens Bridge** toe.

Bouw daarna de inhoud **één keer**, als kind van het eerste target (`duvel`), zodat je ziet hoe ze op het etiket ligt. Tijdens het scannen hangt het script ze onder het etiket dat in beeld is.

Het etiket ligt in het **XZ-vlak**: x = breedte, z = hoogte van het etiket, y = uit het etiket naar de camera toe. Teksten die plat op het etiket liggen, krijgen rotatie **(90, 0, 0)**. De maten hieronder gaan uit van een etiket van ongeveer 8 cm breed. Pas ze aan tot het in de Scene-view goed past: de grijze rechthoek is het etiket.

```
duvel (ImageTarget)
└── BeerContent                    pos (0, 0, 0)
    ├── InfoPanel                  Quad, pos (0, 0.001, 0.075), rot (90,0,0), scale (0.10, 0.045, 1)
    ├── NameLabel                  Text - TextMeshPro, pos (0, 0.002, 0.085), rot (90,0,0)
    ├── BreweryLabel               Text - TextMeshPro, pos (0, 0.002, 0.072), rot (90,0,0)
    ├── DetailsLabel               Text - TextMeshPro, pos (0, 0.002, 0.062), rot (90,0,0)
    ├── FlavorChart                leeg, pos (0, 0, 0)          + component Flavor Chart
    │   ├── Bar_bitter  … Bar_hoppy   6x Cube, scale (0.008, 0.002, 0.008),
    │   │                             x = -0.03, -0.018, -0.006, 0.006, 0.018, 0.03 ; z = 0
    │   └── Label_bitter … Label_hoppy 6x Text - TextMeshPro onder elke staaf,
    │                                  pos (x, 0.001, -0.012), rot (90,0,0), tekst "Bitter", "Zoet", ...
    ├── Buttons                    leeg, pos (0, 0, -0.06)
    │   ├── FavoriteButton         Cube, pos (-0.035, 0.003, 0),  scale (0.018, 0.006, 0.012) + ArButton: Favorite
    │   ├── Star1 … Star5          5x Cube, pos x = -0.012 … 0.024 (stap 0.009), scale (0.007, 0.004, 0.007)
    │   │                          + ArButton: Star, Value 1 … 5
    │   ├── TastedButton           Cube, pos (-0.035, 0.003, -0.018), scale (0.018, 0.006, 0.012) + ArButton: Tasted
    │   └── NoteButton             Cube, pos (0.035, 0.003, -0.018),  scale (0.018, 0.006, 0.012) + ArButton: Note
    └── StatusLabel                Text - TextMeshPro, pos (0, 0.002, -0.095), rot (90,0,0)
```

Praktische tips:
- **Text - TextMeshPro:** maak ze via *GameObject → 3D Object → Text - TextMeshPro*. Dat is de 3D-variant, niet die onder UI. Zet *Font Size* klein (rond 0.1–0.3), want de wereldeenheid is meter.
- **Labels op de knoppen:** geef elke knop een TMP-tekst als **kind**, bv. "Favoriet", "Geproefd", "Notitie" of "1".."5". De tekst mag geen collider hebben. Tikken gaat via de collider van de kubus, en `GetComponentInParent` vindt de ArButton ook als je de tekst raakt.
- **Colliders:** een Cube heeft standaard een BoxCollider. Laat *Is Trigger* uit. Geef de staven, het InfoPanel en de teksten **geen** collider, of verwijder die, anders onderscheppen ze tikken.
- **Materiaal:** geef het InfoPanel een donker of wit materiaal (URP/Lit of Unlit). De knoppen en staven krijgen hun kleur van de scripts.

### D5. De Inspector koppelen
1. Selecteer **FlutterBridge** en sleep in *Beer Lens Bridge*:

   | Veld | Object |
   |---|---|
   | Ar Camera | ARCamera (de Camera-component) |
   | Content | BeerContent |
   | Flavor Chart | FlavorChart |
   | Name / Brewery / Details / Status Label | de vier TMP-teksten |
   | Favorite / Tasted / Note Button | de drie knoppen |
   | Star Buttons (5) | Star1 … Star5, in volgorde |

2. Selecteer **FlavorChart** en vul in *Flavor Chart*:
   - *Bars*: de 6 kubussen, in de volgorde bitter, sweet, sour, fruity, malty, hoppy.
   - *Value Labels*: optioneel.
3. Controleer bij elke knop het veld **Kind**. Controleer bij de sterren ook **Value** (1–5).
4. Bewaar de scene met Ctrl+S.

### D6. Testen in de Editor (met webcam)
Zet in FlutterBridge **Simulate Flutter In Editor** aan. Druk op Play en houd een etiket voor de webcam (afgedrukt of op je gsm-scherm).

- [ ] De inhoud verschijnt als pop-up die stil op het scherm staat, en het smaakprofiel groeit.
- [ ] De Console toont `Naar Flutter: {"type":"scanned",...,"beerId":"duvel"}` met **het juiste id**.
- [ ] Klik op de knoppen: favoriet wordt rood, sterren kleuren tot je klik, Geproefd wordt goud. De Console toont `favorite`, `rate` en `tasted`.
- [ ] Etiket weg: de pop-up blijft staan. Klik op het kruisje: ze sluit en de Console toont `closed`.
- [ ] Ander etiket: sluit eerst de pop-up en scan dan. De pop-up opent met het juiste id.

De namen en waarden in deze test zijn nepdata. In de app komen ze uit Firestore.

---

## E. Standalone test op je gsm (cursus: *Run on Android*)

Deze stap controleert dat Vuforia op je toestel werkt **voor** Flutter erbij komt. Als dit faalt, gaat de export ook falen.

1. *Build Profiles → Android*:
   - **Export Project: uit**
   - Build App Bundle: uit
   - Run Device: je gsm (klik op *Refresh* als hij er niet staat)
2. Klik op **Build And Run** → kies de map `unity/BeerLensAR/Builds/Android` (staat in `.gitignore`) → naam `BeerLensAR.apk`.
3. Geef camera-toegang op de gsm en scan een etiket.

In deze build wordt niets naar Flutter gestuurd, en de Editor-simulatie draait niet. Je ziet daarom **"Laden..."** op het etiket. Dat is juist: het betekent dat tracking werkt. De info komt pas met Flutter erbij.

| Probleem | Controleer |
|---|---|
| Zwart beeld | camera-permissie, license key, ARCamera aanwezig, Activity, alleen OpenGLES3 |
| Geen herkenning | juiste database, Type = From Database, sterren van het target, licht |
| Gsm niet zichtbaar | kabel, USB debugging, de prompt op de gsm aanvaard |

---

## F. Exporteren naar de Flutter-app

### F1. Instellingen voor de export
1. Vink in *Build Profiles → Android* **Export Project** aan.
2. Controleer nog eens B3: IL2CPP, ARM64, API 29, Activity, OpenGLES3.
3. Controleer dat **Simulate Flutter In Editor** niet meetelt. Dat klopt: in een build staat die code niet.

### F2. Exporteren
1. Maak de map **`beer-lens/android/unityLibrary`** aan. Ze moet bestaan en precies zo heten.
2. Ga in Unity naar **Flutter Embed → Export project to Flutter app** → **Android** → selecteer de map `android/unityLibrary`.
3. Wacht tot de build klaar is. De eerste IL2CPP-build duurt lang.
4. Zoek in de Unity **Console** de regel met **`unityStreamingAssets`**:
   - Staat er een waarde achter, zet die in `android/gradle.properties` op de bestaande regel `unityStreamingAssets=`.
   - Is ze leeg, laat de regel zoals ze is.

### F3. Twee aanpassingen na elke export
1. Open `android/unityLibrary/proguard-unity.txt` en zet de regel `-ignorewarnings` in commentaar: `# -ignorewarnings`.
2. Kijk of de map `android/unityLibrary/xrmanifest.androidlib` bestaat. Dat zou zo moeten zijn dankzij AR Foundation.

**Je hoeft niets in Gradle te veranderen.**
- `settings.gradle.kts`, `build.gradle.kts` en `app/build.gradle.kts` nemen `unityLibrary` automatisch op zodra de map bestaat.
- `MainActivity` (`FakeUnityPlayerActivity`) en het manifest (Impeller uit, camera) staan al goed.

### F4. Bouwen en draaien
Vanuit `beer-lens` stop je eerst een eventueel draaiende app. Hot reload neemt de Unity-export **niet** mee. Bouw daarna volledig opnieuw:

```powershell
flutter clean
```

```powershell
flutter run
```

De eerste build met Unity duurt lang, reken op 5 tot 10 minuten.

### F5. Testen in de app
Log in → tab **Scan** → **Start scanner**. Geef camera-toegang.

- [ ] Onderaan staat eerst "Unity wordt gestart...", daarna **"Richt je camera op een etiket."**. Dan is de handshake gelukt.
- [ ] Scan een etiket. Je ziet de **echte** naam, brouwerij, stijl, alcoholpercentage en smaakprofiel in de kleur van het bier.
- [ ] Favoriet: het hartje wordt rood, er verschijnt een snackbar, en het bier staat in de tab **Favorieten**.
- [ ] Sterren: de score wordt bewaard. Tik nog een andere ster in dezelfde sessie: de **score** verandert, maar er komt geen tweede notitie in het **Logboek**.
- [ ] Geproefd: het vinkje wordt goud.
- [ ] Notitie: het Flutter-formulier opent. Na *Opslaan* kleuren de sterren in AR mee.
- [ ] Een etiket dat niet in Firestore staat toont "Onbekend bier".
- [ ] Terug en de scanner opnieuw openen werkt; het scannen gaat gewoon verder.
- [ ] Tik snel meerdere keren: er wordt maar één actie tegelijk uitgevoerd.

### F6. Problemen oplossen

| Symptoom | Oorzaak / oplossing |
|---|---|
| Blijft hangen op "Unity wordt gestart..." | Het GameObject heet niet exact `FlutterBridge`, de component staat er niet op, of de scene staat niet in de Scene List. Exporteer opnieuw. |
| Werkt in de Editor, niets in de app | `[Preserve]` ontbreekt op een methode, of je hebt niet opnieuw geëxporteerd en volledig gebouwd. |
| Camera zwart in Flutter, standalone wel goed | Impeller staat niet uit: controleer de `EnableImpeller`-meta-data in `AndroidManifest.xml` en bouw opnieuw. Ter vergelijking: `flutter run --no-enable-impeller`. |
| Camera zwart, alleen de eerste keer na het geven van cameratoegang | De toestemming moet gevraagd zijn voor Unity start. `MainActivity.kt` en `camera_permission.dart` doen dat; sluit de app volledig en open ze opnieuw. |
| Camera zwart, ook standalone | Zie E: license, permissie, OpenGLES3, Activity. |
| "Onbekend etiket (xyz)" | De target-naam in de Target Manager is niet gelijk aan het id in `beers.json`/Firestore. |
| Tikken doet niets | Active Input Handling staat niet op *Input System*, een collider ontbreekt, er staat een collider op een tekst of paneel ervoor, of *Ar Camera* is niet ingevuld. |
| "Opslaan mislukt" | Geen internet, je bent niet ingelogd, of de bieren zijn niet geseed (de rules vereisen dat het bier bestaat). |
| Gradle-fout over NDK | Installeer NDK **28.2.13676358** via Android Studio → SDK Manager → SDK Tools. |
| Export weigert door ARMv7 | De patch in `ProjectExportChecker.cs` (D1.4) ontbreekt. |
| Crash bij draaien van de gsm | De `configChanges` in het manifest zijn aangepast. Zet ze terug zoals in de repo. |

---

## G. Samenwerken met git

- **Commit:**
  - `unity/BeerLensAR/Assets`, `Packages/manifest.json`, `Packages/packages-lock.json` en `ProjectSettings`.
  - De Vuforia-database in `Assets/StreamingAssets/Vuforia`.
  - De `FlutterEmbed`-map, met de patch erin.
- **Niet committen:**
  - `Library/`, `Temp/`, `Logs/`, `UserSettings/`, `Builds/`.
  - Het Vuforia-`.tgz`-bestand.
  - `android/unityLibrary/`: die staat in `.gitignore` en is gegenereerde output.
- **Na een pull met Unity-wijzigingen:** open Unity en exporteer opnieuw naar `android/unityLibrary` (F2–F3). Zonder export bouwt de app nog steeds, maar zonder scanner.
- Werk niet met twee mensen tegelijk in **dezelfde scene**: Unity-scenes zijn moeilijk te mergen. Spreek af wie de scene bewerkt.
