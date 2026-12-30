using System;
using System.IO;
using UnityEditor;
using UnityEditor.Build;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;

namespace Michigan.EditorTools
{
    /// Makes the project's settings, the drawing set-up and the first scene from code, so that nothing has to be clicked
    /// together by hand:   run-unity.ps1 Setup
    /// It can be run again at any time; it overwrites the scene "Start" and the assets in Settings.
    public static class ProjectSetup
    {
        public const string Scene = "Assets/Michigan/Scenes/Start.unity";
        const string Settings = "Assets/Michigan/Settings";
        const float GroundSize = 2000f;

        public static void Run() => Batch.Guard("setup", () =>
        {
            Player();
            var pipeline = Pipeline();
            Quality(pipeline);
            StartScene();
            AssetDatabase.SaveAssets();
        });

        static void Player()
        {
            PlayerSettings.companyName = "Beefnasty";
            PlayerSettings.productName = "Michigan (Unity)";
            PlayerSettings.bundleVersion = "0.1.0";
            PlayerSettings.colorSpace = ColorSpace.Linear;
            PlayerSettings.enableFrameTimingStats = true;                    // the readout needs it
            PlayerSettings.meshDeformation = MeshDeformation.GPUBatched;     // bones are bent on the graphics chip
            PlayerSettings.MTRendering = true;
            PlayerSettings.SplashScreen.show = false;
            PlayerSettings.runInBackground = true;
            PlayerSettings.fullScreenMode = FullScreenMode.FullScreenWindow;
            PlayerSettings.defaultScreenWidth = 1920;
            PlayerSettings.defaultScreenHeight = 1080;
            PlayerSettings.SetScriptingBackend(NamedBuildTarget.Standalone, ScriptingImplementation.Mono2x);
            PlayerSettings.SetUseDefaultGraphicsAPIs(BuildTarget.StandaloneWindows64, false);
            PlayerSettings.SetGraphicsAPIs(BuildTarget.StandaloneWindows64, new[] { GraphicsDeviceType.Vulkan });

            var android = NamedBuildTarget.Android;
            PlayerSettings.SetApplicationIdentifier(android, "com.beefnasty.michigan.unity"); // beside the Godot game, not over it
            PlayerSettings.SetScriptingBackend(android, ScriptingImplementation.IL2CPP);
            PlayerSettings.SetIl2CppCompilerConfiguration(android, Il2CppCompilerConfiguration.Release);
            PlayerSettings.SetIl2CppCodeGeneration(android, Il2CppCodeGeneration.OptimizeSpeed);
            PlayerSettings.SetMobileMTRendering(android, true);
            PlayerSettings.Android.targetArchitectures = AndroidArchitecture.ARM64;
            PlayerSettings.SetUseDefaultGraphicsAPIs(BuildTarget.Android, false);
            PlayerSettings.SetGraphicsAPIs(BuildTarget.Android, new[] { GraphicsDeviceType.Vulkan });
            PlayerSettings.Android.bundleVersionCode = 1;
            PlayerSettings.defaultInterfaceOrientation = UIOrientation.AutoRotation; // either way round, but always landscape
            PlayerSettings.allowedAutorotateToLandscapeLeft = PlayerSettings.allowedAutorotateToLandscapeRight = true;
            PlayerSettings.allowedAutorotateToPortrait = PlayerSettings.allowedAutorotateToPortraitUpsideDown = false;

            // Only the new Input System (1), not the old input manager (0) or both (2).
            var ps = new SerializedObject(AssetDatabase.LoadAllAssetsAtPath("ProjectSettings/ProjectSettings.asset")[0]);
            Field(ps, "activeInputHandler").intValue = 1;
            ps.ApplyModifiedPropertiesWithoutUndo();
        }

        static UniversalRenderPipelineAsset Pipeline()
        {
            var renderer = Load($"{Settings}/Renderer.asset", ScriptableObject.CreateInstance<UniversalRendererData>);
            renderer.renderingMode = RenderingMode.Forward;
            EditorUtility.SetDirty(renderer);
            var p = Load($"{Settings}/Pipeline.asset", () => UniversalRenderPipelineAsset.Create(renderer));
            var s = new SerializedObject(p);
            Field(s, "m_SupportsHDR").boolValue = false;
            Field(s, "m_MSAA").intValue = 1;
            Field(s, "m_RequireDepthTexture").boolValue = false;
            Field(s, "m_MainLightShadowmapResolution").intValue = 2048;
            Field(s, "m_ShadowCascadeCount").intValue = 2;
            Field(s, "m_SoftShadowsSupported").boolValue = false;
            Field(s, "m_UseSRPBatcher").boolValue = true;
            s.ApplyModifiedPropertiesWithoutUndo();
            p.shadowDistance = 110;
            EditorUtility.SetDirty(p);
            return p;
        }

        /// One quality level for every device, so that the PC shows what the Thor shows.
        static void Quality(RenderPipelineAsset p)
        {
            GraphicsSettings.defaultRenderPipeline = p;
            var q = new SerializedObject(AssetDatabase.LoadAllAssetsAtPath("ProjectSettings/QualitySettings.asset")[0]);
            var levels = Field(q, "m_QualitySettings");
            while (levels.arraySize > 1) levels.DeleteArrayElementAtIndex(levels.arraySize - 1);
            var one = levels.GetArrayElementAtIndex(0);
            one.FindPropertyRelative("name").stringValue = "Thor";
            one.FindPropertyRelative("customRenderPipeline").objectReferenceValue = p;
            one.FindPropertyRelative("vSyncCount").intValue = 0;
            one.FindPropertyRelative("skinWeights").intValue = 4;
            one.FindPropertyRelative("globalTextureMipmapLimit").intValue = 0;
            one.FindPropertyRelative("anisotropicTextures").intValue = 1;
            one.FindPropertyRelative("lodBias").floatValue = 1;
            one.FindPropertyRelative("excludedTargetPlatforms").arraySize = 0;
            Field(q, "m_CurrentQuality").intValue = 0;
            var per = q.FindProperty("m_PerPlatformDefaultQuality");
            if (per != null) per.ClearArray();
            q.ApplyModifiedPropertiesWithoutUndo();
        }

