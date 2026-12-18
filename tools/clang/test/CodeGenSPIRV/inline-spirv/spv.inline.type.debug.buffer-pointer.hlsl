// RUN: %dxc -T ps_6_0 -E main -fcgl -fspv-debug=vulkan %s -spirv | FileCheck %s --implicit-check-not=DebugTypeMember

// A member that points to a vk::SpirvType has no debug type and is left out
// of the debug info. A buffer pointer is described as the type it points to.
// Inside its own pointee, a recursive buffer pointer is a forward pointer,
// which has no debug type, so it is left out there.

typedef vk::SpirvType</* OpTypeInt */ 21, /* size */ 1, /* alignment */ 1, vk::Literal<vk::integral_constant<uint, 8> >, vk::Literal<vk::integral_constant<bool, false> > > u8;

struct S {
  vk::BufferPointer<u8> p;
  int x;
};

struct N {
  vk::BufferPointer<N> next;
  int y;
};

// CHECK-DAG: [[x:%[0-9]+]] = OpString "x"
// CHECK-DAG: [[s:%[0-9]+]] = OpString "s"
// CHECK-DAG: [[y:%[0-9]+]] = OpString "y"
// CHECK-DAG: [[N:%[0-9]+]] = OpString "N"
// CHECK-DAG: [[next:%[0-9]+]] = OpString "next"
// CHECK-DAG: [[n:%[0-9]+]] = OpString "n"
// CHECK-DAG: [[end:%[0-9]+]] = OpString "end"
// CHECK: [[mx:%[0-9]+]] = OpExtInst %void {{%[0-9]+}} DebugTypeMember [[x]]
// CHECK: DebugTypeComposite {{.*}} [[mx]]{{$}}
// CHECK: DebugTypeMember [[s]]
// CHECK: [[my1:%[0-9]+]] = OpExtInst %void {{%[0-9]+}} DebugTypeMember [[y]]
// CHECK: [[inner:%[0-9]+]] = OpExtInst %void {{%[0-9]+}} DebugTypeComposite [[N]] {{.*}} [[my1]]{{$}}
// CHECK: [[mnext:%[0-9]+]] = OpExtInst %void {{%[0-9]+}} DebugTypeMember [[next]] [[inner]] {{.*}} %uint_0 %uint_64
// CHECK: [[my2:%[0-9]+]] = OpExtInst %void {{%[0-9]+}} DebugTypeMember [[y]]
// CHECK: DebugTypeComposite [[N]] {{.*}} [[mnext]] [[my2]]{{$}}
// CHECK: DebugTypeMember [[n]]
// CHECK: DebugTypeMember [[end]]
// CHECK: DebugGlobalVariable {{.*}} %_Globals
S s;
N n;
int end;

[[vk::ext_capability(/* Int8 */ 39)]]
void main() {
}
