// Rewrite unchanged result:
const float4 planes[8];
const float4 plane_grid[2][3];
typedef float4 PlaneRow[3];
const PlaneRow plane_rows[2];
[RootSignature("CBV(b0, space=0, visibility=SHADER_VISIBILITY_ALL)")]
float main() {
  float4 x = float4(1., 1., 1., 1.);
  for (uint i = 0; i < planes.Length; ++i) {
    x = x + planes[i];
  }
  return x.x;
}


