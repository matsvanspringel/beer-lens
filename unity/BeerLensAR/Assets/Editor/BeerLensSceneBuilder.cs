using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Xml.Linq;
using TMPro;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using Vuforia;

/// Menu "BeerLens > Bouw scene": maakt alle image targets, de FlutterBridge en
/// de AR-inhoud aan en koppelt de velden. Opnieuw uitvoeren vervangt alles wat
/// deze bouwer eerder maakte.
public static class BeerLensSceneBuilder
{
    const string VuforiaFolder = "Assets/StreamingAssets/Vuforia";
    const string MaterialFolder = "Assets/Materials";
    const string TmpSettingsPath = "Assets/TextMesh Pro/Resources/TMP Settings.asset";
    const string TmpPackage = "Packages/com.unity.ugui/Package Resources/TMP Essential Resources.unitypackage";

    /// Alle maten hieronder gelden voor een etiket van 0,08 breed. BeerContent
    /// wordt geschaald naar de echte width in de Vuforia-database.
    const float DesignWidth = 0.08f;

    /// TMP rondt lettergroottes af op 0,05. Daarom grote letters op een kleine schaal.
    const float TextScale = 0.01f;

    static readonly string[] AxisLabels = { "Bitter", "Zoet", "Zuur", "Fruitig", "Moutig", "Hoppig" };

    [MenuItem("BeerLens/Bouw scene")]
    public static void BuildFromMenu()
    {
        if (EditorApplication.isPlaying)
        {
            EditorUtility.DisplayDialog("BeerLens", "Stop eerst Play mode.", "OK");
            return;
        }
        if (File.Exists(TmpSettingsPath))
        {
            Build(true);
            return;
        }
        // De TextMeshPro-lettertypes ontbreken: eerst importeren, daarna bouwen.
        AssetDatabase.importPackageCompleted += OnTmpImported;
        AssetDatabase.ImportPackage(TmpPackage, false);
    }

    static void OnTmpImported(string packageName)
    {
        AssetDatabase.importPackageCompleted -= OnTmpImported;
        EditorApplication.delayCall += () => Build(true);
    }

    public static bool Build(bool interactive)
    {
        var camera = Object.FindObjectsByType<VuforiaBehaviour>(FindObjectsSortMode.None)
            .Select(v => v.GetComponentInChildren<Camera>()).FirstOrDefault(c => c != null);
        if (camera == null) return Fail("Geen ARCamera in de scene.", interactive);

        string xml = Directory.Exists(VuforiaFolder)
            ? Directory.GetFiles(VuforiaFolder, "*.xml").FirstOrDefault() : null;
        if (xml == null) return Fail("Geen Vuforia-database in " + VuforiaFolder + ".", interactive);
        var targets = XDocument.Load(xml).Descendants("ImageTarget").Select(e =>
        {
            var size = ((string)e.Attribute("size")).Split(' ')
                .Select(v => float.Parse(v, System.Globalization.CultureInfo.InvariantCulture)).ToArray();
            return (name: (string)e.Attribute("name"), width: size[0], height: size[1]);
        }).ToList();
        if (targets.Count == 0) return Fail("De database bevat geen image targets.", interactive);

        var old = FindOld(targets.Select(t => t.name).ToHashSet());
        if (old.Count > 0 && interactive && !EditorUtility.DisplayDialog("BeerLens",
                "Deze objecten worden verwijderd en opnieuw gemaakt:\n\n"
                + string.Join(", ", old.Select(o => o.name)), "Vervangen", "Annuleren"))
            return false;

        Undo.IncrementCurrentGroup();
        Undo.SetCurrentGroupName("BeerLens scene bouwen");
        foreach (var go in old) if (go != null) Undo.DestroyObjectImmediate(go);

        var bridgeObject = new GameObject("FlutterBridge");
        Undo.RegisterCreatedObjectUndo(bridgeObject, "FlutterBridge");
        var bridge = bridgeObject.AddComponent<BeerLensBridge>();

        string dataSet = "Vuforia/" + Path.GetFileName(xml);
        var targetObjects = new List<GameObject>();
        for (int i = 0; i < targets.Count; i++)
        {
            var (name, width, height) = targets[i];
            var go = CreateTarget(name, dataSet, width, height, bridge);
            go.transform.position = new Vector3((i % 5) * width * 1.8f, 0, -(i / 5) * width * 2.8f);
            targetObjects.Add(go);
        }

        int first = Mathf.Max(0, targets.FindIndex(t => t.name == "duvel"));
        BuildContent(targetObjects[first].transform, targets[first].width / DesignWidth, bridge, camera);

        EditorSceneManager.MarkSceneDirty(bridgeObject.scene);
        Selection.activeGameObject = targetObjects[first];
        Debug.Log($"BeerLens: {targets.Count} image targets, FlutterBridge en BeerContent gemaakt. Bewaar met Ctrl+S.");
        return true;
    }

