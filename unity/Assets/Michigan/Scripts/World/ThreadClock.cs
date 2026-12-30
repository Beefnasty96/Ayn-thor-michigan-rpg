#if UNITY_ANDROID && !UNITY_EDITOR
#define LINUX
#endif
using System.Runtime.InteropServices;

namespace Michigan
{
    /// What the system knows about the thread that asks. Only on Android, elsewhere everything is 0.
    public static class ThreadClock
    {
#if LINUX
        [StructLayout(LayoutKind.Sequential)] struct Time { public long Seconds, Nanos; }
        // struct rusage: two timevals and fourteen longs, the last two of them the switches.
        [StructLayout(LayoutKind.Sequential)] unsafe struct Usage { public fixed long Values[18]; }
        [DllImport("libc")] static extern int clock_gettime(int clock, out Time t);
        [DllImport("libc")] static extern unsafe int getrusage(int who, Usage* u);
        [DllImport("libc")] static extern int setpriority(int which, uint who, int nice);
        [DllImport("libc")] static extern int sched_getcpu();
#endif
        /// Milliseconds that this thread really ran on a processor core.
        public static double Ran
        {
            get
            {
#if LINUX
                clock_gettime(3, out var t);
                return t.Seconds * 1e3 + t.Nanos * 1e-6;
#else
                return 0;
#endif
            }
        }

        /// How often it stopped by itself, to wait for something, and how often another thread took its core.
        public static unsafe (long waited, long pushed) Switches
        {
            get
            {
#if LINUX
                Usage u; getrusage(1, &u);
                return (u.Values[16], u.Values[17]);
#else
                return (0, 0);
#endif
            }
        }

        public static int Core =>
#if LINUX
            sched_getcpu();
#else
            0;
#endif

        /// Lets every other thread go first: 0 is as usual, 19 the most polite. For this thread, for good.
        public static void Yield(int nice)
        {
#if LINUX
            setpriority(0, 0, nice);
#endif
        }
    }
}
