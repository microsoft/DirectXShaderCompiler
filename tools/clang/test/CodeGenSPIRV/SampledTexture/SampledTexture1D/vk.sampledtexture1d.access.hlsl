// RUN: %dxc -T ps_6_7 -E main -fcgl  %s -spirv | FileCheck %s
// RUN: %dxc -T ps_6_7 -E main %s -spirv -DERROR -verify

// CHECK: %type_1d_image = OpTypeImage %float 1D 0 0 0 1 Unknown
// CHECK: %type_sampled_image = OpTypeSampledImage %type_1d_image

vk::SampledTexture1D<float4> tex1d;

struct S { int a; };

void main() {
// CHECK: OpStore %pos1 %uint_1
  uint pos1 = 1;

// CHECK: [[pos1:%[a-zA-Z0-9_]+]] = OpLoad %uint %pos1
// CHECK: [[tex1_load:%[a-zA-Z0-9_]+]] = OpLoad %type_sampled_image %tex1d
// CHECK: [[tex_image:%[a-zA-Z0-9_]+]] = OpImage %type_1d_image [[tex1_load]]
// CHECK: [[fetch_result:%[a-zA-Z0-9_]+]] = OpImageFetch %v4float [[tex_image]] [[pos1]] Lod %uint_0
// CHECK: OpStore %a1 [[fetch_result]]
  float4 a1 = tex1d[pos1];

#ifdef ERROR
  S s = { 1 };
  float4 val2 = tex1d[s]; // expected-error{{no viable overloaded operator[]}}
  // expected-note@-1{{no known conversion from 'S' to 'unsigned int' for 1st argument}}

  int2 i2 = int2(1, 2);
  float4 val3 = tex1d[i2]; // expected-error{{no viable overloaded operator[]}}
  // expected-note@-1{{no known conversion from 'int2' to 'unsigned int' for 1st argument}}

  int3 i3 = int3(1, 2, 3);
  float4 val4 = tex1d[i3]; // expected-error{{no viable overloaded operator[]}}
  // expected-note@-1{{no known conversion from 'int3' to 'unsigned int' for 1st argument}}
#endif
}
