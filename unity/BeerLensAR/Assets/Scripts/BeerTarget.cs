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
