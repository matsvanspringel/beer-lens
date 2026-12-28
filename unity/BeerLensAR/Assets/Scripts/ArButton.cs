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
