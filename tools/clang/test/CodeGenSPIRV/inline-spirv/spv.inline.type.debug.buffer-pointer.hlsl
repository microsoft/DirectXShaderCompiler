// RUN: %dxc -T ps_6_0 -E main -fcgl -fspv-debug=vulkan %s -spirv | FileCheck %s

// A member that points to a vk::SpirvType has no debug type, so it is
// described as an opaque type. A buffer pointer is described as the type it
// points to. Inside its own pointee, a recursive buffer pointer is a forward
// pointer, which has no debug type, so it is described as an opaque type there.

typedef vk::SpirvType</* OpTypeInt */ 21, /* size */ 1, /* alignment */ 1, vk::Literal<vk::integral_constant<uint, 8> >, vk::Literal<vk::integral_constant<bool, false> > > u8;

struct S {
  vk::BufferPointer<u8> p;
  int x;
};

struct N {
  vk::BufferPointer<N> next;
  int y;
};

// CHECK-DAG: [[u8_name:%[0-9]+]] = OpString "@spirvIntrinsicType"
// CHECK-DAG: [[p:%[0-9]+]] = OpString "p"
// CHECK-DAG: [[x:%[0-9]+]] = OpString "x"
// CHECK-DAG: [[s:%[0-9]+]] = OpString "s"
// CHECK-DAG: [[fwd_name:%[0-9]+]] = OpString "@vk::BufferPointer<N>"
// CHECK-DAG: [[y:%[0-9]+]] = OpString "y"
// CHECK-DAG: [[N:%[0-9]+]] = OpString "N"
// CHECK-DAG: [[next:%[0-9]+]] = OpString "next"
// CHECK-DAG: [[n:%[0-9]+]] = OpString "n"
// CHECK-DAG: [[end:%[0-9]+]] = OpString "end"
// CHECK: [[none:%[0-9]+]] = OpExtInst %void {{%[0-9]+}} DebugInfoNone
// CHECK: [[u8:%[0-9]+]] = OpExtInst %void {{%[0-9]+}} DebugTypeComposite [[u8_name]] {{.*}} [[none]] %uint_3{{$}}
// CHECK: [[mp:%[0-9]+]] = OpExtInst %void {{%[0-9]+}} DebugTypeMember [[p]] [[u8]] {{.*}} %uint_0 %uint_64
// CHECK: [[mx:%[0-9]+]] = OpExtInst %void {{%[0-9]+}} DebugTypeMember [[x]]
// CHECK: DebugTypeComposite {{.*}} [[mp]] [[mx]]{{$}}
// CHECK: DebugTypeMember [[s]]
// CHECK: [[fwd:%[0-9]+]] = OpExtInst %void {{%[0-9]+}} DebugTypeComposite [[fwd_name]] {{.*}} [[none]] %uint_3{{$}}
// CHECK: [[mnext1:%[0-9]+]] = OpExtInst %void {{%[0-9]+}} DebugTypeMember [[next]] [[fwd]] {{.*}} %uint_0 %uint_64
// CHECK: [[my1:%[0-9]+]] = OpExtInst %void {{%[0-9]+}} DebugTypeMember [[y]]
// CHECK: [[inner:%[0-9]+]] = OpExtInst %void {{%[0-9]+}} DebugTypeComposite [[N]] {{.*}} [[mnext1]] [[my1]]{{$}}
// CHECK: [[mnext2:%[0-9]+]] = OpExtInst %void {{%[0-9]+}} DebugTypeMember [[next]] [[inner]] {{.*}} %uint_0 %uint_64
// CHECK: [[my2:%[0-9]+]] = OpExtInst %void {{%[0-9]+}} DebugTypeMember [[y]]
// CHECK: DebugTypeComposite [[N]] {{.*}} [[mnext2]] [[my2]]{{$}}
// CHECK: DebugTypeMember [[n]]
// CHECK: DebugTypeMember [[end]]
// CHECK: DebugGlobalVariable {{.*}} %_Globals
S s;
N n;
int end;

[[vk::ext_capability(/* Int8 */ 39)]]
void main() {
}
