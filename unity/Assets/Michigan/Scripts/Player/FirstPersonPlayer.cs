using UnityEngine;

namespace Michigan
{
    /// The player on foot: walks, sprints, jumps and looks round. The camera is a child at eye height.
    [RequireComponent(typeof(CharacterController))]
    public sealed class FirstPersonPlayer : MonoBehaviour
    {
        public const float EyeHeight = 1.7f;
        public const float WalkSpeed = 1.4f;       // metres a second
        public const float SprintSpeed = 4f;
        const float Jump = 5f, Gravity = 18f;      // as in the Godot game
        const float StickLook = 2.6f;              // radians a second with the stick all the way
        const float MouseLook = 0.0025f;           // radians for one step of the mouse
        const float SteepestLook = 88f;            // degrees up and down
        const float Grip = 12f;                    // how quickly the speed follows the stick, on the ground ...
        const float AirGrip = 2f;                  // ... and in the air

        [SerializeField] Transform eyes;

        static readonly Section Cost = Sections.Get("Player");
        PlayerControls controls;
        CharacterController body;
        Vector3 flat; float up, yaw, pitch; bool sprinting;

        public bool OnGround => body.isGrounded;
        public bool Sprinting => sprinting;
        public Transform Eyes => eyes;

        /// For the set-up script, which builds the scene.
        public void SetEyes(Transform t) => eyes = t;

        void Awake() { body = GetComponent<CharacterController>(); controls = new PlayerControls(); yaw = transform.eulerAngles.y; }
        void OnEnable() => controls.Enable();
        void OnDisable() => controls.Disable();
        void OnDestroy() => controls.Dispose();

        void Update()
        {
            using (Cost.Measure())
            {
                Look(Time.deltaTime);
                Walk(Time.deltaTime);
            }
        }

        void Look(float dt)
        {
            Vector2 turn = controls.StickLook * (StickLook * dt);
            if (Cursor.lockState == CursorLockMode.Locked) turn += controls.MouseLook * MouseLook;
            yaw += turn.x * Mathf.Rad2Deg;
            pitch = Mathf.Clamp(pitch - turn.y * Mathf.Rad2Deg, -SteepestLook, SteepestLook);
            transform.localRotation = Quaternion.Euler(0, yaw, 0);
            eyes.localRotation = Quaternion.Euler(pitch, 0, 0);
        }

        void Walk(float dt)
        {
            Vector2 stick = controls.Move;
            // One press of L3 sprints until the stick is let go or pulled back; shift sprints while it is held.
            if (controls.SprintPressed) sprinting = !sprinting;
            if (stick.y < 0.3f) sprinting = false;
            bool fast = sprinting || (controls.SprintHeld && stick.y > 0.3f);

            Vector3 want = transform.rotation * new Vector3(stick.x, 0, stick.y) * (fast ? SprintSpeed : WalkSpeed);
            flat = Vector3.Lerp(flat, want, 1f - Mathf.Exp(-(body.isGrounded ? Grip : AirGrip) * dt));

            if (body.isGrounded)
            {
                up = -2f; // a little push down keeps the feet on slopes and steps
                if (controls.JumpPressed) up = Jump;
            }
            else up -= Gravity * dt;

            var hit = body.Move((flat + Vector3.up * up) * dt);
            if ((hit & CollisionFlags.Above) != 0 && up > 0) up = 0;
        }
    }
}
