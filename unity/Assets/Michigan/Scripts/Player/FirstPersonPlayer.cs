using UnityEngine;

namespace Michigan
{
    /// The player on foot, with the numbers of the Godot game (player.gd): walks, sprints, sneaks, jumps, looks round, and
    /// flies to get about. The camera is a child at eye height.
    [RequireComponent(typeof(CharacterController))]
    public sealed class FirstPersonPlayer : MonoBehaviour
    {
        public const float EyeHeight = 1.65f, Tall = 1.8f, Radius = 0.35f;
        public const float WalkSpeed = 4.5f, SprintSpeed = 8f, SneakSpeed = 1.7f;   // metres a second
        public const float SneakLow = 0.55f;       // how much lower the head is then
        public const float FlySpeed = 40f, FlyFast = 400f;
        public const float Jump = 5f, Gravity = 18f;
        public const float StickLook = 2.6f;       // radians a second with the stick all the way
        const float MouseLook = 0.0025f;           // radians for one step of the mouse
        const float SteepestLook = 1.5f;           // radians up and down
        const float SteepestWalk = 50f;            // degrees

        [SerializeField] Transform eyes;
        [SerializeField] WorldStreamer world;

        static readonly Section Cost = Sections.Get("Player");
        PlayerControls controls;
        CharacterController body;
        float up, yaw, pitch, stoop, lift, liftTo, liftIn; bool jumping;

        /// A menu is open, or the hands do something: stands still and doesn't look round.
        /// The button for jumping means something else now.
        public bool NoJump;
        public bool Frozen { get => frozen; set { frozen = value; if (value) controls.Forget(); } }
        bool frozen;

        /// For checks that walk by themselves: used in place of the left stick, unless it is zero.
        public Vector2 AutoMove; public bool AutoSprint;

        public bool OnGround => body.isGrounded;
        public Vector3 Velocity => Flying ? Vector3.zero : body.velocity;
        /// What is left of the way one wants to go, with those who stand there: from where, which way.
        public System.Func<Vector3, Vector3, Vector3> Press;
        public bool Sprinting { get; private set; }
        public bool Sneaking { get; private set; }
        public bool Flying { get; private set; }
        /// Seen from behind (Behind): holding R3, or V.
        [System.NonSerialized] public bool ThirdPerson; public float Stoop => stoop;
        /// Whose body this is: how fast and how high it can go now. Null: as in full health.
        public Survivor Body;
        /// Down on the ground, at this speed.
        public event System.Action<float> Landed;
        float fallen, downward;
        /// Something turns the head: radians to the left and up.
        public void Nudge(Vector2 by) { yaw -= by.x; pitch = Mathf.Clamp(pitch - by.y, -SteepestLook, SteepestLook); Turn(); }
        /// How far they have sunk to the ground, 0 to 1.
        public void Fallen(float f) { fallen = f; Turn(); eyes.localPosition = Vector3.Lerp(new Vector3(0, EyeHeight + lift - stoop, 0), new Vector3(0.15f, 0.24f, 0), f); }
        void Turn() { transform.localRotation = Quaternion.Euler(0, yaw * Mathf.Rad2Deg, 0); eyes.localRotation = Quaternion.Euler(Mathf.Lerp(pitch - Kick, -0.12f, fallen) * Mathf.Rad2Deg, 0, fallen * 1.25f * Mathf.Rad2Deg); }
        public Transform Eyes => eyes;
        /// A blow or a shot throws the view up by so much, in radians; what the hands do slows the feet; how much higher the eyes are on a road.
        [System.NonSerialized] public float Kick, Slow = 1, LookRate = 1, MouseRate = 1; public float Lift => lift;

        /// For the set-up script, which builds the scene.
        public void Set(Transform e, WorldStreamer w) { eyes = e; world = w; }

        void Awake() { gameObject.layer = 2; body = GetComponent<CharacterController>(); controls = new PlayerControls(); yaw = transform.eulerAngles.y * Mathf.Deg2Rad; }
        void Start() { if (world) world.OriginShifted += ShiftClimb; }
        void OnEnable() => controls.Enable();
        void OnDisable() => controls.Disable();
        void OnDestroy() { controls.Dispose(); if (world) world.OriginShifted -= ShiftClimb; }

