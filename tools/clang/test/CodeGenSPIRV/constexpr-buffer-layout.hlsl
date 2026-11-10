// RUN: %dxc -spirv -T ps_6_0 -E main -HV 202x -Werror -fcgl %s | FileCheck %s
// RUN: %dxc -spirv -T ps_6_0 -E main -HV 202x -Werror %s | FileCheck %s

cbuffer C : register(b0) {
  constexpr int cValue = 1;
  static constexpr int cStaticValue = 2;
  int cRuntimeValue;
}

tbuffer T : register(t0) {
  constexpr int tValue = 3;
  static constexpr int tStaticValue = 4;
  int tRuntimeValue;
}

float main() : SV_Target {
  return cRuntimeValue + tRuntimeValue + cValue + cStaticValue + tValue + tStaticValue;
}

// CHECK-DAG: OpMemberName %type_C 0 "cRuntimeValue"
// CHECK-DAG: OpMemberName %type_T 0 "tRuntimeValue"
// CHECK-DAG: OpMemberDecorate %type_C 0 Offset 0
// CHECK-DAG: OpMemberDecorate %type_T 0 Offset 0
// CHECK-DAG: %type_C = OpTypeStruct %int
// CHECK-DAG: %type_T = OpTypeStruct %int
// CHECK-DAG: OpAccessChain %_ptr_Uniform_int %C %int_0
// CHECK-DAG: OpAccessChain %_ptr_Uniform_int %T %int_0
