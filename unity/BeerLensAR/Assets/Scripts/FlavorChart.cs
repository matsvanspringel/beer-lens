using Newtonsoft.Json.Linq;
using TMPro;
using UnityEngine;

/// 3D-smaakprofiel: zes staven die uit het etiket omhoog groeien.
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
    [SerializeField] float maxHeight = 0.06f;
    [SerializeField] float growSpeed = 6f;

    readonly float[] targetHeights = new float[6];
    const float MinHeight = 0.002f;

    public void Show(JObject profile, Color color)
    {
        for (int i = 0; i < Axes.Length; i++)
        {
            int value = Mathf.Clamp((int?)profile?[Axes[i]] ?? 0, 0, 5);
            targetHeights[i] = Mathf.Max(MinHeight, maxHeight * value / 5f);
            if (valueLabels[i] != null) valueLabels[i].text = value.ToString();
            var r = bars[i].GetComponent<Renderer>();
            if (r != null) r.material.color = color;
            SetHeight(bars[i], MinHeight); // opnieuw laten groeien
        }
    }

    void Update()
    {
        for (int i = 0; i < bars.Length; i++)
        {
            if (bars[i] == null) continue;
            float h = Mathf.Lerp(bars[i].localScale.y, targetHeights[i],
                                 Time.deltaTime * growSpeed);
            SetHeight(bars[i], h);
        }
    }

    // De staaf groeit vanaf het etiket (y = 0) naar de kijker toe.
    static void SetHeight(Transform bar, float h)
    {
        var s = bar.localScale;
        bar.localScale = new Vector3(s.x, h, s.z);
        var p = bar.localPosition;
        bar.localPosition = new Vector3(p.x, h / 2f, p.z);
    }
}
