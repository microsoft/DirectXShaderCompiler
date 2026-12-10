// RUN: %dxc -T ps_6_0 -spirv -verify %s
// RUN: %dxc -T ps_6_0 -HV 202x -spirv -verify %s

#if __HLSL_VERSION > 2021
typedef vk::SubpassInput<float4> Input;
typedef vk::SubpassInputMS<uint4> MSInput;
#else
typedef SubpassInput<float4> Input;
typedef SubpassInputMS<uint4> MSInput;
#endif
[[vk::input_attachment_index(0)]] Input input;
[[vk::input_attachment_index(1)]] MSInput msInput;

namespace fake {
struct SubpassInput {
  float value;
};
struct SubpassInputMS {
  float value;
};
}

[[vk::input_attachment_index(2)]] fake::SubpassInput fakeInput; // expected-error{{'input_attachment_index' attribute only applies to SubpassInput, SubpassInputMS}}
[[vk::input_attachment_index(3)]] fake::SubpassInputMS fakeMSInput; // expected-error{{'input_attachment_index' attribute only applies to SubpassInput, SubpassInputMS}}

namespace user {
template<typename T> struct SubpassInput {
  T value;
};
template<typename T> struct SubpassInputMS {
  T value;
};
}

[[vk::input_attachment_index(4)]] user::SubpassInput<float4> fakeTemplateInput; // expected-error{{'input_attachment_index' attribute only applies to SubpassInput, SubpassInputMS}}
[[vk::input_attachment_index(5)]] user::SubpassInputMS<uint4> fakeTemplateMSInput; // expected-error{{'input_attachment_index' attribute only applies to SubpassInput, SubpassInputMS}}
[[vk::input_attachment_index(6)]] float4 notAResource; // expected-error{{'input_attachment_index' attribute only applies to SubpassInput, SubpassInputMS}}

void Local() {
  [[vk::input_attachment_index(7)]] Input localInput = input; // expected-error{{'input_attachment_index' attribute only applies to SubpassInput, SubpassInputMS}}
  [[vk::input_attachment_index(8)]] MSInput localMSInput = msInput; // expected-error{{'input_attachment_index' attribute only applies to SubpassInput, SubpassInputMS}}
}
