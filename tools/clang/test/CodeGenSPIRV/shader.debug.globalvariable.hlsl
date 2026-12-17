// RUN: %dxc -T ps_6_0 -E main -fspv-debug=vulkan -fcgl %s -spirv | FileCheck %s --implicit-check-not=DebugGlobalVariable
// RUN: %dxc -T ps_6_0 -E main -fspv-debug=vulkan -fvk-use-dx-layout -fcgl %s -spirv | FileCheck %s --implicit-check-not=DebugGlobalVariable
// RUN: %dxc -T ps_6_0 -E main -fspv-debug=rich -fcgl %s -spirv | FileCheck %s --check-prefix=RICH --implicit-check-not=DebugGlobalVariable

// CHECK:          [[set:%[0-9]+]] = OpExtInstImport "NonSemantic.Shader.DebugInfo.100"
// CHECK:   [[float_name:%[0-9]+]] = OpString "float"
// CHECK:      [[a_name:%[0-9]+]] = OpString "a"
// CHECK:      [[b_name:%[0-9]+]] = OpString "b"
// CHECK: [[globals_type_name:%[0-9]+]] = OpString "type.$Globals"
// CHECK:     [[globals_name:%[0-9]+]] = OpString "$Globals"
// CHECK:         [[float_ty:%[0-9A-Za-z_\.]+]] = OpTypeFloat 32
// CHECK:       [[globals_ty:%[0-9A-Za-z_\.]+]] = OpTypeStruct [[float_ty]] [[float_ty]]
// CHECK:      [[globals_var:%[0-9A-Za-z_\.]+]] = OpVariable {{%[0-9A-Za-z_\.]+}} Uniform
// CHECK:        [[float_dbg:%[0-9]+]] = OpExtInst %void [[set]] DebugTypeBasic [[float_name]] %uint_32 %uint_3 %uint_0
// CHECK:         [[a_member:%[0-9]+]] = OpExtInst %void [[set]] DebugTypeMember [[a_name]] [[float_dbg]] {{%[0-9A-Za-z_\.]+}} {{%[0-9A-Za-z_\.]+}} {{%[0-9A-Za-z_\.]+}} %uint_0 %uint_32 %uint_3
// CHECK:         [[b_member:%[0-9]+]] = OpExtInst %void [[set]] DebugTypeMember [[b_name]] [[float_dbg]] {{%[0-9A-Za-z_\.]+}} {{%[0-9A-Za-z_\.]+}} {{%[0-9A-Za-z_\.]+}} %uint_32 %uint_32 %uint_3
// CHECK:    [[globals_dbg:%[0-9]+]] = OpExtInst %void [[set]] DebugTypeComposite [[globals_type_name]] %uint_1 {{%[0-9]+}} %uint_1 %uint_1 {{%[0-9]+}} [[globals_type_name]] %uint_64 %uint_3 [[a_member]] [[b_member]]
// CHECK: {{%[0-9]+}} = OpExtInst %void [[set]] DebugGlobalVariable [[globals_name]] [[globals_dbg]] {{%[0-9A-Za-z_\.]+}} {{%[0-9A-Za-z_\.]+}} {{%[0-9A-Za-z_\.]+}} {{%[0-9A-Za-z_\.]+}} [[globals_name]] [[globals_var]] %uint_8
// CHECK-NOT: DebugGlobalVariable

// OpenCL.DebugInfo.100 emits the composite before its members, which refer
// back to it as their parent.
// RICH:                  [[set:%[0-9]+]] = OpExtInstImport "OpenCL.DebugInfo.100"
// RICH-DAG:       [[float_name:%[0-9]+]] = OpString "float"
// RICH-DAG:           [[a_name:%[0-9]+]] = OpString "a"
// RICH-DAG:           [[b_name:%[0-9]+]] = OpString "b"
// RICH-DAG: [[globals_type_name:%[0-9]+]] = OpString "type.$Globals"
// RICH-DAG:     [[globals_name:%[0-9]+]] = OpString "$Globals"
// RICH:      [[globals_var:%[0-9A-Za-z_\.]+]] = OpVariable {{%[0-9A-Za-z_\.]+}} Uniform
// RICH:        [[float_dbg:%[0-9]+]] = OpExtInst %void [[set]] DebugTypeBasic [[float_name]] %uint_32 Float
// RICH:      [[globals_dbg:%[0-9]+]] = OpExtInst %void [[set]] DebugTypeComposite [[globals_type_name]] Structure {{%[0-9]+}} {{[0-9]+}} {{[0-9]+}} {{%[0-9]+}} [[globals_type_name]] %uint_64 FlagIsProtected|FlagIsPrivate [[a_member:%[0-9]+]] [[b_member:%[0-9]+]]
// RICH-DAG: [[a_member]] = OpExtInst %void [[set]] DebugTypeMember [[a_name]] [[float_dbg]] {{%[0-9]+}} {{[0-9]+}} {{[0-9]+}} [[globals_dbg]] %uint_0 %uint_32
// RICH-DAG: [[b_member]] = OpExtInst %void [[set]] DebugTypeMember [[b_name]] [[float_dbg]] {{%[0-9]+}} {{[0-9]+}} {{[0-9]+}} [[globals_dbg]] %uint_32 %uint_32
// RICH: {{%[0-9]+}} = OpExtInst %void [[set]] DebugGlobalVariable [[globals_name]] [[globals_dbg]] {{%[0-9]+}} {{[0-9]+}} {{[0-9]+}} {{%[0-9]+}} [[globals_name]] [[globals_var]] FlagIsDefinition
// RICH-NOT: DebugGlobalVariable

uniform float a;
uniform float b;

float4 main(float4 color : COLOR) : SV_TARGET {
  return color + (a + b).xxxx;
}
