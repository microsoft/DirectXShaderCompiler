// RUN: %dxc -T ps_6_0 -E main -HV 202x %s | FileCheck %s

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

// CHECK: cbuffer C
// CHECK-NOT: cValue
// CHECK-NOT: cStaticValue
// CHECK: int cRuntimeValue; {{.*}} Offset: 0
// CHECK: } C; {{.*}} Size: 4
// CHECK: tbuffer T
// CHECK-NOT: tValue
// CHECK-NOT: tStaticValue
// CHECK: int tRuntimeValue; {{.*}} Offset: 0
// CHECK: } T; {{.*}} Size: 4
