using NUnit.Framework;

namespace Michigan.Tests
{
    /// Most tests here compare buildings with the Godot game's, so doorways are laid out as there; RoomToWalkTests looks at them as they are now.
    [SetUpFixture]
    public class AsGodot
    {
        [OneTimeSetUp] public void Begin() => FloorPlanner.AsGodot = true;
        [OneTimeTearDown] public void End() => FloorPlanner.AsGodot = false;
    }
}
