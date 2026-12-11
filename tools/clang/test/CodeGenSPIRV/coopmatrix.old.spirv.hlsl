// RUN: %dxc -fspv-target-env=vulkan1.1 -T cs_6_0 -E main -spirv -HV 2021 -DTYPE=int %s -verify

// expected-error@vk/khr/cooperative_matrix.h:*{{"CooperativeMatrix requires a minimum of SPIR-V 1.6"}}
#include <vk/khr/cooperative_matrix.h>

[numthreads(64, 1, 1)] void main() {
}
