// RUN: %dxc -T cs_6_0 -fspv-target-env=vulkan1.3 -spirv -verify %s
// RUN: %dxc -T cs_6_0 -fspv-target-env=vulkan1.3 -spirv -HV 2021 -verify %s
// RUN: %dxc -T cs_6_0 -fspv-target-env=vulkan1.3 -spirv -HV 202x -verify %s
// REQUIRES: spirv

// expected-no-diagnostics
#include <vk/khr/cooperative_matrix.h>

#if __HLSL_VERSION > 2021
using namespace hlsl;
#endif

[numthreads(64, 1, 1)]
void main() {
}