    static bool Fail(string message, bool interactive)
    {
        Debug.LogError("BeerLens: " + message);
        if (interactive) EditorUtility.DisplayDialog("BeerLens", message, "OK");
        return false;
    }

    static List<GameObject> FindOld(HashSet<string> targetNames)
    {
        var result = Object.FindObjectsByType<ImageTargetBehaviour>(
                FindObjectsInactive.Include, FindObjectsSortMode.None)
            .Where(t => targetNames.Contains(new SerializedObject(t).FindProperty("mTrackableName").stringValue))
            .Select(t => t.gameObject).ToList();
        result.AddRange(Object.FindObjectsByType<BeerLensBridge>(
            FindObjectsInactive.Include, FindObjectsSortMode.None).Select(b => b.gameObject));
        return result.Distinct().ToList();
    }

    // ---------- Image targets ----------

    static GameObject CreateTarget(string name, string dataSet, float width, float height, BeerLensBridge bridge)
    {
        var go = new GameObject(name);
        Undo.RegisterCreatedObjectUndo(go, name);
        var behaviour = go.AddComponent<ImageTargetBehaviour>();
        var so = new SerializedObject(behaviour);
        so.FindProperty("mTrackableName").stringValue = name;
        so.FindProperty("mDataSetPath").stringValue = dataSet;
        so.FindProperty("mInitializedInEditor").boolValue = true;
        so.FindProperty("mImageTargetType").intValue = 0; // From Database
        so.FindProperty("mAspectRatio").floatValue = height / width;
        so.FindProperty("mWidth").floatValue = width;
        so.FindProperty("mHeight").floatValue = height;
        so.ApplyModifiedPropertiesWithoutUndo();
        AddPreview(behaviour, name, dataSet);
        Set(go.AddComponent<BeerTarget>(), ("bridge", bridge));
        return go;
    }

    /// Toont de etiketafbeelding in de Scene-view, zoals het Vuforia-menu dat doet.
    static void AddPreview(ImageTargetBehaviour behaviour, string name, string dataSet)
    {
        var type = typeof(ImageTargetBehaviour).Assembly.GetType("Vuforia.ImageTargetPreview");
        if (type == null) return; // alleen voor het zicht, tracking werkt ook zonder
        var preview = behaviour.gameObject.GetComponent(type) ?? behaviour.gameObject.AddComponent(type);
        var so = new SerializedObject(preview);
        so.FindProperty("mObserverBehaviour").objectReferenceValue = behaviour;
        so.FindProperty("mCastedBehaviour").objectReferenceValue = behaviour;
        so.FindProperty("mTargetName").stringValue = name;
        so.FindProperty("mDatasetName").stringValue = dataSet;
        so.ApplyModifiedPropertiesWithoutUndo();
        Set(behaviour, ("mPreview", preview));
    }

    // ---------- AR-inhoud ----------

