// RUN: %dxc -T ps_6_7 -E main -fcgl  %s -spirv | FileCheck %s
// RUN: %dxc -T ps_6_7 -E main %s -spirv -DERROR -verify

// CHECK: %type_3d_image = OpTypeImage %float 3D 0 0 0 1 Unknown
// CHECK: %type_sampled_image = OpTypeSampledImage %type_3d_image

vk::SampledTexture3D<float4> tex3d;

struct S { int a; };

void main() {
  uint3 pos1 = uint3(1, 2, 3);

// CHECK: [[pos1:%[a-zA-Z0-9_]+]] = OpLoad %v3uint %pos1
// CHECK: [[tex1_load:%[a-zA-Z0-9_]+]] = OpLoad %type_sampled_image %tex3d
// CHECK: [[tex_image:%[a-zA-Z0-9_]+]] = OpImage %type_3d_image [[tex1_load]]
// CHECK: [[fetch_result:%[a-zA-Z0-9_]+]] = OpImageFetch %v4float [[tex_image]] [[pos1]] Lod %uint_0
// CHECK: OpStore %a1 [[fetch_result]]
  float4 a1 = tex3d[pos1];

#ifdef ERROR
  S s = { 1 };
  float4 val2 = tex3d[s]; // expected-error{{no viable overloaded operator[]}}
  // expected-note@-1{{no known conversion from 'S' to 'vector<uint, 3>' for 1st argument}}

  int2 i2 = int2(1, 2);
  float4 val3 = tex3d[i2]; // expected-error{{no viable overloaded operator[]}}
  // expected-note@-1{{no known conversion from 'vector<int, 2>' to 'vector<uint, 3>' for 1st argument}}

  int i1 = 1;
  float4 val4 = tex3d[i1]; // expected-error{{no viable overloaded operator[]}}
  // expected-note@-1{{no known conversion from 'int' to 'vector<uint, 3>' for 1st argument}}
#endif
}
