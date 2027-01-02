using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Rendering;

namespace Michigan
{
    /// Draws the small things that stand outside (Kit): all of one kind in a piece of a tile at once, from one buffer for each tile
    /// that a worker filled. Every kind is seen up to a distance of its own.
    public sealed class Kits : MonoBehaviour
    {
        const float Every = 0.1f, Moved = 8;               // seconds, metres: which pieces are near is looked up again after this
        const float ShadowReach = 220 + 110;               // farther pieces throw no shadow that is drawn

        [SerializeField] TextAsset models;
        [SerializeField] Material fence, chain, iron, wire, hedge, yard, plant;

        /// The things of a tile.
        public sealed class Stock { internal Transform Tile; internal GraphicsBuffer Buffer; internal KitWork.Chunk[] Chunks; internal readonly List<int> Near = new List<int>(); }

        static readonly Section Cost = Sections.Get("Kits");
        static readonly int partsId = Shader.PropertyToID("_Parts"), firstId = Shader.PropertyToID("_First"), tileId = Shader.PropertyToID("_Tile");
        readonly List<Stock> stocks = new List<Stock>(); readonly Plane[] sides = new Plane[6];
        KitModels all; MaterialPropertyBlock block; float looked = -9; Vector3 from; bool draws; int warm; GraphicsBuffer nothing;

        public int Drawn { get; private set; }             // things handed to the graphics chip in the last frame
        public int Calls { get; private set; }             // ... and in how many draws

        /// How far each kind reaches from its foot, for the workers (KitWork.Of).
        public float[] Reach { get; private set; }

        /// For the set-up script, which builds the scene.
        public void Set(TextAsset models_, Material fence_, Material chain_, Material iron_, Material wire_, Material hedge_, Material yard_, Material plant_)
        {
            models = models_; fence = fence_; chain = chain_; iron = iron_; wire = wire_; hedge = hedge_; yard = yard_; plant = plant_;
        }

        public void Open()
        {
            draws = SystemInfo.graphicsDeviceType != GraphicsDeviceType.Null; Reach = KitModels.ReachOf(models.bytes);
            if (!draws) return;
            all = new KitModels(models.bytes); block = new MaterialPropertyBlock(); warm = 5;
            nothing = new GraphicsBuffer(GraphicsBuffer.Target.Structured, 1, 80); nothing.SetData(new KitWork.Instance[1]);
            RenderPipelineManager.beginCameraRendering += Draw;
        }

        /// Give the result to Remove() when the tile goes.
        public Stock Add(Transform tile, KitWork w)
        {
            var s = new Stock { Tile = tile, Chunks = w.Chunks };
            if (draws) { s.Buffer = new GraphicsBuffer(GraphicsBuffer.Target.Structured, GraphicsBuffer.UsageFlags.None, w.Parts.Length, 80); s.Buffer.SetData(w.Parts); }
            stocks.Add(s); looked = -9;
            return s;
        }

        /// Puts one of its things somewhere else (or the like).
        public void Change(Stock s, int part, in KitPart to) { if (s?.Buffer == null) return; one[0] = KitWork.Of(to); s.Buffer.SetData(one, 0, part, 1); }
        readonly KitWork.Instance[] one = new KitWork.Instance[1];

        public void Remove(Stock s) { if (s != null && stocks.Remove(s)) s.Buffer?.Dispose(); }

        Material For(KitModels.Look look, int kind)
        {
            switch (look)
            {
                case KitModels.Look.Fence: return fence;
                case KitModels.Look.Hedge: return hedge;
                case KitModels.Look.Yard: return yard;
                case KitModels.Look.Plant: return plant;
            }
            kind %= Kit.Gate;
            return kind == Kit.Iron ? iron : kind == Kit.Wire ? wire : chain;
        }

