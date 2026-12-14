// RUN: %dxc -T ps_6_0 -E main -spirv -fspv-debug=vulkan %s | FileCheck %s

// A #line directive with an empty filename gets a DebugSource, so the DebugLine
// that refers to it has a valid source.

// CHECK: [[empty:%[0-9]+]] = OpString ""
// CHECK: [[src:%[0-9]+]] = OpExtInst %void {{%[0-9]+}} DebugSource [[empty]]
// CHECK: DebugLine [[src]] %uint_101 %uint_101

float4 main(float4 c : COLOR) : SV_Target0 {
#line 100 ""
  return c;
}
