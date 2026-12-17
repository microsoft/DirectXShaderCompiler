// RUN: %dxc -T ms_6_6 -E main -spirv -fspv-target-env=vulkan1.3 %s | FileCheck %s

// A nested struct field of a mesh shader output, passed as an out argument, is
// copied back to the stage variables of its own members.

struct Inner {
  float4 a : COLOR1;
  float b : COLOR2;
};

struct VertOut {
  float4 pos : SV_Position;
  Inner inner;
};

void fillInner(out Inner i) {
  i.a = 1;
  i.b = 2;
}

void fillA(out float4 a) { a = 3; }

// CHECK: OpEntryPoint MeshEXT %main "main" %gl_Position %out_var_COLOR1 %out_var_COLOR2

// CHECK: [[A0:%[0-9]+]] = OpAccessChain %_ptr_Output_v4float %out_var_COLOR1 %int_0
// CHECK-NEXT: OpStore [[A0]]
// CHECK: [[B0:%[0-9]+]] = OpAccessChain %_ptr_Output_float %out_var_COLOR2 %int_0
// CHECK-NEXT: OpStore [[B0]] %float_2
// CHECK: [[A1:%[0-9]+]] = OpAccessChain %_ptr_Output_v4float %out_var_COLOR1 %int_1
// CHECK-NEXT: OpStore [[A1]]
[outputtopology("triangle")]
[numthreads(1, 1, 1)]
void main(out vertices VertOut verts[3], out indices uint3 tris[1]) {
  SetMeshOutputCounts(3, 1);
  verts[0].pos = 0;
  fillInner(verts[0].inner);
  fillA(verts[1].inner.a);
  tris[0] = uint3(0, 1, 2);
}
