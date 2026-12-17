// RUN: %dxc -T ms_6_6 -E main -spirv -fspv-target-env=vulkan1.3 %s | FileCheck %s

// A builtin alias declared before the entry point adds a stage variable record
// for Position that has no semantic. Writes to the mesh output must still use
// the semantic their own variable was created with.

[[vk::ext_builtin_output(/* Position */ 0)]] static float4 positionAlias[3];

struct Inner {
  float4 a : COLOR1;
};

struct VertOut {
  float4 pos : SV_Position;
  Inner inner;
};

// CHECK: OpEntryPoint MeshEXT %main "main" %gl_Position %out_var_COLOR1
// CHECK: OpDecorate %gl_Position BuiltIn Position
// CHECK: OpAccessChain %_ptr_Output_v4float %gl_Position %int_0
// CHECK: OpAccessChain %_ptr_Output_v4float %out_var_COLOR1 %int_0
[outputtopology("triangle")]
[numthreads(1, 1, 1)]
void main(out vertices VertOut verts[3], out indices uint3 tris[1]) {
  SetMeshOutputCounts(3, 1);
  verts[0].pos = 1;
  verts[0].inner.a = 2;
  tris[0] = uint3(0, 1, 2);
}
