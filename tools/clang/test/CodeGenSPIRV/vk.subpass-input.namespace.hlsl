// RUN: %dxc -T ps_6_0 -HV 2016 -spirv -verify %s
// RUN: %dxc -T ps_6_0 -HV 2017 -spirv -verify %s
// RUN: %dxc -T ps_6_0 -HV 2018 -spirv -verify %s
// RUN: %dxc -T ps_6_0 -HV 2021 -spirv -verify %s
// RUN: %dxc -T ps_6_0 -HV 202x -spirv -verify %s
// RUN: %dxc -T ps_6_0 -HV 2021 -DNO_SPIRV -verify %s
// RUN: %dxc -T ps_6_0 -HV 202x -DNO_SPIRV -verify %s

#if __HLSL_VERSION > 2021
#ifndef NO_SPIRV
[[vk::input_attachment_index(0)]] vk::SubpassInput defaultInput;
[[vk::input_attachment_index(1)]] vk::SubpassInputMS defaultMSInput;
[[vk::input_attachment_index(2)]] ::vk::SubpassInput<float> typedInput;
[[vk::input_attachment_index(3)]] ::vk::SubpassInputMS<uint4> typedMSInput;

namespace imported {
using vk::SubpassInput;
using vk::SubpassInputMS;
void UsingDeclarations(SubpassInput<float> input, SubpassInputMS<uint> ms) {}
}

void LocalUsing() {
  using namespace vk;
  SubpassInput input = defaultInput;
  SubpassInputMS ms = defaultMSInput;
}

namespace outer {
namespace vk {}
vk::SubpassInput nestedInput; // expected-error{{no type named 'SubpassInput' in namespace 'outer::vk'}}
void Global(::vk::SubpassInput<float> input) {}
}
#else
// As with other Vulkan built-ins, neither type is exposed without -spirv.
namespace vk {}
vk::SubpassInput unavailable; // expected-error{{no type named 'SubpassInput' in namespace 'vk'}}
vk::SubpassInputMS unavailableMS; // expected-error{{no type named 'SubpassInputMS' in namespace 'vk'}}
#endif

SubpassInput unqualifiedInput; // expected-error{{unknown type name 'SubpassInput'}}
SubpassInputMS unqualifiedMSInput; // expected-error{{unknown type name 'SubpassInputMS'}}
::SubpassInput globalInput; // expected-error{{no type named 'SubpassInput' in the global namespace}}
::SubpassInputMS globalMSInput; // expected-error{{no type named 'SubpassInputMS' in the global namespace}}
#else
#ifdef NO_SPIRV
SubpassInput defaultInput; // expected-error{{SubpassInput is a Vulkan specific feature}}
SubpassInputMS defaultMSInput; // expected-error{{SubpassInputMS is a Vulkan specific feature}}
::SubpassInput<float> typedInput; // expected-error{{SubpassInput is a Vulkan specific feature}}
::SubpassInputMS<uint4> typedMSInput; // expected-error{{SubpassInputMS is a Vulkan specific feature}}
#else
SubpassInput defaultInput;
SubpassInputMS defaultMSInput;
::SubpassInput<float> typedInput;
::SubpassInputMS<uint4> typedMSInput;
#endif

namespace vk {}
vk::SubpassInput unavailable; // expected-error{{no type named 'SubpassInput' in namespace 'vk'}}
vk::SubpassInputMS unavailableMS; // expected-error{{no type named 'SubpassInputMS' in namespace 'vk'}}
#endif

hlsl::SubpassInput hlslInput; // expected-error{{no type named 'SubpassInput' in namespace 'hlsl'}}
hlsl::SubpassInputMS hlslMSInput; // expected-error{{no type named 'SubpassInputMS' in namespace 'hlsl'}}

#if __HLSL_VERSION > 2021
struct SubpassInput {
  float value;
};
struct SubpassInputMS {
  uint value;
};
::SubpassInput userInput;
::SubpassInputMS userMSInput;
#endif