    static void BuildContent(Transform parent, float scale, BeerLensBridge bridge, Camera camera)
    {
        var panel = LoadOrCreateMaterial("BeerPanel", "Universal Render Pipeline/Unlit", new Color(0.10f, 0.08f, 0.07f));
        var solid = LoadOrCreateMaterial("BeerSolid", "Universal Render Pipeline/Lit", new Color(0.85f, 0.85f, 0.85f));

        var content = Empty("BeerContent", parent, Vector3.zero);
        content.localScale = Vector3.one * scale;

        // Info boven het etiket
        Panel("InfoPanel", content, new Vector3(0, 0.001f, 0.072f), 0.11f, 0.044f, panel);
        var nameLabel = Text("NameLabel", content, new Vector3(0, 0.002f, 0.084f), 0.104f, 0.014f, "Naam", Color.white, true);
        var brewery = Text("BreweryLabel", content, new Vector3(0, 0.002f, 0.070f), 0.104f, 0.009f, "Brouwerij", Color.white);
        var details = Text("DetailsLabel", content, new Vector3(0, 0.002f, 0.059f), 0.104f, 0.009f, "Stijl", Color.white);

        // 3D-smaakprofiel op het etiket
        var chart = Empty("FlavorChart", content, Vector3.zero);
        Panel("ChartPanel", chart, new Vector3(0, 0.001f, -0.017f), 0.10f, 0.017f, panel);
        var bars = new Object[6];
        var values = new Object[6];
        for (int i = 0; i < 6; i++)
        {
            float x = (i - 2.5f) * 0.016f;
            bars[i] = Cube("Bar_" + FlavorChart.Axes[i], chart, new Vector3(x, 0.001f, 0),
                new Vector3(0.010f, 0.002f, 0.010f), solid);
            Text("Label_" + FlavorChart.Axes[i], chart, new Vector3(x, 0.002f, -0.013f), 0.0155f, 0.006f, AxisLabels[i], Color.white);
            values[i] = Text("Value_" + FlavorChart.Axes[i], chart, new Vector3(x, 0.002f, -0.021f), 0.0155f, 0.007f, "0", Color.white, true);
        }
        var flavorChart = chart.gameObject.AddComponent<FlavorChart>();
        Set(flavorChart, ("bars", bars), ("valueLabels", values));

        // Knoppen onder het etiket
        var buttons = Empty("Buttons", content, Vector3.zero);
        var stars = new Object[5];
        for (int i = 0; i < 5; i++)
            stars[i] = Button("Star" + (i + 1), buttons, new Vector3((i - 2) * 0.020f, 0, -0.052f),
                0.017f, 0.014f, (i + 1).ToString(), ArButtonKind.Star, i + 1, solid);
        var favorite = Button("FavoriteButton", buttons, new Vector3(-0.036f, 0, -0.070f), 0.034f, 0.014f, "Favoriet", ArButtonKind.Favorite, 0, solid);
        var tasted = Button("TastedButton", buttons, new Vector3(0, 0, -0.070f), 0.034f, 0.014f, "Geproefd", ArButtonKind.Tasted, 0, solid);
        var note = Button("NoteButton", buttons, new Vector3(0.036f, 0, -0.070f), 0.034f, 0.014f, "Notitie", ArButtonKind.Note, 0, solid);

        Panel("StatusPanel", content, new Vector3(0, 0.001f, -0.086f), 0.11f, 0.012f, panel);
        var status = Text("StatusLabel", content, new Vector3(0, 0.002f, -0.086f), 0.104f, 0.009f, "Status", Color.white);

        Set(bridge, ("arCamera", camera), ("content", content.gameObject), ("flavorChart", flavorChart),
            ("nameLabel", nameLabel), ("breweryLabel", brewery), ("detailsLabel", details), ("statusLabel", status),
            ("favoriteButton", favorite), ("tastedButton", tasted), ("noteButton", note), ("starButtons", stars));
    }

