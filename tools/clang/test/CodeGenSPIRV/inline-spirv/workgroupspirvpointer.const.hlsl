// RUN: %dxc -fspv-target-env=vulkan1.3 -T cs_6_0 -E main -spirv -HV 2021 %s -verify

#include <vk/khr/cooperative_matrix.h>

RWStructuredBuffer<int> data;

groupshared int shared_data[64];

[numthreads(64, 1, 1)] void main() {
  vk::WorkgroupSpirvPointer<int> p = vk::GetGroupSharedAddress(shared_data[0]); // expected-note{{variable 'p' declared const here}}
  if (data[0] > 10 ) {
    p = vk::GetGroupSharedAddress(shared_data[0]); // expected-error{{cannot assign to variable 'p' with const-qualified type}}
  }
}
