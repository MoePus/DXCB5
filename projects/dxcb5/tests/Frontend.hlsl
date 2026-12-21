// Distributed under the University of Illinois Open Source License.

#if __SHADER_TARGET_MAJOR != EXPECTED_MAJOR || __SHADER_TARGET_MINOR != 0
#error Unexpected shader model macros
#endif

#if EXPECT_VERTEX
#if __SHADER_TARGET_STAGE != __SHADER_STAGE_VERTEX
#error Unexpected vertex shader stage macro
#endif
#if TEST_STRUCT_PREFIX_CAST
struct PrefixBase {
  float4 position : POSITION;
  float4 color : COLOR0;
};
struct PrefixExtended {
  float4 position : POSITION;
  float4 color : COLOR0;
  float4 extra : TEXCOORD0;
};
float4 EvalPrefixBase(PrefixBase v, out float4 color) {
  color = v.color;
  return v.position;
}
float4 shade(PrefixExtended v, out float4 color : COLOR0) : SV_Position {
  float4 pos = EvalPrefixBase((PrefixBase)v, color);
  color += v.extra;
  return pos;
}
#elif TEST_PACKED_ARRAY_INDEX
struct PackedOut {
  float4 pos : SV_Position;
  uint3 data : TEXCOORD0;
  uint rtIndex : SV_RenderTargetArrayIndex;
};
PackedOut shade(float4 position : POSITION, uint instId : SV_InstanceID) {
  PackedOut o;
  o.pos = position;
  uint eye = instId & 1u;
  o.data = uint3(eye, eye, eye);
  o.rtIndex = eye;
  return o;
}
#else
float4 shade(float4 position : POSITION, out float4 color : COLOR0)
    : SV_Position {
  color = position;
  return position;
}
#endif
#else
#if __SHADER_TARGET_STAGE != __SHADER_STAGE_PIXEL
#error Unexpected pixel shader stage macro
#endif
#if INCOMPATIBLE_COLOR
float4 shade(nointerpolation uint4 color : COLOR0) : SV_Target0 { return color; }
#elif TEST_GET_DIMENSIONS
Texture1D t1 : register(t0);
Texture1DArray t1a : register(t1);
Texture3D t3 : register(t2);
TextureCube tc : register(t3);
TextureCubeArray tca : register(t4);
Buffer<float4> tbuf : register(t5);
Texture2DMS<float4, 4> tms4 : register(t6);
Texture2DMS<float4> tms0 : register(t7);
Texture2DMSArray<float4, 4> tmsa : register(t8);
float4 shade(float4 color : COLOR0) : SV_Target0 {
  uint mip = (uint)color.x;
  uint w1, l1, w1a, a1a, l1a, w3, h3, d3, l3, wc, hc, lc, wca, hca, aca, lca;
  uint bw, m4w, m4h, m4s, m0w, m0h, m0s, maw, mah, maa, mas;
  t1.GetDimensions(mip, w1, l1);
  t1a.GetDimensions(mip, w1a, a1a, l1a);
  t3.GetDimensions(mip, w3, h3, d3, l3);
  tc.GetDimensions(mip, wc, hc, lc);
  tca.GetDimensions(mip, wca, hca, aca, lca);
  tbuf.GetDimensions(bw);
  tms4.GetDimensions(m4w, m4h, m4s);
  tms0.GetDimensions(m0w, m0h, m0s);
  tmsa.GetDimensions(maw, mah, maa, mas);
  return float4(w1 + w1a + w3 + wc + wca + bw + m4w + m0w + maw,
                a1a + h3 + hc + hca + m4h + m0h + mah,
                d3 + aca + maa,
                l1 + l1a + l3 + lc + lca + m4s + m0s + mas);
}
#elif TEST_INDEXABLE_TEMP
float4 shade(float4 color : COLOR0) : SV_Target0 {
  float arr[8] = {1, 2, 3, 4, 5, 6, 7, 8};
  uint wi = (uint)color.x & 7u;
  uint ri = (uint)color.y & 7u;
  arr[wi] = color.z;
  return float4(arr[ri], arr[0], arr[7], 1.0);
}
#elif TEST_SAMPLE_INFO_POS
Texture2DMS<float4, 4> msTex : register(t0);
float4 shade(float4 color : COLOR0) : SV_Target0 {
  uint cnt = GetRenderTargetSampleCount();
  float2 rpos = GetRenderTargetSamplePosition((int)color.x);
  float2 tpos = msTex.GetSamplePosition((int)color.y);
  return float4((float)cnt, rpos.x + rpos.y, tpos.x, tpos.y);
}
#elif TEST_SPECIAL_FLOAT
float4 shade(float4 color : COLOR0) : SV_Target0 {
  float a = isnan(color.x) ? 1.0 : 0.0;
  float b = isinf(color.y) ? 1.0 : 0.0;
  float c = isfinite(color.z) ? 1.0 : 0.0;
  float d = isnormal(color.w) ? 1.0 : 0.0;
  if (!isfinite(color.x))
    a += 2.0;
  if (!isinf(color.y))
    b += 2.0;
  if (!isnormal(color.w))
    d += 2.0;
  return float4(a, b, c, d);
}
#elif TEST_ROV
RasterizerOrderedBuffer<uint> gRovTypedBuf : register(u1);
RasterizerOrderedTexture2D<float4> gRovTex : register(u2);
RasterizerOrderedStructuredBuffer<uint4> gRovStruct : register(u3);
RasterizerOrderedByteAddressBuffer gRovRaw : register(u4);
[earlydepthstencil]
float4 shade(float4 color : COLOR0) : SV_Target0 {
  uint idx = (uint)color.x;
  uint b = gRovTypedBuf[idx];
  gRovTypedBuf[idx] = b + 1u;
  uint2 coord = uint2(idx, (uint)color.y);
  float4 prev = gRovTex[coord];
  gRovTex[coord] = prev + color;
  uint4 s = gRovStruct[idx];
  gRovStruct[idx] = s + uint4(1u, 2u, 3u, 4u);
  uint r = gRovRaw.Load(idx * 4u);
  gRovRaw.Store(idx * 4u, r + b);
  return prev + float4((float)b, (float)s.x, (float)r, 1.0);
}
#elif TEST_DOUBLE
float4 shade(float4 color : COLOR0) : SV_Target0 {
  double d = 2.0 + (double)color.x;
  return float4((float)(1.0 / d), 0, 0, 1);
}
#elif TEST_INLINE_SWITCH_PRUNE
cbuffer SwitchData : register(b0) { float4 Table[16]; };
float4 ReadPanel(uint panel) {
  [branch] switch (panel) {
  case 0: return Table[0];
  case 1: return Table[1];
  case 2: return Table[2];
  case 3: return Table[3];
  case 4: return Table[4];
  case 5: return Table[5];
  case 6: return Table[6];
  case 7: return Table[7];
  default: return float4(0, 0, 0, 0);
  }
}
float4 EvalGroup(uint group) {
  return ReadPanel(group * 2u + 0u) + ReadPanel(group * 2u + 1u);
}
void MutateInOut(inout uint idx, uint delta) { idx = idx + delta; }
float4 UnrollEarlyExit(float4 base, int count, int start) {
  float4 acc = base;
  [unroll] for (int i = start; i < 2; ++i) {
    if (i >= count) break;
    acc += Table[i] * (float)(i + 1);
  }
  return acc;
}
float4 shade(float4 color : COLOR0) : SV_Target0 {
  // Constant-arg multi-level switch pruning: all switches fold during inlining.
  float4 sum = EvalGroup(0u) + EvalGroup(1u) + EvalGroup(2u) + EvalGroup(3u);
  // SCEV exhaustive exit-count with early exit + float loop-carried PHI.
  int lim = (int)color.y;
  sum += UnrollEarlyExit(color, lim, 0);
  // Multi-store / inout safety: must NOT fold away dynamic mutation.
  uint dyn = 1u;
  MutateInOut(dyn, (uint)color.x);
  return sum + Table[dyn & 15u];
}
#else
float4 shade(float4 color : COLOR0) : SV_Target0 { return color; }
#endif
#endif
