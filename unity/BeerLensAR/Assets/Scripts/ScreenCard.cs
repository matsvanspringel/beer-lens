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
