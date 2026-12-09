// RUN: %dxc -T ps_6_0 -E main_void -fcgl -Vd %s -spirv 2>&1 | FileCheck %s --check-prefix=VOID
// RUN: %dxc -T ps_6_0 -E main_struct -fcgl -Vd %s -spirv 2>&1 | FileCheck %s --check-prefix=STRUCT
// RUN: %dxc -T vs_6_0 -E main_clip -fcgl -Vd %s -spirv 2>&1 | FileCheck %s --check-prefix=CLIP

// [[vk::ext_decorate]] on an entry point is applied to the stage variable of
// its return value. If there is none, it is ignored with a warning.

struct Output {
  float4 a : SV_Target0;
  float4 b : SV_Target1;
};

// VOID-NOT: Location 23
// VOID: warning: inline SPIR-V decorations on this entry point were not applied
// VOID-NOT: Location 23
[[vk::ext_decorate(/* Location */ 30, 23)]]
void main_void(out float4 color : SV_Target) {
  color = 1.0;
}

// STRUCT-NOT: Location 23
// STRUCT: warning: inline SPIR-V decorations on this entry point were not applied
// STRUCT-NOT: Location 23
[[vk::ext_decorate(/* Location */ 30, 23)]]
Output main_struct() {
  Output o;
  o.a = 1.0;
  o.b = 2.0;
  return o;
}

// SV_ClipDistance is written through a builtin, not a stage variable.
// CLIP-NOT: Location 23
// CLIP: warning: inline SPIR-V decorations on this entry point were not applied
// CLIP-NOT: Location 23
[[vk::ext_decorate(/* Location */ 30, 23)]]
float main_clip() : SV_ClipDistance {
  return 1.0;
}
