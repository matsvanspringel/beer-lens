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
