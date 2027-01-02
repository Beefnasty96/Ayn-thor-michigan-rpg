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
            PlayerSettings.SetManagedStrippingLevel(android, ManagedStrippingLevel.Medium);   // less unused code to compile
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
            Field(s, "m_MSAA").intValue = 2;                                 // as the Godot game
            Field(s, "m_RequireDepthTexture").boolValue = false;
            Field(s, "m_MainLightShadowmapResolution").intValue = 2048;
            Field(s, "m_ShadowCascadeCount").intValue = 2;
            Field(s, "m_SoftShadowsSupported").boolValue = false;
            Field(s, "m_UseSRPBatcher").boolValue = true;
            s.ApplyModifiedPropertiesWithoutUndo();
            Field(s, "m_Cascade2Split").floatValue = 0.1f;
            s.ApplyModifiedPropertiesWithoutUndo();
            p.shadowDistance = 220;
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
            var sky = Load($"{Settings}/Sky.mat", () => new Material(Find("Michigan/Sky")));
            Load("Assets/Michigan/Resources/Flame.mat", () => new Material(Find("Michigan/Flame"))); Load("Assets/Michigan/Resources/Puff.mat", () => new Material(Find("Michigan/Puff"))); Fighting(); Guns(); Icons();
            RenderSettings.skybox = sky;
            RenderSettings.ambientMode = AmbientMode.Flat;                  // our own shaders take it from Look.cs
            RenderSettings.ambientLight = new Color(0.42f, 0.45f, 0.5f);
            RenderSettings.defaultReflectionMode = DefaultReflectionMode.Custom;

            var sun = new GameObject("Sun").AddComponent<Light>();
            sun.type = LightType.Directional; sun.intensity = Look.SunEnergy; sun.color = Look.SunColor;
            sun.shadows = LightShadows.Hard;
            sun.transform.rotation = Quaternion.Euler(Look.SunAngles);
            RenderSettings.sun = sun;

            var player = new GameObject("Player") { tag = "Player" };
            var body = player.AddComponent<CharacterController>();
            body.skinWidth = 0.02f; body.height = FirstPersonPlayer.Tall; body.radius = FirstPersonPlayer.Radius;
            body.center = new Vector3(0, body.height / 2 + body.skinWidth, 0);
            body.stepOffset = 0.1f; body.slopeLimit = 50; body.minMoveDistance = 0;
            var eyes = new GameObject("Eyes") { tag = "MainCamera" };
            eyes.transform.SetParent(player.transform, false);
            eyes.transform.localPosition = new Vector3(0, FirstPersonPlayer.EyeHeight, 0);
            var cam = eyes.AddComponent<Camera>();
            cam.clearFlags = CameraClearFlags.Skybox;
            cam.fieldOfView = 75; cam.nearClipPlane = 0.1f; cam.farClipPlane = 6000;
            eyes.AddComponent<AudioListener>();

            var world = new GameObject("World").AddComponent<WorldStreamer>(); var trees = world.gameObject.AddComponent<Trees>(); var kits = world.gameObject.AddComponent<Kits>();
            trees.Set(Pictures("TreeFar", "_Pictures", Gaps("tree_far", 1, 8)), Pictures("TreeLeaves", "_Leaves", Gaps("tree_leaves", 20, 16)), Pictures("TreeBark", "_Bark", Sheet("Assets/Michigan/Textures/tree_bark.jpg", 8, 4, 1, true)), eyes.transform);
            var plants = Gaps("plants", 8, 10);
            kits.Set(AssetDatabase.LoadAssetAtPath<TextAsset>("Assets/Michigan/Models/yard.bytes") ?? throw new Exception("Models/yard.bytes is missing"), Surfaced("Fence"), Net("FenceChain", 0), Net("FenceIron", 1), Net("FenceWire", 2),
                Keyed(Pictures("Hedge", "_Plants", plants, "Plant"), "_HEDGE"), Load($"{Settings}/Yard.mat", () => new Material(Find("Michigan/Yard"))), Pictures("Plant", "_Plants", plants));
            LayerNames();
            var skins = Gaps("furniture_color", 9, 57, " repeat raw"); var covers = Sheet("Assets/Michigan/Textures/small_covers.jpg", 8, 26, 4); var skinned = Pictures("Furniture", "_Skin", skins); skinned.SetTexture("_Cover", covers);
            var cellared = Keyed(Pictures("FurnitureCellar", "_Skin", skins, "Furniture"), "_CELLAR"); cellared.SetTexture("_Cover", covers);
            var sunny = Pictures("Store", "_Skin", skins); sunny.SetTexture("_Cover", covers); world.SetStores(sunny);
            var insides = world.gameObject.AddComponent<Insides>();
            insides.Set(world, Surfaced("Inside"), Keyed(Surfaced("InsideHoles", "Inside"), "_HOLES"), Keyed(Surfaced("InsideCellar", "Inside"), "_CELLAR"), Load($"{Settings}/Glass.mat", () => new Material(Find("Michigan/Glass"))),
                skinned, cellared, Load($"{Settings}/FurnitureShadow.mat", () => new Material(Find("Michigan/FurnitureShadow"))));
            var near = Ground("Terrain", false);
            world.Set(near, Ground("TerrainFar", true), Roads(), Water("Water", false), Water("WaterFar", true), Surfaced("Building"), Surfaced("Door"), Load($"{Settings}/PowerWire.mat", () => new Material(Find("Michigan/PowerWire"))), Laid("Drive", false), Laid("Boulder", true), Lettered("Sign", "signs"), Lettered("ShopName", "letters"), AssetDatabase.LoadAssetAtPath<TextAsset>("Assets/Michigan/Models/letters.bytes") ?? throw new Exception("Models/letters.bytes is missing"), Laid("FieldTops", true), Load($"{Settings}/Boardwalk.mat", () => new Material(Find("Michigan/Boardwalk"))), Keyed(Surfaced("BuildingOpen", "Building"), "_OPEN"), insides, trees, kits, player.transform);
            var cover = world.gameObject.AddComponent<GroundCover>();
            cover.Set(world, AssetDatabase.LoadAssetAtPath<TextAsset>("Assets/Michigan/Models/wild.bytes") ?? throw new Exception("Models/wild.bytes is missing"), Pictures("Wild", "_Plants", plants), Keyed(Load($"{Settings}/WildPlain.mat", () => new Material(Find("Michigan/Wild"))), "_PLAIN"));
            var walker = player.AddComponent<FirstPersonPlayer>();
            walker.Set(eyes.transform, world);

            // Hundreds of bodies: see ZombieBodies.
            var flesh = Load($"{Settings}/Zombie.mat", () => new Material(Find("Michigan/Zombie")));
            flesh.SetTexture("_Skins", Sheet("Assets/Michigan/Textures/zombie_skins.jpg", 3, 1, 1, true)); flesh.SetTexture("_Clothes", Sheet("Assets/Michigan/Textures/zombie_clothes.jpg", 16, 25, 1, true)); flesh.SetTexture("_Wear", Numbers("Assets/Michigan/Textures/zombie_wear.png"));
            EditorUtility.SetDirty(flesh);
            var zombies = new GameObject("Zombies").AddComponent<ZombieBodies>();
            zombies.Set(AssetDatabase.LoadAssetAtPath<TextAsset>("Assets/Michigan/Models/zombies.bytes") ?? throw new Exception("Models/zombies.bytes is missing"), flesh);
            var horde = zombies.gameObject.AddComponent<Zombies>(); horde.Set(world, walker);

            var readout = new GameObject("Performance readout").AddComponent<PerformanceReadout>();
            new GameObject("Game start").AddComponent<GameStart>().Set(walker, readout, world, horde);

            EditorSceneManager.SaveScene(scene, Scene);
            EditorBuildSettings.scenes = new[] { new EditorBuildSettingsScene(Scene, true) };
        }

        /// The player's own arms and what they hold (Fight/Hands).
        static void Fighting()
        {
            var own = Keyed(Keyed(Load("Assets/Michigan/Resources/OwnBody.mat", () => new Material(Find("Michigan/Zombie"))), "_INHAND"), "_OWN"); own.SetTexture("_Skins", Sheet("Assets/Michigan/Textures/person_skins.jpg", 2, 1, 1, true)); own.SetTexture("_Wear", Numbers("Assets/Michigan/Textures/zombie_wear.png")); EditorUtility.SetDirty(own);
            foreach (string id in new[] { "fire_axe", "shovel", "pry_bar", "pickaxe" })
            {
                var m = Keyed(Load($"Assets/Michigan/Resources/Tool_{id}.mat", () => new Material(Find("Michigan/HandTool"))), "_INHAND");
                m.SetTexture("_Paint", AssetDatabase.LoadAssetAtPath<Texture2D>($"Assets/Michigan/Textures/{id}_color.jpg") ?? throw new Exception(id + " has no picture")); m.SetTexture("_Relief", Numbers($"Assets/Michigan/Textures/{id}_relief.png")); EditorUtility.SetDirty(m);
            }
        }

        /// Guns, what burns at their muzzles, red dots and scopes: looked up by name, by PlayerGun and GunLooks.
        static void Guns()
        {
            var made = Keyed(Load("Assets/Michigan/Resources/Gun1911.mat", () => new Material(Find("Michigan/Gun"))), "_PAINTED"); made.SetTexture("_Paint", AssetDatabase.LoadAssetAtPath<Texture2D>("Assets/Michigan/Textures/m1911_color.jpg") ?? throw new Exception("The pistol has no picture")); made.SetTexture("_Relief", Numbers("Assets/Michigan/Textures/m1911_relief.png")); EditorUtility.SetDirty(made);
            foreach (string n in new[] { "Gun", "Glow", "Reticle", "Scope" }) Load($"Assets/Michigan/Resources/{n}.mat", () => new Material(Find("Michigan/" + n)));
        }

        /// The small signs of the screen stay as sharp as they were drawn.
        static void Icons()
        {
            var i = (TextureImporter)AssetImporter.GetAtPath("Assets/Michigan/Resources/icons.png"); if (i.textureCompression == TextureImporterCompression.Uncompressed && i.npotScale == TextureImporterNPOTScale.None) return;
            i.textureCompression = TextureImporterCompression.Uncompressed; i.npotScale = TextureImporterNPOTScale.None; i.mipmapEnabled = false; i.alphaIsTransparency = true; i.wrapMode = TextureWrapMode.Clamp; i.SaveAndReimport();
        }
        static Shader Find(string name) { var s = Shader.Find(name); return s ? s : throw new Exception("The shader " + name + " is missing"); }

        static Material Water(string name, bool far)
        {
            var m = Load($"{Settings}/{name}.mat", () => new Material(Find("Michigan/Water")));
            if (far) m.EnableKeyword("_FAR"); else m.DisableKeyword("_FAR");
            m.SetFloat("_Far", far ? 1 : 0);
            EditorUtility.SetDirty(m);
            return m;
        }

        /// Buildings and their doors.
        static Material Surfaced(string name, string shader = null)
        {
            var m = Load($"{Settings}/{name}.mat", () => new Material(Find("Michigan/" + (shader ?? name))));
            m.SetTexture("_Surface", Sheet("Assets/Michigan/Textures/surfaces.png", 12, 18, 4));
            EditorUtility.SetDirty(m);
            return m;
        }

        static Material Net(string name, float pattern)
        {
            var m = Load($"{Settings}/{name}.mat", () => new Material(Find("Michigan/FenceNet")));
            m.SetFloat("_Pattern", pattern); EditorUtility.SetDirty(m);
            return m;
        }

        static Material Keyed(Material m, string keyword) { m.EnableKeyword(keyword); EditorUtility.SetDirty(m); return m; }

        static void LayerNames()
        {
            var tags = new SerializedObject(AssetDatabase.LoadAllAssetsAtPath("ProjectSettings/TagManager.asset")[0]); var layers = Field(tags, "layers");
            layers.GetArrayElementAtIndex(Kit.SeeThroughLayer).stringValue = "See-through"; layers.GetArrayElementAtIndex(Kit.BoardsLayer).stringValue = "Boards";
            tags.ApplyModifiedPropertiesWithoutUndo();
        }

        static Material Pictures(string name, string slot, Texture2DArray pictures, string shader = null)
        {
            var m = Load($"{Settings}/{name}.mat", () => new Material(Find("Michigan/" + (shader ?? name))));
            m.SetTexture(slot, pictures);
            EditorUtility.SetDirty(m);
            return m;
        }

        /// Pictures with gaps, see PictureSheet.
        static Texture2DArray Gaps(string name, int columns, int rows, string more = "")
        {
            string path = $"Assets/Michigan/Textures/Sheets/{name}.sheet", size = $"{columns} {rows}{more}\n";
            if (!File.Exists(path) || File.ReadAllText(path) != size) { File.WriteAllText(path, size); AssetDatabase.ImportAsset(path); }
            // (Unity may remember that it could not make it the last time.)
            if (!AssetDatabase.LoadAssetAtPath<Texture2DArray>(path)) AssetDatabase.ImportAsset(path, ImportAssetOptions.ForceUpdate | ImportAssetOptions.ForceSynchronousImport);
            return AssetDatabase.LoadAssetAtPath<Texture2DArray>(path) ?? throw new Exception(path + " is no texture array");
        }

        static Material Roads()
        {
            var m = Load($"{Settings}/Road.mat", () => new Material(Find("Michigan/Road")));
            m.SetTexture("_Ground", GroundTextures());
            EditorUtility.SetDirty(m);
            return m;
        }

        /// Driveways and beds; boulders.
        static Material Laid(string name, bool noise)
        {
            var m = Load($"{Settings}/{name}.mat", () => new Material(Find("Michigan/" + name)));
            m.SetTexture("_Ground", GroundTextures());
            if (noise) m.SetTexture("_Noise", Noise());
            EditorUtility.SetDirty(m);
            return m;
        }

        /// Signs: one picture says how much ink there is.
        static Material Lettered(string name, string picture)
        {
            string path = $"Assets/Michigan/Textures/{picture}.png"; var import = AssetImporter.GetAtPath(path) as TextureImporter ?? throw new Exception(path + " is missing");
            if (import.sRGBTexture || import.anisoLevel != 4)
            {
                import.sRGBTexture = false; import.mipmapEnabled = true; import.wrapMode = TextureWrapMode.Clamp; import.filterMode = FilterMode.Bilinear; import.anisoLevel = 4; import.npotScale = TextureImporterNPOTScale.None; import.alphaSource = TextureImporterAlphaSource.None;
                import.SetPlatformTextureSettings(new TextureImporterPlatformSettings { name = "Android", overridden = true, maxTextureSize = 2048, format = TextureImporterFormat.ASTC_4x4 });
                import.SetPlatformTextureSettings(new TextureImporterPlatformSettings { name = "Standalone", overridden = true, maxTextureSize = 2048, format = TextureImporterFormat.BC7 });
                import.SaveAndReimport();
            }
            var m = Load($"{Settings}/{name}.mat", () => new Material(Find("Michigan/" + name)));
            m.SetTexture("_Letters", AssetDatabase.LoadAssetAtPath<Texture2D>(path)); EditorUtility.SetDirty(m);
            return m;
        }

        static Material Ground(string name, bool far)
        {
            var m = Load($"{Settings}/{name}.mat", () => new Material(Find("Michigan/Terrain")));
            m.SetFloat("_Far", far ? 1 : 0);
            if (far) m.EnableKeyword("_FAR"); else m.DisableKeyword("_FAR");
            m.SetTexture("_Ground", GroundTextures());
            m.SetTexture("_Noise", Noise());
            EditorUtility.SetDirty(m);
            return m;
        }

        /// The Godot game's ground.jpg.
        public static Texture2DArray GroundTextures() => Sheet("Assets/Michigan/Textures/ground.jpg", 6, 9, 1);

        /// Pictures on one sheet, blended as they are (sRGB numbers), so not marked as colour unless the shader wants linear light.
        static Texture2DArray Sheet(string path, int columns, int rows, int aniso, bool color = false)
        {
            var import = (TextureImporter)AssetImporter.GetAtPath(path);
            if (import.textureShape != TextureImporterShape.Texture2DArray || import.sRGBTexture != color)
            {
                import.textureShape = TextureImporterShape.Texture2DArray;
                var s = new TextureImporterSettings();
                import.ReadTextureSettings(s);
                s.flipbookColumns = columns; s.flipbookRows = rows;
                import.SetTextureSettings(s);
                import.sRGBTexture = color; import.mipmapEnabled = true; import.maxTextureSize = 8192;
                import.wrapMode = TextureWrapMode.Repeat; import.filterMode = FilterMode.Bilinear; import.anisoLevel = aniso;
                import.npotScale = TextureImporterNPOTScale.None;
                import.SetPlatformTextureSettings(new TextureImporterPlatformSettings { name = "Android", overridden = true, maxTextureSize = 8192, format = TextureImporterFormat.ASTC_4x4 });
                import.SetPlatformTextureSettings(new TextureImporterPlatformSettings { name = "Standalone", overridden = true, maxTextureSize = 8192, format = TextureImporterFormat.BC7 });
                import.SaveAndReimport();
            }
            return AssetDatabase.LoadAssetAtPath<Texture2DArray>(path) ?? throw new Exception(path + " is no texture array");
        }

        /// A picture that holds numbers and no colours, and repeats.
        static Texture2D Numbers(string path)
        {
            var import = AssetImporter.GetAtPath(path) as TextureImporter ?? throw new Exception(path + " is missing");
            if (import.sRGBTexture) { import.sRGBTexture = false; import.mipmapEnabled = true; import.wrapMode = TextureWrapMode.Repeat; import.filterMode = FilterMode.Bilinear; import.SaveAndReimport(); }
            return AssetDatabase.LoadAssetAtPath<Texture2D>(path);
        }

        /// Soft noise that repeats, from dark to light (world_assets.gd: 256 pixels, frequency 0.02, 4 octaves).
        static Texture2D Noise()
        {
            string png = "Assets/Michigan/Textures/noise.png";
            if (!File.Exists(png))
            {
                const int n = 256, skirt = 26;
                var noise = new SimplexNoise(0, 0.02f, 4);
                var v = new float[n * n]; float low = 9, high = -9;
                // Near its right and lower edge it goes over into what lies before the left and upper one.
                float Side(int a) => Mathf.SmoothStep(0, 1, (a - (n - skirt)) / (float)skirt);
                for (int y = 0; y < n; y++)
                for (int x = 0; x < n; x++)
                {
                    float a = Mathf.Lerp(noise.At(x, y), noise.At(x - n, y), Side(x)), b = Mathf.Lerp(noise.At(x, y - n), noise.At(x - n, y - n), Side(x));
                    float e = v[y * n + x] = Mathf.Lerp(a, b, Side(y));
                    low = Mathf.Min(low, e); high = Mathf.Max(high, e);
                }
                var t = new Texture2D(n, n, TextureFormat.RGB24, false);
                for (int i = 0; i < v.Length; i++) { float e = (v[i] - low) / (high - low); t.SetPixel(i % n, i / n, new Color(e, e, e)); }
                File.WriteAllBytes(png, t.EncodeToPNG());
                UnityEngine.Object.DestroyImmediate(t);
                AssetDatabase.ImportAsset(png);
                var import = (TextureImporter)AssetImporter.GetAtPath(png);
                import.sRGBTexture = false; import.wrapMode = TextureWrapMode.Repeat; import.mipmapEnabled = true;
                import.textureCompression = TextureImporterCompression.Uncompressed;
                import.SaveAndReimport();
            }
            return AssetDatabase.LoadAssetAtPath<Texture2D>(png);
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
