// RUN: %dxc -T ps_6_0 -E main -fspv-debug=vulkan -fcgl %s -spirv | FileCheck %s

uniform float highReg : register(c10);
uniform float lowReg  : register(c1);

float4 main() : SV_Target {
    return float4(highReg, lowReg, 0, 1);
}

// The composite must cover the highest-offset member (c10: 164 bytes, 1312
// bits), not just the last-declared one.
// CHECK: DebugTypeComposite {{.*}} %uint_1312{{ }}
