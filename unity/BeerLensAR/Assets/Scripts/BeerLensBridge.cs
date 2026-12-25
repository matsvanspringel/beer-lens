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
    [Tooltip("BeerContent: wordt bij elke scan onder het gevonden target gehangen")]
    [SerializeField] GameObject content;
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
    [SerializeField] ArButton[] starButtons = new ArButton[5];

    [Header("Kleuren")]
    [SerializeField] Color offColor = new(0.85f, 0.85f, 0.85f);
    [SerializeField] Color onColor = new(0.85f, 0.64f, 0.25f);
    [SerializeField] Color favoriteColor = new(0.90f, 0.20f, 0.25f);

    [Header("Editor-test zonder Flutter")]
    [SerializeField] bool simulateFlutterInEditor = true;

    string sessionId = "";
    BeerTarget currentTarget;
    string shownBeerId;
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
        if (currentTarget != null)
            Emit("scanned", new JObject { ["beerId"] = currentTarget.BeerId });
    }

    [Preserve]
    public void ShowBeer(string json)
    {
        var data = JObject.Parse(json);
        if ((string)data["sessionId"] != sessionId) return;
        var beer = data["beer"] as JObject;
        string id = (string)beer?["id"];
        if (id == null || currentTarget == null || currentTarget.BeerId != id) return;

        shownBeerId = id;
        nameLabel.text = (string)beer["name"];
        breweryLabel.text = (string)beer["brewery"];
        float abv = (float?)beer["abv"] ?? 0f;
        string abvText = abv.ToString("0.0", CultureInfo.InvariantCulture).Replace('.', ',');
        detailsLabel.text = $"{(string)beer["style"]} · {abvText}%";

        if (!ColorUtility.TryParseHtmlString((string)beer["color"] ?? "", out Color color))
            color = onColor;
        flavorChart.gameObject.SetActive(true);
        flavorChart.Show(beer["flavorProfile"] as JObject, color);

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

    public bool IsCurrent(BeerTarget target) => currentTarget == target;

    public void TargetFound(BeerTarget target)
    {
        currentTarget = target;
        content.transform.SetParent(target.transform, false);
        content.SetActive(true);

        if (shownBeerId != target.BeerId)
        {
            shownBeerId = null;
            nameLabel.text = "Laden...";
            breweryLabel.text = "";
            detailsLabel.text = "";
            statusLabel.text = "";
            flavorChart.gameObject.SetActive(false);
            UpdateButtons();
        }
        Emit("scanned", new JObject { ["beerId"] = target.BeerId });
    }

    public void TargetLost(BeerTarget target)
    {
        if (target != currentTarget) return; // ander etiket is al actief
        currentTarget = null;
        content.SetActive(false);
        Emit("lost", new JObject { ["beerId"] = target.BeerId });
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
        if (busy || currentTarget == null || shownBeerId == null) return;
        if (!TryGetTap(out Vector2 point)) return;
        if (!Physics.Raycast(arCamera.ScreenPointToRay(point), out RaycastHit hit)) return;
        var button = hit.collider.GetComponentInParent<ArButton>();
        if (button == null) return;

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
        shownBeerId = null;
        busy = false;
        isFavorite = tasted = false;
        rating = 0;
        nameLabel.text = "";
        breweryLabel.text = "";
        detailsLabel.text = "";
        statusLabel.text = "";
        UpdateButtons();
        // currentTarget blijft: het etiket kan nog in beeld zijn.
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