    static ArButton Button(string name, Transform parent, Vector3 position, float width, float depth,
        string label, ArButtonKind kind, int value, Material material)
    {
        const float height = 0.005f;
        var root = Empty(name, parent, position);
        var collider = root.gameObject.AddComponent<BoxCollider>();
        collider.center = new Vector3(0, height / 2, 0);
        collider.size = new Vector3(width, height, depth);
        var cube = Cube("Model", root, new Vector3(0, height / 2, 0), new Vector3(width, height, depth), material);
        Text("Label", root, new Vector3(0, height + 0.0005f, 0), width * 0.9f, depth * 0.65f, label, new Color(0.1f, 0.08f, 0.07f), true);
        var button = root.gameObject.AddComponent<ArButton>();
        button.kind = kind;
        button.value = value;
        Set(button, ("colorTarget", cube.GetComponent<Renderer>()));
        return button;
    }

    static Transform Empty(string name, Transform parent, Vector3 position)
    {
        var t = new GameObject(name).transform;
        t.SetParent(parent, false);
        t.localPosition = position;
        return t;
    }

    static Transform Cube(string name, Transform parent, Vector3 position, Vector3 size, Material material) =>
        Primitive(PrimitiveType.Cube, name, parent, position, size, material);

    static void Panel(string name, Transform parent, Vector3 position, float width, float depth, Material material) =>
        Primitive(PrimitiveType.Quad, name, parent, position, new Vector3(width, depth, 1), material)
            .localRotation = Quaternion.Euler(90, 0, 0);

    static Transform Primitive(PrimitiveType type, string name, Transform parent, Vector3 position, Vector3 size, Material material)
    {
        var go = GameObject.CreatePrimitive(type);
        go.name = name;
        Object.DestroyImmediate(go.GetComponent<Collider>()); // mag geen tikken onderscheppen
        go.transform.SetParent(parent, false);
        go.transform.localPosition = position;
        go.transform.localScale = size;
        go.GetComponent<Renderer>().sharedMaterial = material;
        return go.transform;
    }

    static TextMeshPro Text(string name, Transform parent, Vector3 position, float width, float depth,
        string text, Color color, bool bold = false)
    {
        var go = new GameObject(name, typeof(RectTransform));
        go.transform.SetParent(parent, false);
        var label = go.AddComponent<TextMeshPro>();
        label.rectTransform.sizeDelta = new Vector2(width, depth) / TextScale;
        label.rectTransform.localRotation = Quaternion.Euler(90, 0, 0);
        label.rectTransform.localScale = Vector3.one * TextScale;
        label.text = text;
        label.color = color;
        label.fontStyle = bold ? FontStyles.Bold : FontStyles.Normal;
        label.alignment = TextAlignmentOptions.Center;
        label.textWrappingMode = TextWrappingModes.NoWrap;
        label.enableAutoSizing = true;
        label.fontSizeMin = 1;
        label.fontSizeMax = 12;
        // Als laatste: anders kan de kleine hoogte boven het paneel verloren gaan.
        label.rectTransform.anchoredPosition3D = position;
        EditorUtility.SetDirty(label.rectTransform);
        return label;
    }

    static Material LoadOrCreateMaterial(string name, string shader, Color color)
    {
        string path = $"{MaterialFolder}/{name}.mat";
        var material = AssetDatabase.LoadAssetAtPath<Material>(path);
        if (material != null) return material;
        if (!AssetDatabase.IsValidFolder(MaterialFolder)) AssetDatabase.CreateFolder("Assets", "Materials");
        material = new Material(Shader.Find(shader)) { color = color };
        AssetDatabase.CreateAsset(material, path);
        return material;
    }

    /// Vult private [SerializeField]-velden in, zoals slepen in de Inspector.
    static void Set(Object component, params (string field, object value)[] fields)
    {
        var so = new SerializedObject(component);
        foreach (var (field, value) in fields)
        {
            var property = so.FindProperty(field);
            if (value is Object[] list)
            {
                property.arraySize = list.Length;
                for (int i = 0; i < list.Length; i++)
                    property.GetArrayElementAtIndex(i).objectReferenceValue = list[i];
            }
            else property.objectReferenceValue = (Object)value;
        }
        so.ApplyModifiedPropertiesWithoutUndo();
    }
}
