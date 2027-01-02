using UnityEngine;
using UnityEngine.InputSystem;
using UnityEngine.UI;

namespace Michigan
{
    /// What the screen shows of what is in the hands (main.gd, scope_view.gd): the rounds left at the bottom right, the crosshair, and the picture in a rifle scope.
    public sealed class GunHud : MonoBehaviour
    {
        static readonly int markId = Shader.PropertyToID("_Mark"), sizeId = Shader.PropertyToID("_Size"), whereId = Shader.PropertyToID("_Where"), milId = Shader.PropertyToID("_Mil"), radiusId = Shader.PropertyToID("_Radius");
        Survivor of; Hands hands; Text ammo; GameObject cross; RawImage scope; Material glass; float timer; Camera eye;
        public string Says => ammo.gameObject.activeSelf ? ammo.text : ""; public bool Scoped => scope.gameObject.activeSelf;

        public static GunHud Add(Survivor s, Hands h) { var o = new GameObject("Gun hud").AddComponent<GunHud>(); o.of = s; o.hands = h; o.Make(); return o; }
        void OnDestroy() { if (glass) Destroy(glass); }

        void Make()
        {
            Ui.Canvas(gameObject, 90); scope = new GameObject("Scope").AddComponent<RawImage>(); scope.transform.SetParent(transform, false); scope.raycastTarget = false; Ui.Fill(scope.rectTransform); var made = Resources.Load<Material>("Scope"); if (made) scope.material = glass = new Material(made); scope.gameObject.SetActive(false);
            ammo = Ui.Write(transform, 0, 0, 900, 110, 40, Ui.Plain, TextAnchor.LowerRight); Ui.Pin(ammo.rectTransform, 1, 0, -40, 36); Ui.Edge(ammo); cross = Ui.Area(transform, "Crosshair", 0, 0, 2, 2).gameObject; Ui.Pin((RectTransform)cross.transform, 0.5f, 0.5f, 0, 0);
            foreach (bool dark in new[] { true, false }) foreach (var d in new[] { Vector2.up, Vector2.down, Vector2.left, Vector2.right }) { float l = dark ? 12 : 10, w = dark ? 5 : 2; var b = Ui.Box(cross.transform, "Line", 0, 0, d.x != 0 ? l : w, d.x != 0 ? w : l, dark ? new Color(0, 0, 0, 0.5f) : new Color(1, 1, 1, 0.85f)); Ui.Pin(b.rectTransform, 0.5f, 0.5f, d.x * 15, d.y * 15); }
        }

        void LateUpdate()
        {
            var g = hands.Gun; bool busy = of.Health.Dead || of.Player.Frozen || of.Player.Flying || of.Player.Climbing, gun = g.Out && !busy, tool = hands.Held != null && !busy, looks = gun && g.Scoped; ammo.gameObject.SetActive(gun || tool); cross.SetActive(tool || gun && !g.Reloading && !g.Filling && (g.Aim < 0.5f || of.Player.ThirdPerson));
            if ((timer -= Time.deltaTime) <= 0) { timer = 0.1f; if (gun) ammo.text = g.Says(Gamepad.current != null); else if (tool) ammo.text = Items.Title(Items.Make(hands.Held.Id)); }
            if (scope.gameObject.activeSelf != looks) scope.gameObject.SetActive(looks); if (!looks || !glass) return; if (!eye) eye = of.Player.Eyes.GetComponent<Camera>();
            float high = Screen.height, per = high * 0.5f / Mathf.Tan(eye.fieldOfView * 0.5f * Mathf.Deg2Rad), far = high * 0.46f; string mark = g.Model.Plan.Optic.Mark; var w = g.Wander; var at = Vector2.ClampMagnitude(new Vector2(-Mathf.Tan(w.x), -Mathf.Tan(w.y)) * per, far * 0.8f);
            glass.SetFloat(markId, mark switch { "mil" => 1, "chevron" => 2, "circle" => 3, _ => 0 }); glass.SetVector(sizeId, new Vector4(Screen.width, high, 0, 0)); glass.SetVector(whereId, at); glass.SetFloat(milId, per * 0.001f * (mark is "chevron" or "circle" ? 2.4f : 1)); glass.SetFloat(radiusId, far);      // (those are drawn bigger than they are, to be seen on a small screen)
        }
    }
}
