using System;
using System.Collections.Concurrent;
using System.Threading;

namespace Michigan
{
    /// Threads of our own for building tiles, that let the main thread go first. The thread pool's are as important as the
    /// main thread to Android, which may wake one on the main thread's core and leave that waiting.
    public sealed class TileWorkers : IDisposable
    {
        const int Nice = 10;

        readonly BlockingCollection<Action> work = new BlockingCollection<Action>();
        readonly Thread[] threads;

        public TileWorkers(int count)
        {
            threads = new Thread[count];
            for (int i = 0; i < count; i++)
            {
                threads[i] = new Thread(Run) { IsBackground = true, Name = "Tiles " + i, Priority = ThreadPriority.BelowNormal };
                threads[i].Start();
            }
        }

        /// `what` must not throw.
        public void Do(Action what) => work.Add(what);

        void Run()
        {
            ThreadClock.Yield(Nice);
            foreach (var w in work.GetConsumingEnumerable()) w();
        }

        /// Waits until everything is done.
        public void Dispose()
        {
            work.CompleteAdding();
            foreach (var t in threads) t.Join();
            work.Dispose();
        }
    }
}
