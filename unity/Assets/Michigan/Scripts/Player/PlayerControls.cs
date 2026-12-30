using System;
using UnityEngine;
using UnityEngine.InputSystem;

namespace Michigan
{
    /// What the player presses: gamepad first, keyboard and mouse on the PC.
    /// Left stick or WASD moves, right stick or mouse looks, A or space jumps, L3 or shift sprints.
    public sealed class PlayerControls : IDisposable
    {
        readonly InputActionMap map = new InputActionMap("Player");
        readonly InputAction move, stickLook, mouseLook, jump, sprintToggle, sprintHold;

        public PlayerControls()
        {
            move = map.AddAction("Move", InputActionType.Value);
            move.AddBinding("<Gamepad>/leftStick").WithProcessor("stickDeadzone(min=0.15,max=0.95)");
            move.AddCompositeBinding("2DVector")
                .With("Up", "<Keyboard>/w").With("Down", "<Keyboard>/s").With("Left", "<Keyboard>/a").With("Right", "<Keyboard>/d");
            stickLook = map.AddAction("Look with the stick", InputActionType.Value);
            stickLook.AddBinding("<Gamepad>/rightStick").WithProcessor("stickDeadzone(min=0.12,max=0.95)");
            mouseLook = map.AddAction("Look with the mouse", InputActionType.PassThrough);
            mouseLook.AddBinding("<Mouse>/delta");
            jump = map.AddAction("Jump", InputActionType.Button);
            jump.AddBinding("<Gamepad>/buttonSouth");
            jump.AddBinding("<Keyboard>/space");
            sprintToggle = map.AddAction("Sprint", InputActionType.Button, "<Gamepad>/leftStickPress");
            sprintHold = map.AddAction("Sprint while held", InputActionType.Button, "<Keyboard>/leftShift");
        }

        public Vector2 Move => Vector2.ClampMagnitude(move.ReadValue<Vector2>(), 1);
        public Vector2 StickLook => stickLook.ReadValue<Vector2>();
        public Vector2 MouseLook => mouseLook.ReadValue<Vector2>();
        public bool JumpPressed => jump.WasPressedThisFrame();
        public bool SprintPressed => sprintToggle.WasPressedThisFrame();
        public bool SprintHeld => sprintHold.IsPressed();

        public void Enable() => map.Enable();
        public void Disable() => map.Disable();
        public void Dispose() => map.Dispose();
    }
}
