// RUN: %dxc -T lib_6_6 -fspv-target-env=vulkan1.3 %s -spirv | FileCheck %s

// Two mesh entry points share an output struct with a clip distance. The first
// overrides it with an enclosing semantic, so it gets a stage variable. The
// second gets the ClipDistance builtin, and must write to that rather than to
// the first entry point's stage variable.

struct Clip {
  float d : SV_ClipDistance0;
};

struct VertOut {
  float4 pos : SV_Position;
  Clip clip;
};

// CHECK: OpEntryPoint MeshEXT %ms1 "ms1" {{.*}}%out_var_A0
// CHECK: OpEntryPoint MeshEXT %ms2 "ms2" %gl_ClipDistance

// CHECK-LABEL: %ms1 = OpFunction
// CHECK: OpAccessChain %_ptr_Output_float %out_var_A1 %int_0
// CHECK-LABEL: OpFunctionEnd
[shader("mesh")]
[outputtopology("triangle")]
[numthreads(1, 1, 1)]
void ms1(out vertices VertOut verts[3] : A0, out indices uint3 tris[1]) {
  SetMeshOutputCounts(3, 1);
  verts[0].clip.d = 1.0;
  tris[0] = uint3(0, 1, 2);
}

// CHECK-LABEL: %ms2 = OpFunction
// CHECK-NOT: %out_var_A
// CHECK: OpAccessChain %_ptr_Output_float %gl_ClipDistance %int_0 %uint_0
// CHECK-NOT: %out_var_A
// CHECK-LABEL: OpFunctionEnd
[shader("mesh")]
[outputtopology("triangle")]
[numthreads(1, 1, 1)]
void ms2(out vertices VertOut verts[3], out indices uint3 tris[1]) {
  SetMeshOutputCounts(3, 1);
  verts[0].clip.d = 2.0;
  tris[0] = uint3(0, 1, 2);
}
