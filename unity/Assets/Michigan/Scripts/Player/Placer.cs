using UnityEngine;
using UnityEngine.InputSystem;

namespace Michigan
{
    /// Putting down something one carries (placer.gd): it shows where one looks, on the floor, a table, a shelf or, if it can hang, on a wall. It stays there.
    ///   A, RT or left click   put it down     L1 and R1, or Q and Tab   turn it     B, X or Esc   keep it
    public sealed class Placer : MonoBehaviour
    {
        const float Reach = 2.3f, Turn = 137.5f, Step = 15; const int Solid = ~(1 << 2);      // metres from the eyes; degrees a second, and for a tap
        Searcher on; Material look; readonly InputActionMap map = new InputActionMap("Placer"); InputAction yes, no, left, right; GameObject ghost; float turn, held, asleep; bool can; Vector3 at; Quaternion way;
        /// What stands there afterwards: a tent for a packed one.
        Item stands; bool big;
        public Item Item { get; private set; } public bool IsOpen => Item != null; public string Prompt { get; private set; } = ""; public bool Can => can;

        public static Placer Add(Searcher s, Material look) { var o = new GameObject("Placer").AddComponent<Placer>(); o.on = s; o.look = look; return o; }
        void Awake()
        {
            InputAction B(string n, params string[] b) { var a = map.AddAction(n, InputActionType.Button); foreach (string x in b) a.AddBinding(x); return a; }
            yes = B("Put", "<Gamepad>/buttonSouth", "<Gamepad>/rightTrigger", "<Mouse>/leftButton"); no = B("Keep", "<Gamepad>/buttonEast", "<Gamepad>/buttonWest", "<Keyboard>/escape");
            left = B("Left", "<Gamepad>/leftShoulder", "<Keyboard>/q"); right = B("Right", "<Gamepad>/rightShoulder", "<Keyboard>/tab"); map.Enable();
        }
        void OnDestroy() => map.Dispose();

        public void Begin(Item it)
        {
            Stop(); Item = it; stands = Gear.SetsUp(it.Id) != "" ? Gear.SetUp(it) : it; var size = Laid.Look(stands).Size; big = System.Math.Max(size.X, size.Z) > 2.2; turn = 0; asleep = 0.2f; ghost = new GameObject("To put down"); ghost.AddComponent<MeshFilter>().sharedMesh = on.Stash.Laid.MeshOf(stands); var r = ghost.AddComponent<MeshRenderer>(); r.sharedMaterial = look; r.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off; Aim();
        }

        public void Stop() { Item = null; Prompt = ""; if (ghost) Destroy(ghost); ghost = null; on.Player.NoJump = false; }

        void Update()
        {
            if (Item == null) return;
            on.Player.NoJump = true; asleep -= Time.deltaTime; if (on.Player.Flying || on.Player.Climbing || !on.Stash.Carry.List.Exists(o => ReferenceEquals(o, Item))) { Stop(); return; }
            int by = (right.IsPressed() ? 1 : 0) - (left.IsPressed() ? 1 : 0); if (right.WasPressedThisFrame() || left.WasPressedThisFrame()) { turn += by * Step; held = 0; } else if (by != 0 && (held += Time.deltaTime) > 0.25f) turn += by * Turn * Time.deltaTime;
            Aim(); if (asleep > 0) return;
            if (no.WasPressedThisFrame()) Stop(); else if (yes.WasPressedThisFrame()) Put();
        }

        public bool Put()
        {
            if (!can) return false;
            var it = Item; if (stands != it && it.N > 1) { it.N--; on.Stash.Carry.Tell(); } else on.Stash.Carry.TakeOut(it); if (stands == it) Lighters.LetGo(it); else Sounds.Here("rustle", -12); on.Stash.Laid.Put(stands, at, way); Stop(); return true;
        }

        void Aim()
        {
            var eye = on.Player.Eyes; string why = Spot(eye.position, eye.forward); can = why == ""; bool pad = Gamepad.current != null;
            var m = Laid.Look(stands); var s = m.Size; ghost.SetActive(can || Mathf.Max((float)s.X, (float)s.Y, (float)s.Z) < 0.6f);
            if (can) ghost.transform.SetPositionAndRotation(at, way); else ghost.transform.SetPositionAndRotation(eye.position + eye.forward * 1.1f + Vector3.down * (float)(s.Y * 0.5), Quaternion.Euler(0, eye.eulerAngles.y + turn, 0));
            Prompt = (can ? Stars.Sign(Item) + "  " + Items.Title(Item) : why) + (pad ? "\nA   Put it here      L1  R1   Turn      B   Keep it" : "\nClick   Put it here      Q  Tab   Turn      Esc   Keep it");
        }

