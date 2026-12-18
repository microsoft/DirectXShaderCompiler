// RUN: %dxc -T ps_6_0 -E main -fspv-debug=vulkan %s -spirv | FileCheck %s

// A template argument that refers back to the struct containing the
// specialization must not make debug type lowering recurse forever.

template <typename T> struct Index {
  uint i;
};

struct Node {
  float value;
  Index<Node> next;
};

// CHECK: [[next:%[0-9]+]] = OpString "next"
// CHECK: DebugTypeTemplateParameter
// CHECK: DebugTypeMember [[next]]
// CHECK: DebugGlobalVariable {{.*}} %_Globals
Node node;

float4 main() : SV_Target { return node.value + node.next.i; }
