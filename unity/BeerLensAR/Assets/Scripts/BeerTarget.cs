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

    void Awake()
    {
        observer = GetComponent<ObserverBehaviour>();
        if (bridge == null) bridge = FindFirstObjectByType<BeerLensBridge>();
    }

    void OnEnable() => observer.OnTargetStatusChanged += OnStatusChanged;
    void OnDisable() => observer.OnTargetStatusChanged -= OnStatusChanged;

    void OnStatusChanged(ObserverBehaviour behaviour, TargetStatus status)
    {
        if (status.Status == Status.TRACKED)
        {
            // Ook als een ander etiket ondertussen de inhoud had overgenomen.
            if (!bridge.IsCurrent(this)) bridge.TargetFound(this);
        }
        else if (status.Status != Status.EXTENDED_TRACKED)
        {
            // EXTENDED_TRACKED = even uit beeld, positie nog bekend: laten staan.
            bridge.TargetLost(this);
        }
    }
}
