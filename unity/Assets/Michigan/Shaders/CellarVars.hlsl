// The rooms and lamps of a basement (Cellar.Lights), inside of UnityPerMaterial: see CellarLight.hlsl.
#ifdef _CELLAR
float4 _Frame;                  // where the frame is in the tile (x, z to the south), and its x direction
float4 _Counts;                 // rooms, lamps
float4 _Rooms[12];              // x0, z0, x1, z1; the first is the big room round the others
float4 _Lamps[16];              // place, number of the room
float _Power[16];               // 0: broken, below 0: flickers
#endif