        static void StartScene()
        {
            var scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
            RenderSettings.skybox = null;
            RenderSettings.ambientMode = AmbientMode.Flat;
            RenderSettings.ambientLight = new Color(0.42f, 0.45f, 0.5f);
            RenderSettings.defaultReflectionMode = DefaultReflectionMode.Custom;

            var sun = new GameObject("Sun").AddComponent<Light>();
            sun.type = LightType.Directional; sun.intensity = 1.3f; sun.color = new Color(1f, 0.96f, 0.88f);
            sun.shadows = LightShadows.Hard;
            sun.transform.rotation = Quaternion.Euler(48, 35, 0);

            Ground();

            var player = new GameObject("Player") { tag = "Player" };
            player.transform.position = new Vector3(0, 0.05f, 0);
            var body = player.AddComponent<CharacterController>();
            body.height = 1.8f; body.center = new Vector3(0, 0.92f, 0); body.radius = 0.3f;
            body.skinWidth = 0.02f; body.stepOffset = 0.35f; body.slopeLimit = 50; body.minMoveDistance = 0;
            var eyes = new GameObject("Eyes") { tag = "MainCamera" };
            eyes.transform.SetParent(player.transform, false);
            eyes.transform.localPosition = new Vector3(0, FirstPersonPlayer.EyeHeight, 0);
            var cam = eyes.AddComponent<Camera>();
            cam.clearFlags = CameraClearFlags.SolidColor; cam.backgroundColor = new Color(0.55f, 0.66f, 0.78f);
            cam.fieldOfView = 70; cam.nearClipPlane = 0.08f; cam.farClipPlane = 1500;
            eyes.AddComponent<AudioListener>();
            var walker = player.AddComponent<FirstPersonPlayer>();
            walker.SetEyes(eyes.transform);

            var readout = new GameObject("Performance readout").AddComponent<PerformanceReadout>();
            new GameObject("Game start").AddComponent<GameStart>().Set(walker, readout);

            EditorSceneManager.SaveScene(scene, Scene);
            EditorBuildSettings.scenes = new[] { new EditorBuildSettingsScene(Scene, true) };
        }

        /// Two kilometres of flat ground with a grid of 1 m squares, to see how fast one walks. Its top is at height 0.
        static void Ground()
        {
            string png = $"{Settings}/Ground.png";
            const int n = 256;
            var rng = new System.Random(1);
            var t = new Texture2D(n, n, TextureFormat.RGB24, false);
            for (int y = 0; y < n; y++)
            for (int x = 0; x < n; x++)
            {
                float v = 0.92f + 0.12f * (float)rng.NextDouble();
                if (x % 64 == 0 || y % 64 == 0) v *= 0.8f;   // every metre
                if (x < 2 || y < 2) v *= 0.7f;               // every four metres
                t.SetPixel(x, y, new Color(0.30f * v, 0.38f * v, 0.22f * v));
            }
            File.WriteAllBytes(png, t.EncodeToPNG());
            UnityEngine.Object.DestroyImmediate(t);
            AssetDatabase.ImportAsset(png);
            var import = (TextureImporter)AssetImporter.GetAtPath(png);
            import.wrapMode = TextureWrapMode.Repeat; import.anisoLevel = 8; import.mipmapEnabled = true;
            import.SetPlatformTextureSettings(new TextureImporterPlatformSettings { name = "Android", overridden = true, maxTextureSize = 1024, format = TextureImporterFormat.ASTC_6x6 });
            import.SaveAndReimport();

            var lit = Shader.Find("Universal Render Pipeline/Lit");
            if (!lit) throw new Exception("The URP Lit shader is missing");
            var mat = Load($"{Settings}/Ground.mat", () => new Material(lit));
            mat.SetTexture("_BaseMap", AssetDatabase.LoadAssetAtPath<Texture2D>(png));
            mat.SetTextureScale("_BaseMap", Vector2.one * (GroundSize / 4f));
            mat.SetFloat("_Smoothness", 0.05f);
            EditorUtility.SetDirty(mat);

            var ground = GameObject.CreatePrimitive(PrimitiveType.Quad);
            ground.name = "Ground";
            UnityEngine.Object.DestroyImmediate(ground.GetComponent<Collider>());
            ground.transform.rotation = Quaternion.Euler(90, 0, 0);
            ground.transform.localScale = new Vector3(GroundSize, GroundSize, 1);
            ground.GetComponent<MeshRenderer>().sharedMaterial = mat;
            // A thick box, so that nothing falls through however fast it comes down
            var box = new GameObject("Ground collider").AddComponent<BoxCollider>();
            box.size = new Vector3(GroundSize, 20, GroundSize); box.center = new Vector3(0, -10, 0);
        }

        static SerializedProperty Field(SerializedObject o, string name) => o.FindProperty(name) ?? throw new Exception($"{o.targetObject.name} has no field {name}");

        static T Load<T>(string path, Func<T> make) where T : UnityEngine.Object
        {
            var a = AssetDatabase.LoadAssetAtPath<T>(path);
            if (!a) { a = make(); AssetDatabase.CreateAsset(a, path); }
            return a;
        }
    }
}
