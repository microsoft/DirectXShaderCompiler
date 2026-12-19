// RUN: %dxc -T lib_6_6 -fcgl -fspv-target-env=vulkan1.3 %s -spirv | FileCheck %s
// RUN: %dxc -T lib_6_6 -fspv-target-env=vulkan1.3 %s -spirv | FileCheck %s --check-prefix=OPT

// A helper with a mesh output parameter is emitted after all entry points, so
// it must still find the stage variables of the entry point that calls it when
// a later entry point uses a different output type.

struct VertA {
  float4 pos : SV_Position;
  float4 color : COLOR0;
};

struct VertB {
  float4 pos : SV_Position;
  float4 other : COLOR1;
};

// CHECK: OpEntryPoint MeshEXT %ms1 "ms1" {{.*}}%out_var_COLOR0
// CHECK: OpEntryPoint MeshEXT %ms2 "ms2" {{.*}}%out_var_COLOR1

// The optimized module is valid, and each entry point writes its own output.
// OPT-LABEL: %ms1 = OpFunction
// OPT: OpAccessChain %_ptr_Output_v4float %out_var_COLOR0 %int_0
// OPT-LABEL: %ms2 = OpFunction
// OPT: OpAccessChain %_ptr_Output_v4float %out_var_COLOR1 %int_0

// CHECK-LABEL: %fillA = OpFunction
// CHECK: OpAccessChain %_ptr_Output_v4float %gl_Position %int_0
// CHECK: OpAccessChain %_ptr_Output_v4float %out_var_COLOR0 %int_0
// CHECK-LABEL: OpFunctionEnd
void fillA(out vertices VertA v[3]) {
  v[0].pos = 0;
  v[0].color = 1;
}

[shader("mesh")]
[outputtopology("triangle")]
[numthreads(1, 1, 1)]
void ms1(out vertices VertA verts[3], out indices uint3 tris[1]) {
  SetMeshOutputCounts(3, 1);
  fillA(verts);
  tris[0] = uint3(0, 1, 2);
}

[shader("mesh")]
[outputtopology("triangle")]
[numthreads(1, 1, 1)]
void ms2(out vertices VertB verts[3], out indices uint3 tris[1]) {
  SetMeshOutputCounts(3, 1);
  verts[0].pos = 0;
  verts[0].other = 2;
  tris[0] = uint3(0, 1, 2);
}
