using NUnit.Framework;

namespace Michigan.Tests
{
    /// The sums behind the performance readout.
    public class ReadoutTests
    {
        [Test]
        public void ASectionAddsUpWithinAFrameAndAveragesOverFrames()
        {
            var s = Sections.Get("Test section");
            Assert.AreSame(s, Sections.Get("Test section"), "the same name is the same section");
            s.Take();
            s.Add(2); s.Add(4); Sections.EndFrame();   // a frame with 6 ms
            s.Add(2); Sections.EndFrame();             // and one with 2 ms
            var (average, most) = s.Take();
            Assert.AreEqual(4, average, 0.01);
            Assert.AreEqual(6, most, 0.01);
            Assert.AreEqual(0, s.Take().most, "taking starts over");
        }

        [Test]
        public void TheWorstPercentForgetsOldFrames()
        {
            var f = new FrameTimes(100);
            Assert.AreEqual(0, f.WorstPercent());
            f.Add(500);
            for (int i = 0; i < 99; i++) f.Add(16);
            Assert.AreEqual(500, f.WorstPercent());
            f.Add(16); // now the long one is more than 100 frames ago
            Assert.AreEqual(16, f.WorstPercent());
        }
    }
}
