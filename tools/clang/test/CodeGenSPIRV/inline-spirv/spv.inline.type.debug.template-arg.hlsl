// RUN: %dxc -T ps_6_0 -E main -fspv-debug=vulkan %s -spirv | FileCheck %s --implicit-check-not=DebugTypeTemplateParameter

// A template argument that has no debug type, such as a vk::SpirvType, void,
// a sampled image, or an incomplete type, is left out of the
// DebugTypeTemplate.

typedef vk::SpirvType</* OpTypeInt */ 21, /* size */ 1, /* alignment */ 1, vk::Literal<vk::integral_constant<uint, 8> >, vk::Literal<vk::integral_constant<bool, false> > > U8;

template <typename T> struct Box {
  float val;
};

struct Incomplete;

// CHECK: [[box:%[0-9]+]] = OpExtInst %void {{%[0-9]+}} DebugTypeComposite {{%[0-9]+}}
// CHECK-NEXT: DebugTypeTemplate [[box]]{{$}}
// CHECK: [[box2:%[0-9]+]] = OpExtInst %void {{%[0-9]+}} DebugTypeComposite {{%[0-9]+}}
// CHECK-NEXT: [[tmpl:%[0-9]+]] = OpExtInst %void {{%[0-9]+}} DebugTypeTemplate [[box2]]{{$}}
// CHECK-NEXT: DebugTypeMember {{%[0-9]+}} [[tmpl]]
// CHECK: DebugGlobalVariable {{.*}} %_Globals
Box<U8> g;

Box<void> v;
Box<vk::SampledTexture2D<float4> > si;
Box<Incomplete> inc;

cbuffer C {
  Box<U8> c;
};

[[vk::ext_capability(/* Int8 */ 39)]]
float4 main() : SV_Target {
  Box<U8> l;
  l.val = g.val + c.val + v.val + si.val + inc.val;
  return l.val;
}