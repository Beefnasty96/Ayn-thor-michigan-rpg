using System;
using UnityEditor;
using UnityEngine;

namespace Michigan.EditorTools
{
    /// Runs a step without a window: prints how it went and ends the editor with 1 if it failed.
    public static class Batch
    {
        public static void Guard(string name, Action step)
        {
            try { step(); Debug.Log($"BATCH {name}: ok"); }
            catch (Exception e)
            {
                Debug.LogError($"BATCH {name}: FAILED {e}");
                if (Application.isBatchMode) EditorApplication.Exit(1); else throw;
            }
        }
    }
}