        void LookAround(Vector3 eye)
        {
            if (Time.unscaledTime - looked < Every && (eye - from).sqrMagnitude < Moved * Moved) return;
            looked = Time.unscaledTime; from = eye;
            foreach (var s in stocks)
            {
                s.Near.Clear(); var p = eye - s.Tile.position;
                for (int k = 0; k < s.Chunks.Length; k++) { float d = Kit.View(s.Chunks[k].Kind); if ((s.Chunks[k].Bounds.center - p).sqrMagnitude < d * d) s.Near.Add(k); }
            }
        }

        void Draw(ScriptableRenderContext context, Camera camera)
        {
            if (camera.cameraType == CameraType.Preview) return;
            using (Cost.Measure())
            {
                Vector3 eye = camera.transform.position; Drawn = Calls = 0;
                LookAround(eye);
                if (warm > 0) { warm--; Warm(camera, eye); }
                GeometryUtility.CalculateFrustumPlanes(camera, sides);
                foreach (var s in stocks)
                {
                    if (s.Buffer == null || s.Near.Count == 0) continue;
                    var at = s.Tile.position; bool set = false;
                    for (int q = 0; q < s.Near.Count;)
                    {
                        // Pieces of a kind that lie next to each other in the buffer are one draw.
                        var c = s.Chunks[s.Near[q]]; bool shades = Kit.Shadow(c.Kind), shadow = false, any = false; int count = 0, start = 0; Bounds b = default;
                        for (; q < s.Near.Count; q++)
                        {
                            var n = s.Chunks[s.Near[q]];
                            if (n.Kind != c.Kind || any && n.Start != start + count) break;
                            var box = n.Bounds; box.center += at;
                            bool near = shades && (box.center - eye).sqrMagnitude < ShadowReach * ShadowReach;
                            if (!near && !GeometryUtility.TestPlanesAABB(sides, box)) { if (any) { q++; break; } continue; }
                            if (any) b.Encapsulate(box); else { b = box; start = n.Start; any = true; }
                            count += n.Count; shadow |= near;
                        }
                        if (!any) continue;
                        if (!set) { block.Clear(); block.SetBuffer(partsId, s.Buffer); block.SetVector(tileId, at); set = true; }
                        block.SetInteger(firstId, start);
                        foreach (var l in all.Layers[c.Kind])
                        {
                            var p = new RenderParams(For(l.Look, c.Kind)) { camera = camera, worldBounds = b, matProps = block, receiveShadows = true, shadowCastingMode = shadow && l.Look != KitModels.Look.Net ? ShadowCastingMode.On : ShadowCastingMode.Off };
                            Graphics.RenderMeshPrimitives(p, l.Mesh, 0, count); Calls++;
                        }
                        Drawn += count;
                    }
                }
            }
        }

        /// The graphics driver prepares a way of drawing when it is first used: better in the first frames than when the first fence comes in sight.
        void Warm(Camera camera, Vector3 eye)
        {
            block.Clear(); block.SetBuffer(partsId, nothing); block.SetVector(tileId, eye + camera.transform.forward); block.SetInteger(firstId, 0);
            foreach (int kind in new[] { Kit.Chain, Kit.Iron, Kit.Wire, Kit.Hedge, Kit.Yard, Kit.Yard + Kit.Bush })
                foreach (var l in all.Layers[kind])
                {
                    var p = new RenderParams(For(l.Look, kind)) { camera = camera, worldBounds = new Bounds(eye + camera.transform.forward, Vector3.one), matProps = block, receiveShadows = true, shadowCastingMode = l.Look == KitModels.Look.Net ? ShadowCastingMode.Off : ShadowCastingMode.On };
                    Graphics.RenderMeshPrimitives(p, l.Mesh, 0, 1);
                }
        }

        void OnDestroy()
        {
            RenderPipelineManager.beginCameraRendering -= Draw;
            foreach (var s in stocks) s.Buffer?.Dispose();
            nothing?.Dispose(); all?.Drop();
        }
    }
}
