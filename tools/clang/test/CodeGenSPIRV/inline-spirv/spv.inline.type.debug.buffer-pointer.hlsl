// RUN: %dxc -T ps_6_0 -E main -fcgl -fspv-debug=vulkan %s -spirv | FileCheck %s --implicit-check-not=DebugTypeMember

// Members that point to a vk::SpirvType, and recursive buffer pointers, have
// no debug type and are left out of the $Globals debug info.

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
// CHECK-DAG: [[n:%[0-9]+]] = OpString "n"
// CHECK-DAG: [[end:%[0-9]+]] = OpString "end"
// CHECK-DAG: DebugTypeMember [[x]]
// CHECK-DAG: DebugTypeMember [[s]]
// CHECK-DAG: DebugTypeMember [[y]]
// CHECK-DAG: DebugTypeMember [[n]]
// CHECK-DAG: DebugTypeMember [[end]]
// CHECK: DebugGlobalVariable {{.*}} %_Globals
S s;
N n;
int end;

[[vk::ext_capability(/* Int8 */ 39)]]
void main() {
}
