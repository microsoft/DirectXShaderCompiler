// RUN: %dxc -T cs_6_0 -E main -fspv-debug=vulkan %s -spirv | FileCheck %s

// A member with a vk::SpirvType has no debug type, so it is described as an
// opaque type. Every member of the struct keeps its index, so DebugValue
// indexes still name the right member.

typedef vk::SpirvType</* OpTypeInt */ 21, /* size */ 1, /* alignment */ 1, vk::Literal<vk::integral_constant<uint, 8> >, vk::Literal<vk::integral_constant<bool, false> > > U8;

struct S {
  U8 a;
  int x;
};

RWStructuredBuffer<int> o;

// CHECK: [[opaque_name:%[0-9]+]] = OpString "@spirvIntrinsicType"
// CHECK: [[a:%[0-9]+]] = OpString "a"
// CHECK: [[x:%[0-9]+]] = OpString "x"
// CHECK: [[none:%[0-9]+]] = OpExtInst %void {{%[0-9]+}} DebugInfoNone
// CHECK: [[opaque:%[0-9]+]] = OpExtInst %void {{%[0-9]+}} DebugTypeComposite [[opaque_name]] %uint_1 {{.*}} [[none]] %uint_3{{$}}
// CHECK: [[ma:%[0-9]+]] = OpExtInst %void {{%[0-9]+}} DebugTypeMember [[a]] [[opaque]] {{%[0-9]+}} %uint_10 %uint_6 %uint_0 %uint_8 %uint_3
// CHECK: [[mx:%[0-9]+]] = OpExtInst %void {{%[0-9]+}} DebugTypeMember [[x]] {{%[0-9]+}} {{%[0-9]+}} %uint_11 %uint_7 %uint_8 %uint_32 %uint_3
// CHECK: DebugTypeComposite {{.*}} %uint_40 %uint_3 [[ma]] [[mx]]{{$}}
// CHECK: [[s:%[0-9]+]] = OpExtInst %void {{%[0-9]+}} DebugLocalVariable
// CHECK: DebugValue [[s]] {{%[0-9]+}} {{%[0-9]+}} %int_1{{$}}
[[vk::ext_capability(/* Int8 */ 39)]]
[numthreads(1, 1, 1)]
void main() {
  S s;
  s.x = o[0];
  o[1] = s.x;
}
