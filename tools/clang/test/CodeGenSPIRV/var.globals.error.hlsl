// RUN: not %dxc -T vs_6_0 -E main -fcgl  %s -spirv  2>&1 | FileCheck %s
// RUN: %dxc -T vs_6_0 -E main %s -spirv -verify
// Note: this test uses FileCheck instead of -verify because the error
// diagnostic comes from the code generation layer instead of sema.
[[vk::binding(10, 2)]] float4 gVec = 1.0; // expected-warning{{initializer for a variable in a cbuffer will be ignored}}

float4 main() : A { return gVec; }

// CHECK: error: variable 'gVec' will be placed in $Globals so cannot have vk::binding attribute
