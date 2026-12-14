// RUN: %dxc -T cs_6_2 -E main -enable-16bit-types %s -spirv | FileCheck %s

// No -fcgl, so spirv-val runs on the output.

// Constant arguments fold, and the specular term is pow(0.5, 2) = 0.25.
// CHECK: OpConstantComposite %v4float %float_1 %float_0_25 %float_0_25 %float_1

// CHECK: OpExtInst %float {{%[0-9]+}} Pow
// CHECK: OpExtInst %half {{%[0-9]+}} Pow
// CHECK: OpExtInst %half {{%[0-9]+}} Pow %half_0x1pn1 %half_0x1p_1

RWStructuredBuffer<float4> OutF : register(u0);
RWStructuredBuffer<half4> OutH : register(u1);
StructuredBuffer<float> InF : register(t0);
StructuredBuffer<half> InH : register(t1);

[numthreads(1, 1, 1)]
void main() {
  OutF[0] = lit(InF[0], InF[1], InF[2]);
  OutH[0] = lit(InH[0], InH[1], InH[2]);
  OutF[1] = lit(0.25, 0.5, 2.0);
  OutH[1] = lit((half)0.25, (half)0.5, (half)2.0);
}
