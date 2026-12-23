// RUN: %dxc -T ps_6_0 -E main -fcgl -fspv-debug=vulkan %s -spirv | FileCheck %s

// A $Globals member whose type is a template specialization, directly or in a
// struct, is described with its DebugTypeTemplate, as a buffer member is.

template <typename T> struct Box {
  T v;
};

struct S {
  float a;
  Box<float> b;
};

Box<int> g;
S s;

float4 main() : SV_Target { return s.b.v + g.v; }

// CHECK-DAG: [[float:%[0-9]+]] = OpExtInst %void {{%[0-9]+}} DebugTypeBasic {{%[0-9]+}} %uint_32 %uint_3
// CHECK-DAG: [[int:%[0-9]+]] = OpExtInst %void {{%[0-9]+}} DebugTypeBasic {{%[0-9]+}} %uint_32 %uint_4
// CHECK-DAG: [[g:%[0-9]+]] = OpString "g"
// CHECK-DAG: [[b:%[0-9]+]] = OpString "b"
// CHECK: [[g_param:%[0-9]+]] = OpExtInst %void {{%[0-9]+}} DebugTypeTemplateParameter {{%[0-9]+}} [[int]]
// CHECK: [[g_tmpl:%[0-9]+]] = OpExtInst %void {{%[0-9]+}} DebugTypeTemplate {{%[0-9]+}} [[g_param]]
// CHECK: DebugTypeMember [[g]] [[g_tmpl]]
// CHECK: [[b_param:%[0-9]+]] = OpExtInst %void {{%[0-9]+}} DebugTypeTemplateParameter {{%[0-9]+}} [[float]]
// CHECK: [[b_tmpl:%[0-9]+]] = OpExtInst %void {{%[0-9]+}} DebugTypeTemplate {{%[0-9]+}} [[b_param]]
// CHECK: DebugTypeMember [[b]] [[b_tmpl]]
// CHECK: DebugGlobalVariable