        const float LongestWait = 10; float waits;
        /// Puts the player somewhere else, feet first. They hang there until the ground and the house are loaded, or they would fall past its floor.
        public void Place(Vector3 at)
        {
            EndClimb(); transform.position = at;
            up = downward = 0; jumping = false; waits = LongestWait;
            Physics.SyncTransforms();
        }

        public void SetLook(float yawDegrees, float pitchDegrees) { yaw = yawDegrees * Mathf.Deg2Rad; pitch = -pitchDegrees * Mathf.Deg2Rad; }

        public void SetFlying(bool on) { Flying = on; Sneaking = false; up = 0; jumping = false; Physics.SyncTransforms(); }

        void Update()
        {
            using (Cost.Measure())
            {
                float dt = Time.deltaTime;
                if (climb != null) { ClimbOn(dt); return; }
                if (frozen) { Sprinting = false; return; }
                Look(dt);
                if (controls.FlyPressed(Flying, dt)) SetFlying(!Flying); if (controls.ViewPressed(dt) && !Flying) ThirdPerson = !ThirdPerson;
                Vector2 stick = AutoMove != Vector2.zero ? AutoMove : controls.Move;
                if (Flying) Fly(stick, dt); else Walk(stick, dt);
                Duck(dt);
                Raise(dt);
            }
        }

        void Look(float dt)
        {
            Vector2 turn = controls.StickLook * (StickLook * dt * LookRate);
            if (Cursor.lockState == CursorLockMode.Locked) turn += controls.MouseLook * (MouseLook * MouseRate);
            yaw += turn.x;
            pitch = Mathf.Clamp(pitch - turn.y, -SteepestLook, SteepestLook);
            Turn();
        }

        // ------------------------------------------------------------ through windows and over fences

        static readonly float[] climbTimes = { 0, 0.45f, 0.85f, 1.3f };      // when the head is at each place of the path
        ClimbWay climb; readonly Vector3[] path = new Vector3[4]; float climbed, fromYaw, fromPitch;

        public bool Climbing => climb != null;

        /// Up to a hole, over its lower edge and down on the other side.
        public void Climb(ClimbWay way)
        {
            // From high up, let go below the sill and fall the rest.
            var feet = way.Feet; feet.y = Mathf.Max(feet.y, way.Low - 1.4f); var eye = Vector3.up * EyeHeight;
            climb = way; climbed = 0; fromYaw = yaw; fromPitch = pitch; path[0] = transform.position + eye; path[1] = way.Hole - way.Way * 0.30f; path[2] = way.Hole + way.Way * 0.25f; path[3] = feet + eye + Vector3.up * 0.02f;
            body.enabled = false; Sneaking = Sprinting = false; up = 0; jumping = false; if (Body) { Body.Exert(4, 12, 8); Body.Skills.Gain("nimble", 2); }
        }

        void ClimbOn(float dt)
        {
            climbed += Body ? dt * (float)Body.Able.Climb() : dt; int leg = 0;
            while (leg < 2 && climbed > climbTimes[leg + 1]) leg++;
            float f = Mathf.Clamp01((climbed - climbTimes[leg]) / (climbTimes[leg + 1] - climbTimes[leg])), turn = Mathf.SmoothStep(0, 1, climbed / 0.4f);
            transform.position = Vector3.Lerp(path[leg], path[leg + 1], leg == 1 ? f : leg == 0 ? f * (2 - f) : f * f * (3 - 2 * f)) - Vector3.up * EyeHeight;
            if (turn < 1) { yaw = Mathf.LerpAngle(fromYaw * Mathf.Rad2Deg, Mathf.Atan2(climb.Way.x, climb.Way.z) * Mathf.Rad2Deg, turn) * Mathf.Deg2Rad; pitch = Mathf.Lerp(fromPitch, 0.12f, turn); }
            transform.localRotation = Quaternion.Euler(0, yaw * Mathf.Rad2Deg, 0); eyes.localRotation = Quaternion.Euler(pitch * Mathf.Rad2Deg, 0, Mathf.Sin(Mathf.Clamp01(climbed / 1.3f) * Mathf.PI) * 0.10f * Mathf.Rad2Deg); eyes.localPosition = new Vector3(0, EyeHeight, 0);
            if (climbed >= climbTimes[3]) EndClimb();
        }

        void EndClimb() { if (climb == null) return; climb = null; Physics.SyncTransforms(); body.enabled = true; }

