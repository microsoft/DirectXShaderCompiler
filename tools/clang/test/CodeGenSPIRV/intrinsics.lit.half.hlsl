// RUN: %dxc -T vs_6_2 -E main -enable-16bit-types -fcgl  %s -spirv | FileCheck %s

// CHECK: [[glsl:%[0-9]+]] = OpExtInstImport "GLSL.std.450"

void main() {
  half n_dot_l, n_dot_h, m;

// CHECK:      [[n_dot_l:%[0-9]+]] = OpLoad %half %n_dot_l
// CHECK-NEXT: [[n_dot_h:%[0-9]+]] = OpLoad %half %n_dot_h
// CHECK-NEXT:       [[m:%[0-9]+]] = OpLoad %half %m
// CHECK-NEXT: [[diffuse:%[0-9]+]] = OpExtInst %half [[glsl]] FMax %half_0x0p_0 [[n_dot_l]]
// CHECK-NEXT:     [[min:%[0-9]+]] = OpExtInst %half [[glsl]] FMin [[n_dot_l]] [[n_dot_h]]
// CHECK-NEXT:  [[is_neg:%[0-9]+]] = OpFOrdLessThan %bool [[min]] %half_0x0p_0
// CHECK-NEXT:     [[pow:%[0-9]+]] = OpExtInst %half [[glsl]] Pow [[n_dot_h]] [[m]]
// CHECK-NEXT:[[specular:%[0-9]+]] = OpSelect %half [[is_neg]] %half_0x0p_0 [[pow]]
// CHECK-NEXT:         {{%[0-9]+}} = OpCompositeConstruct %v4half %half_0x1p_0 [[diffuse]] [[specular]] %half_0x1p_0
  half4 result = lit(n_dot_l, n_dot_h, m);
}
