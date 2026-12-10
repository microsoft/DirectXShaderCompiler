// RUN: %dxc -T ps_6_0 -HV 2016 -spirv -verify %s
// RUN: %dxc -T ps_6_0 -HV 2017 -spirv -verify %s
// RUN: %dxc -T ps_6_0 -HV 2018 -spirv -verify %s
// RUN: %dxc -T ps_6_0 -HV 2021 -spirv -verify %s
// RUN: %dxc -T ps_6_0 -HV 202x -spirv -verify %s
// RUN: %dxc -T ps_6_0 -HV 2016 -DNO_SPIRV -verify %s
// RUN: %dxc -T ps_6_0 -HV 2017 -DNO_SPIRV -verify %s
// RUN: %dxc -T ps_6_0 -HV 2018 -DNO_SPIRV -verify %s
// RUN: %dxc -T ps_6_0 -HV 2021 -DNO_SPIRV -verify %s
// RUN: %dxc -T ps_6_0 -HV 202x -DNO_SPIRV -verify %s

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

#if __HLSL_VERSION >= 2021
void LocalUsing() {
  using namespace vk;
  SubpassInput input = defaultInput;
  SubpassInputMS ms = defaultMSInput;
}
#endif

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

#if __HLSL_VERSION > 2021 || defined(NO_SPIRV)
SubpassInput unqualifiedInput; // expected-error{{unknown type name 'SubpassInput'}}
SubpassInputMS unqualifiedMSInput; // expected-error{{unknown type name 'SubpassInputMS'}}
::SubpassInput globalInput; // expected-error{{no type named 'SubpassInput' in the global namespace}}
::SubpassInputMS globalMSInput; // expected-error{{no type named 'SubpassInputMS' in the global namespace}}
#else
SubpassInput legacyDefaultInput;
SubpassInputMS legacyDefaultMSInput;
::SubpassInput<float> legacyTypedInput;
::SubpassInputMS<uint4> legacyTypedMSInput;

void AcceptQualified(vk::SubpassInput<float> input,
                     vk::SubpassInputMS<uint4> ms) {}
void PassLegacyAliases(::SubpassInput<float> input,
                       ::SubpassInputMS<uint4> ms) {
  AcceptQualified(input, ms);
}

// Explicit imports must refer to the same templates as the implicit imports.
using vk::SubpassInput;
using vk::SubpassInputMS;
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
