using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// What the furniture's code, brought over line by line, needs of Godot's own language: numbers are worked out with 64 bits
    /// and kept with 32 in vectors and colours, just as there, so that every piece comes out the same.
    public static class Gd
    {
        public const double Tau = Math.PI * 2;
        public static double Lerp(double a, double b, double f) => a + (b - a) * f;
        public static double InverseLerp(double a, double b, double x) => (x - a) / (b - a);
        public static double Clamp(double x, double low, double high) => x < low ? low : x > high ? high : x;
        public static int Clamp(int x, int low, int high) => x < low ? low : x > high ? high : x;
        public static double Round(double x) => Math.Round(x, MidpointRounding.AwayFromZero);
        public static int RoundI(double x) => (int)Math.Round(x, MidpointRounding.AwayFromZero);
        public static int FloorI(double x) => (int)Math.Floor(x);
        public static int CeilI(double x) => (int)Math.Ceiling(x);
        public static double Sign(double x) => x > 0 ? 1 : x < 0 ? -1 : 0;
        public static double Snapped(double x, double step) => step != 0 ? Math.Floor(x / step + 0.5) * step : x;
        public static int PosMod(long a, int b) { long r = a % b; return (int)(r < 0 ? r + b : r); }
        public static double FPosMod(double a, double b) { double r = a % b; return r < 0 ? r + b : r; }
        public static bool In<T>(T x, params T[] list) => Array.IndexOf(list, x) >= 0;
        public static bool Has<T>(this IReadOnlyList<T> l, T x) { for (int i = 0; i < l.Count; i++) if (EqualityComparer<T>.Default.Equals(l[i], x)) return true; return false; }
        public static int Size<T>(this IReadOnlyCollection<T> l) => l.Count;
        public static bool IsEmpty<T>(this IReadOnlyCollection<T> l) => l.Count == 0;
        public static T PopBack<T>(this List<T> l) { T x = l[l.Count - 1]; l.RemoveAt(l.Count - 1); return x; }
        public static T PopAt<T>(this List<T> l, int i) { T x = l[i]; l.RemoveAt(i); return x; }
        public static uint HashOf(params object[] list) => Hashes.OfAll(list);
        public static T Last<T>(this List<T> l) => l[l.Count - 1];
        public static double PopFront(this List<double> l) { double x = l[0]; l.RemoveAt(0); return x; }
    }

    public struct V2 : IEquatable<V2>
    {
        public float X, Y;
        public V2(double x, double y) { X = (float)x; Y = (float)y; }
        public double x { readonly get => X; set => X = (float)value; }
        public double y { readonly get => Y; set => Y = (float)value; }
        public double this[int a] { readonly get => a == 0 ? X : Y; set { if (a == 0) X = (float)value; else Y = (float)value; } }
        static V2 F(float x, float y) { V2 r; r.X = x; r.Y = y; return r; }
        public static readonly V2 Zero = new V2(0, 0), One = new V2(1, 1);
        public static V2 operator +(V2 a, V2 b) => F(a.X + b.X, a.Y + b.Y);
        public static V2 operator -(V2 a, V2 b) => F(a.X - b.X, a.Y - b.Y);
        public static V2 operator -(V2 a) => F(-a.X, -a.Y);
        public static V2 operator *(V2 a, V2 b) => F(a.X * b.X, a.Y * b.Y);
        public static V2 operator *(V2 a, double k) => F(a.X * (float)k, a.Y * (float)k);
        public static V2 operator *(double k, V2 a) => a * k;
        public static V2 operator /(V2 a, double k) => F(a.X / (float)k, a.Y / (float)k);
        public static bool operator ==(V2 a, V2 b) => a.X == b.X && a.Y == b.Y;
        public static bool operator !=(V2 a, V2 b) => !(a == b);
        public readonly bool Equals(V2 o) => this == o;
        public override readonly bool Equals(object o) => o is V2 v && this == v;
        public override readonly int GetHashCode() => X.GetHashCode() * 31 ^ Y.GetHashCode();
        public readonly double Cross(V2 b) => (float)(X * b.Y - Y * b.X);
        public readonly V2 Lerp(V2 b, double f) => F(X + (b.X - X) * (float)f, Y + (b.Y - Y) * (float)f);
        public readonly double Dot(V2 b) => (float)(X * b.X + Y * b.Y);
        public readonly double Length() => (float)Math.Sqrt((float)(X * X + Y * Y));
        public readonly double LengthSquared() => (float)(X * X + Y * Y);
        public readonly double DistanceTo(V2 b) => (b - this).Length();
        public readonly double DistanceSquaredTo(V2 b) => (b - this).LengthSquared();
        public readonly V2 Normalized() { float l = (float)(X * X + Y * Y); if (l == 0) return this; l = (float)Math.Sqrt(l); return F(X / l, Y / l); }
        public readonly V2 Abs() => F(Math.Abs(X), Math.Abs(Y));
        public readonly V2 Clamp(V2 lo, V2 hi) => F(Math.Min(Math.Max(X, lo.X), hi.X), Math.Min(Math.Max(Y, lo.Y), hi.Y));
        public readonly V2 Ceil() => F((float)Math.Ceiling(X), (float)Math.Ceiling(Y));
        public readonly V2 Floor() => F((float)Math.Floor(X), (float)Math.Floor(Y));
        public readonly V2 Rotated(double by) { float s = (float)Math.Sin((float)by), c = (float)Math.Cos((float)by); return F(X * c - Y * s, X * s + Y * c); }
        public static V2 FromAngle(double a) => F((float)Math.Cos((float)a), (float)Math.Sin((float)a));
        public static implicit operator Vector2(V2 a) => new Vector2(a.X, a.Y);
        public static implicit operator V2(Vector2 a) => F(a.x, a.y);
        public override readonly string ToString() => $"({X:0.####}, {Y:0.####})";
    }

    public struct V3
    {
        public float X, Y, Z;
        public V3(double x, double y, double z) { X = (float)x; Y = (float)y; Z = (float)z; }
        public double x { readonly get => X; set => X = (float)value; }
        public double y { readonly get => Y; set => Y = (float)value; }
        public double z { readonly get => Z; set => Z = (float)value; }
        public static V3 F(float x, float y, float z) { V3 r; r.X = x; r.Y = y; r.Z = z; return r; }
        public static readonly V3 Zero = new V3(0, 0, 0), One = new V3(1, 1, 1), Right = new V3(1, 0, 0), Left = new V3(-1, 0, 0), Up = new V3(0, 1, 0), Down = new V3(0, -1, 0), Back = new V3(0, 0, 1), Forward = new V3(0, 0, -1);
        public static V3 operator +(V3 a, V3 b) => F(a.X + b.X, a.Y + b.Y, a.Z + b.Z);
        public static V3 operator -(V3 a, V3 b) => F(a.X - b.X, a.Y - b.Y, a.Z - b.Z);
        public static V3 operator -(V3 a) => F(-a.X, -a.Y, -a.Z);
        public static V3 operator *(V3 a, V3 b) => F(a.X * b.X, a.Y * b.Y, a.Z * b.Z);
        public static V3 operator *(V3 a, double k) => F(a.X * (float)k, a.Y * (float)k, a.Z * (float)k);
        public static V3 operator *(double k, V3 a) => a * k;
        public static V3 operator /(V3 a, double k) => F(a.X / (float)k, a.Y / (float)k, a.Z / (float)k);
        public readonly double Dot(V3 b) => (float)(X * b.X + Y * b.Y + Z * b.Z);
        public readonly V3 Cross(V3 b) => F(Y * b.Z - Z * b.Y, Z * b.X - X * b.Z, X * b.Y - Y * b.X);
        public readonly double Length() => (float)Math.Sqrt((float)(X * X + Y * Y + Z * Z));
        public readonly double LengthSquared() => (float)(X * X + Y * Y + Z * Z);
        public readonly double DistanceTo(V3 b) => (b - this).Length();
        public readonly V3 Normalized() { float l = (float)(X * X + Y * Y + Z * Z); if (l == 0) return this; l = (float)Math.Sqrt(l); return F(X / l, Y / l, Z / l); }
        public readonly V3 Min(V3 b) => F(Math.Min(X, b.X), Math.Min(Y, b.Y), Math.Min(Z, b.Z));
        public readonly V3 Max(V3 b) => F(Math.Max(X, b.X), Math.Max(Y, b.Y), Math.Max(Z, b.Z));
        public readonly V3 Lerp(V3 b, double f) => F(X + (b.X - X) * (float)f, Y + (b.Y - Y) * (float)f, Z + (b.Z - Z) * (float)f);
        public readonly V3 Rotated(V3 axis, double by) => new Basis(axis, by) * this;
        public static implicit operator Vector3(V3 a) => new Vector3(a.X, a.Y, a.Z);
        public static implicit operator V3(Vector3 a) => F(a.x, a.y, a.z);
        public override readonly string ToString() => $"({X:0.####}, {Y:0.####}, {Z:0.####})";
    }

    /// A tint; its alpha says which picture of the furniture's sheet (Skins).
    public struct Col
    {
        public float R, G, B, A;
        public Col(double r, double g, double b, double a = 1) { R = (float)r; G = (float)g; B = (float)b; A = (float)a; }
        public Col(Col c) { this = c; }
        public Col(Col c, double a) { this = c; A = (float)a; }
        public double r { readonly get => R; set => R = (float)value; }
        public double g { readonly get => G; set => G = (float)value; }
        public double b { readonly get => B; set => B = (float)value; }
        public double a { readonly get => A; set => A = (float)value; }
        public static readonly Col White = new Col(1, 1, 1), Black = new Col(0, 0, 0);
        public readonly Col Darkened(double by) { Col c = this; float k = 1f - (float)by; c.R *= k; c.G *= k; c.B *= k; return c; }
        public readonly Col Lightened(double by) { Col c = this; float k = (float)by; c.R += (1f - R) * k; c.G += (1f - G) * k; c.B += (1f - B) * k; return c; }
        public readonly Col Lerp(Col o, double f) { float k = (float)f; Col c; c.R = R + (o.R - R) * k; c.G = G + (o.G - G) * k; c.B = B + (o.B - B) * k; c.A = A + (o.A - A) * k; return c; }
        public static bool operator ==(Col x, Col y) => x.R == y.R && x.G == y.G && x.B == y.B && x.A == y.A;
        public static bool operator !=(Col x, Col y) => !(x == y);
        public override readonly bool Equals(object o) => o is Col c && this == c;
        public override readonly int GetHashCode() => (int)(R * 1000) * 31 + (int)(G * 1000) * 7 + (int)(B * 1000);
        public static Col operator *(Col c, double k) { float f = (float)k; c.R *= f; c.G *= f; c.B *= f; c.A *= f; return c; }
        public readonly double Value => Math.Max(R, Math.Max(G, B));
        public readonly double GetLuminance() => 0.2126f * R + 0.7152f * G + 0.0722f * B;
        /// Which picture it is.
        public readonly int Skin => Gd.RoundI(A * 255.0);
        static byte Byte(float x) => (byte)Math.Max(0, Math.Min(255, (int)Math.Round(x * 255f)));
        public static implicit operator Color32(Col c) => new Color32(Byte(c.R), Byte(c.G), Byte(c.B), Byte(c.A));
        public override readonly string ToString() => $"({R:0.###}, {G:0.###}, {B:0.###}, {A * 255:0.#})";
    }

    public struct Basis
    {
        public V3 X, Y, Z;               // its columns
        public Basis(V3 x, V3 y, V3 z) { X = x; Y = y; Z = z; }
        /// Turned about y, then x, then z.
        public static Basis FromEuler(V3 a) => new Basis(V3.Up, a.Y) * new Basis(V3.Right, a.X) * new Basis(V3.Back, a.Z);
        public static readonly Basis Identity = new Basis(V3.Right, V3.Up, V3.Back);
        public Basis(V3 axis, double angle)
        {
            float a = (float)angle, x = axis.X, y = axis.Y, z = axis.Z, c = (float)Math.Cos(a), s = (float)Math.Sin(a), t = 1 - c;
            float xx = x * x, yy = y * y, zz = z * z;
            float q = x * y * t, r = z * s, m01 = q - r, m10 = q + r;
            q = x * z * t; r = y * s; float m02 = q + r, m20 = q - r;
            q = y * z * t; r = x * s; float m12 = q - r, m21 = q + r;
            X = V3.F(xx + c * (1 - xx), m10, m20); Y = V3.F(m01, yy + c * (1 - yy), m21); Z = V3.F(m02, m12, zz + c * (1 - zz));
        }
        public readonly V3 x => X;
        public readonly V3 y => Y;
        public readonly V3 z => Z;
        public static V3 operator *(Basis b, V3 v) => V3.F(b.X.X * v.X + b.Y.X * v.Y + b.Z.X * v.Z, b.X.Y * v.X + b.Y.Y * v.Y + b.Z.Y * v.Z, b.X.Z * v.X + b.Y.Z * v.Y + b.Z.Z * v.Z);
        public static Basis operator *(Basis a, Basis b) => new Basis(a * b.X, a * b.Y, a * b.Z);
        /// (For a basis that only turns.)
        public readonly Basis Turned() => new Basis(V3.F(X.X, Y.X, Z.X), V3.F(X.Y, Y.Y, Z.Y), V3.F(X.Z, Y.Z, Z.Z));
        public readonly Basis Scaled(V3 s) => new Basis(X * s, Y * s, Z * s);
    }

    /// Where something is and how it is turned.
    public struct Xf
    {
        public Basis basis; public V3 origin;
        public Xf(Basis b, V3 o) { basis = b; origin = o; }
        public static readonly Xf Identity = new Xf(Basis.Identity, V3.Zero);
        public static V3 operator *(Xf t, V3 p) => t.basis * p + t.origin;
        public static Xf operator *(Xf a, Xf b) => new Xf(a.basis * b.basis, a * b.origin);
        /// Back to its own space (nothing is stretched).
        public readonly V3 Back(V3 p) => basis.Turned() * (p - origin);
        public readonly Xf AffineInverse() { Basis b = basis.Turned(); return new Xf(b, b * -origin); }
    }

    /// Something from a design's lists: a number, a text, a colour or more.
    public readonly struct Val
    {
        public readonly object It;
        public Val(object it) { It = it; }
        public static implicit operator double(Val v) => v.It is double d ? d : v.It is bool b ? (b ? 1 : 0) : Convert.ToDouble(v.It);
        public static explicit operator int(Val v) => (int)(double)v;
        public static implicit operator string(Val v) => (string)v.It;
        public static implicit operator bool(Val v) => v.It is bool b ? b : v.It is double d ? d != 0 : v.It is string s ? s != "" : v.It != null;
        public static implicit operator Col(Val v) => (Col)v.It;
        public static implicit operator Dictionary<string, object>(Val v) => (Dictionary<string, object>)v.It;
        public static implicit operator string[](Val v) { var l = (List<object>)v.It; var o = new string[l.Count]; for (int i = 0; i < o.Length; i++) o[i] = (string)l[i]; return o; }
        public static implicit operator List<object>(Val v) => (List<object>)v.It;
        public Val this[int i] => new Val(((List<object>)It)[i]);
        public int Size() => ((List<object>)It).Count;
        public Val Get(string key) => new Val(((Dictionary<string, object>)It)[key]);
        public bool Has(string key) => It is Dictionary<string, object> d && d.ContainsKey(key);
    }

    /// Godot's RandomNumberGenerator as something one can hand on.
    public sealed class Rng
    {
        Dice dice;
        public long Seed { set => dice = new Dice(value); }
        public ulong State { get => dice.State; set => dice.State = value; }
        public double Randf() => dice.Float();
        public double RandfRange(double a, double b) => dice.Range((float)a, (float)b);
        public int RandiRange(int a, int b) => dice.Range(a, b);
        public uint Randi() => dice.Next();
        /// randi() % n
        public int Below(int n) => (int)(dice.Next() % n);
        public double Randfn(double a = 0, double b = 1) => dice.Normal((float)a, (float)b);
    }
}