        void ShiftClimb(Vector3 by) { for (int k = 0; k < 4; k++) path[k] -= by; }

        /// Through everything, so that one can cross the map freely.
        void Fly(Vector2 stick, float dt)
        {
            Vector3 way = eyes.rotation * new Vector3(stick.x, 0, stick.y) + Vector3.up * controls.Rise;
            Vector3 at = transform.position + Vector3.ClampMagnitude(way, 1) * ((controls.FlyFaster || AutoSprint ? FlyFast : FlySpeed) * dt);
            float none = 0;
            transform.position = world ? world.Safe(at, ref none) : at;
            Sprinting = false;
        }

        void Walk(Vector2 stick, float dt)
        {
            bool moves = stick.magnitude > 0.3f;
            if (controls.SneakPressed) Sneaking = !Sneaking;
            if (Sneaking && moves && controls.SprintPressed) Sneaking = false;
            Sprinting = (controls.SprintHeld || AutoSprint) && !Sneaking && moves && (!Body || Body.Able.CanSprint());
            float speed = (Sprinting ? SprintSpeed : Sneaking ? SneakSpeed : WalkSpeed) * (Body ? (float)(Sprinting ? Body.Able.Sprint() : Body.Able.Walk()) : 1) * Slow;
            Vector3 flat = transform.rotation * new Vector3(stick.x, 0, stick.y) * speed;

            if (waits > 0) { waits -= dt; if (!world || world.Stands(transform.position)) waits = 0; else { up = downward = 0; return; } }
            if (Press != null) flat = Press(transform.position, flat);
            float push = 0;
            if (body.isGrounded)
            {
                if (downward > 1) Landed?.Invoke(downward); downward = 0; up = 0; jumping = false; if (climb != null) return;
                if (controls.JumpPressed && !NoJump)
                {
                    if (Sneaking) Sneaking = false;        // up first
                    else
                    {
                        var over = GateLeaves.Over(transform.position, transform.forward);
                        if (over != null) { Climb(over); return; }
                        up = Jump * (Body ? (float)Body.Able.Jump() : 1); jumping = true; if (Body) Body.Exert(1.5, 1, 2);
                    }
                }
                // Down slopes the feet stay on the ground.
                if (!jumping) push = Mathf.Min(speed * stick.magnitude * Mathf.Tan(SteepestWalk * Mathf.Deg2Rad) + 1, 0.6f / dt);
            }
            else { up -= Gravity * dt; downward = Mathf.Max(-up, 0); }

            if (world)
            {
                // Not down into a place whose ground isn't loaded yet.
                Vector3 at = transform.position, safe = world.Safe(at, ref up);
                if (safe != at) { transform.position = safe; Physics.SyncTransforms(); }
                if (!world.HasSurface(world.ToWorld(safe))) push = 0;
            }
            var hit = body.Move((flat + Vector3.up * (up - push)) * dt);
            if ((hit & CollisionFlags.Above) != 0 && up > 0) up = 0;
        }

        /// How much higher than the ground the road or sidewalk is that one is on. Roads are drawn a little above the ground
        /// that is solid, so only the eyes go up (_show_body in player.gd).
        void Raise(float dt)
        {
            bool stands = !Flying && body.isGrounded;
            liftIn -= dt;
            if (liftIn <= 0)                       // (that is a few centimetres of walking)
            {
                liftIn = 4 / 60f; liftTo = 0;
                float feet = transform.position.y;
                if (stands && world && world.SurfaceAt(world.ToWorld(transform.position), feet + 0.5, out var s)) liftTo = Mathf.Clamp(s.Height - feet, 0, 0.3f);
            }
            lift = Mathf.Lerp(lift, stands ? liftTo : 0, 1 - Mathf.Pow(0.7f, dt * 60));   // 0.3 of the way in a 60th of a second
            eyes.localPosition = new Vector3(0, EyeHeight + lift - stoop, 0);
        }

        /// The head goes down for sneaking, and up again.
        void Duck(float dt)
        {
            float want = Sneaking ? SneakLow : 0;
            if (want == stoop) return;
            stoop = Mathf.MoveTowards(stoop, want, dt * (want > stoop ? 3.5f : 1.5f));
            body.height = Tall - stoop;
            body.center = new Vector3(0, body.height / 2 + body.skinWidth, 0);
        }
    }
}