        static bool Meet(Vector3 from, Vector3 dir, float far, out RaycastHit hit) => Physics.Raycast(from, dir, out hit, far, Solid, QueryTriggerInteraction.Ignore);

        string Spot(Vector3 eye, Vector3 dir)
        {
            way = Quaternion.Euler(0, on.Player.Eyes.eulerAngles.y + turn, 0); var m = Laid.Look(stands); var size = m.Size; RaycastHit hit;
            if (big)
            {
                // A tent goes in front of the feet.
                var ahead = Quaternion.Euler(0, on.Player.Eyes.eulerAngles.y, 0) * Vector3.forward; float deep = Mathf.Max((float)size.X, (float)size.Z) * 0.5f + 0.6f; if (!Meet(eye + ahead * deep, Vector3.down, 3.4f, out hit)) return "There is nothing to put it on";
            }
            else
            if (!Meet(eye, dir, Reach, out hit) && !Meet(eye + dir * Reach, Vector3.down, 2.2f, out hit)) return "Too far away";
            if (Mathf.Abs(hit.normal.y) < 0.35f)
            {
                var o = new Vector3(hit.normal.x, 0, hit.normal.z).normalized;
                if (Items.Is(Item.Id, "wall")) { way = Quaternion.LookRotation(-o); at = hit.point + Vector3.down * (float)((m.Low.Y + m.High.Y) * 0.5) + o * (float)(0.004 - m.Low.Z); return ""; }
                // Before the wall, and down from there.
                float thick = Mathf.Abs(Vector3.Dot(way * Vector3.right, o)) * (float)size.X * 0.5f + Mathf.Abs(Vector3.Dot(way * Vector3.forward, o)) * (float)size.Z * 0.5f;
                if (!Meet(hit.point + o * (thick + 0.012f), Vector3.down, 2.6f, out hit)) return "There is nothing to put it on";
            }
            else if (hit.normal.y < 0 && !Meet(hit.point + Vector3.down * 0.05f, Vector3.down, 3.2f, out hit)) return "There is nothing to put it on";
            if (hit.normal.y < 0.64f) return "Too steep";
            var turned = way * new Vector3((float)(m.Low.X + m.High.X) * 0.5f, 0, (float)-(m.Low.Z + m.High.Z) * 0.5f); at = hit.point - turned - Vector3.up * (float)m.Low.Y;
            // It keeps off walls, and must not stick in what stands there.
            bool lies = stands != Item; float up = lies ? Mathf.Min((float)size.Y * 0.5f, 0.35f) : 0;          // (uneven ground does not matter to a tent)
            var half = Vector3.Max(new Vector3((float)size.X, (float)size.Y, (float)size.Z) * 0.5f - Vector3.one * 0.015f, Vector3.one * 0.004f); var mid = hit.point + Vector3.up * ((float)size.Y * 0.5f + 0.012f); var push = Vector3.zero;
            if (lies) { half = new Vector3(half.x * 0.96f, Mathf.Max(((float)size.Y - up) * 0.5f - 0.02f, 0.004f), half.z * 0.96f); mid = hit.point + Vector3.up * (up + half.y + 0.02f); }
            if (!big) foreach (var (d, h) in new[] { (way * Vector3.right, size.X), (way * Vector3.left, size.X), (way * Vector3.forward, size.Z), (way * Vector3.back, size.Z) })
                if (Meet(mid, d, (float)h * 0.5f + 0.01f, out var side) && side.collider.gameObject != on.Player.gameObject) push -= d * ((float)h * 0.5f + 0.01f - side.distance);
            mid += push; at += push;
            int n = Physics.OverlapBoxNonAlloc(mid, half, touched, way, Solid, QueryTriggerInteraction.Ignore); for (int k = 0; k < n; k++) if (touched[k].gameObject != on.Player.gameObject) return "There is no room";
            return push == Vector3.zero || lies || Physics.Raycast(mid, Vector3.down, half.y + 0.06f, Solid, QueryTriggerInteraction.Ignore) ? "" : "There is no room";
        }
        static readonly Collider[] touched = new Collider[16];
    }
}
