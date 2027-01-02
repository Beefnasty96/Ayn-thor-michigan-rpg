using System;
using UnityEngine;
using UnityEngine.InputSystem;
using UnityEngine.InputSystem.Controls;

namespace Michigan
{
    /// What the player presses, on the same buttons as in the Godot game (player.gd): gamepad first, keyboard and mouse on
    /// the PC.
    ///   Left stick / WASD   move        Right stick / mouse   look
    ///   A / space           jump        L3 / shift            sprint, while held
    ///   R3 / Ctrl           sneak       Y held / F            fly, for getting about
    ///   Flying: RT / E up, LT / Q down, R1 / Ctrl faster, Y lands
    public sealed class PlayerControls : IDisposable
    {
        public const float DeadZone = 0.2f;      // of both sticks
        const float Hold = 0.5f;                 // seconds: a button held this long does its other thing

        readonly InputActionMap map = new InputActionMap("Player");
        readonly InputAction stick, view, keys, mouse, jump, sprint, sneak, flyKey, y, up, down, faster;
        float yHeld = -1;

        public PlayerControls()
        {
            keys = map.AddAction("Move with keys", InputActionType.Value);
            keys.AddCompositeBinding("2DVector")
                .With("Up", "<Keyboard>/w").With("Down", "<Keyboard>/s").With("Left", "<Keyboard>/a").With("Right", "<Keyboard>/d");
            mouse = map.AddAction("Look with the mouse", InputActionType.PassThrough, "<Mouse>/delta");
            jump = Button("Jump", "<Gamepad>/buttonSouth", "<Keyboard>/space");
            sprint = Button("Sprint", "<Gamepad>/leftStickPress", "<Keyboard>/leftShift");
            sneak = Button("Sneak", "<Keyboard>/leftCtrl"); stick = Button("R3", "<Gamepad>/rightStickPress"); view = Button("View", "<Keyboard>/v");
            flyKey = Button("Fly", "<Keyboard>/f");
            y = Button("Y", "<Gamepad>/buttonNorth");
            up = Button("Fly up", "<Gamepad>/rightTrigger", "<Keyboard>/e");
            down = Button("Fly down", "<Gamepad>/leftTrigger", "<Keyboard>/q");
            faster = Button("Fly faster", "<Gamepad>/rightShoulder", "<Keyboard>/leftCtrl");
        }

        InputAction Button(string name, params string[] on)
        {
            var a = map.AddAction(name, InputActionType.Button);
            foreach (string b in on) a.AddBinding(b);
            return a;
        }

        /// Godot's Input.get_vector(): nothing inside of the dead zone, from its edge on it grows from 0 to 1.
        public static Vector2 Stick(Vector2 raw)
        {
            float l = raw.magnitude;
            if (l <= DeadZone) return Vector2.zero;
            return l > 1 ? raw / l : raw * ((l - DeadZone) / (1 - DeadZone) / l);
        }

        // (Without the dead zone that Unity puts in by itself.)
        static Vector2 Read(StickControl s) => s != null ? Stick(s.ReadUnprocessedValue()) : Vector2.zero;

        public Vector2 Move => Vector2.ClampMagnitude(Read(Gamepad.current?.leftStick) + keys.ReadValue<Vector2>(), 1);
        public Vector2 StickLook => Read(Gamepad.current?.rightStick);
        public Vector2 MouseLook => mouse.ReadValue<Vector2>();
        public bool JumpPressed => jump.WasPressedThisFrame();
        public bool SprintHeld => sprint.IsPressed();
        public bool SprintPressed => sprint.WasPressedThisFrame();
        public bool SneakPressed => sneak.WasPressedThisFrame() || tapped;
        const float ViewHold = 0.35f; float stickHeld = -1; bool tapped;      // seconds on R3 until it changes the view; less is a tap, for sneaking
        /// Once a frame, before SneakPressed: should the view change?
        public bool ViewPressed(float dt)
        {
            tapped = false; if (view.WasPressedThisFrame()) return true; if (stick.WasPressedThisFrame()) stickHeld = 0; if (stickHeld < 0) return false; stickHeld += dt; if (stickHeld >= ViewHold) { stickHeld = -1; return true; } if (!stick.IsPressed()) { stickHeld = -1; tapped = true; } return false;
        }
        public float Rise => up.ReadValue<float>() - down.ReadValue<float>();
        public bool FlyFaster => faster.IsPressed();

        /// Whoever holds Y while a menu is open doesn't fly afterwards.
        public void Forget() { yHeld = stickHeld = -1; tapped = false; }

        /// Once a frame: should the player begin to fly, or stop? Holding Y does both, a tap only lands.
        public bool FlyPressed(bool flying, float dt)
        {
            if (flyKey.WasPressedThisFrame()) return true;
            if (y.WasPressedThisFrame()) yHeld = 0;
            if (yHeld < 0) return false;
            yHeld += dt;
            if (yHeld >= Hold) { yHeld = -1; return true; }
            if (y.IsPressed()) return false;
            yHeld = -1;
            return flying;
        }

        public void Enable() => map.Enable();
        public void Disable() => map.Disable();
        public void Dispose() => map.Dispose();
    }
}