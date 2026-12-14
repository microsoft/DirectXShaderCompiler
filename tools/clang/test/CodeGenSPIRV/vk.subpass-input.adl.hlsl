// RUN: %dxc -T ps_6_0 -HV 2016 -spirv -verify %s
// RUN: %dxc -T ps_6_0 -HV 2017 -spirv -verify %s
// RUN: %dxc -T ps_6_0 -HV 2018 -spirv -verify %s
// RUN: %dxc -T ps_6_0 -HV 2021 -spirv -verify %s
// RUN: %dxc -T ps_6_0 -HV 202x -spirv -verify %s
// expected-no-diagnostics

#if __HLSL_VERSION > 2021
namespace vk {
#endif
float Read(vk::SubpassInput<float> input) {
  return input.SubpassLoad();
}
uint Read(vk::SubpassInputMS<uint> input) {
  return input.SubpassLoad(0);
}
#if __HLSL_VERSION > 2021
}
#endif

namespace caller {
void Read(float value) {}

void Test(vk::SubpassInput<float> input, vk::SubpassInputMS<uint> ms) {
  float value = Read(input);
  uint msValue = Read(ms);
}
}

void main() {}
