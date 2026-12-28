// RUN: %dxc -T ps_6_2 -E main -enable-16bit-types -fcgl %s -spirv | FileCheck %s
// RUN: %dxc -T ps_6_2 -E main -enable-16bit-types -spirv %s -Fo %t.spv

float4 main(float4 pos : SV_Position) : SV_Target {
  half a = (half)pos.x;
  half4 b = (half4)pos;
  half2x3 c = half2x3(b.xyz, b.yzw);
  half1x1 d = half1x1((half)pos.y);

  // CHECK:      [[a:%[0-9]+]] = OpLoad %half %a
  // CHECK-NEXT: [[wide:%[0-9]+]] = OpFConvert %float [[a]]
  // CHECK-NEXT: [[fw:%[0-9]+]] = OpFwidth %float [[wide]]
  // CHECK-NEXT: OpFConvert %half [[fw]]
  half fwa = fwidth(a);

  // CHECK:      [[b:%[0-9]+]] = OpLoad %v4half %b
  // CHECK-NEXT: [[wide:%[0-9]+]] = OpFConvert %v4float [[b]]
  // CHECK-NEXT: [[fw:%[0-9]+]] = OpFwidth %v4float [[wide]]
  // CHECK-NEXT: OpFConvert %v4half [[fw]]
  half4 fwb = fwidth(b);

  // CHECK:      [[c:%[0-9]+]] = OpLoad %mat2v3half %c
  // CHECK-NEXT: [[r0:%[0-9]+]] = OpCompositeExtract %v3half [[c]] 0
  // CHECK-NEXT: [[wide:%[0-9]+]] = OpFConvert %v3float [[r0]]
  // CHECK-NEXT: [[fw:%[0-9]+]] = OpFwidth %v3float [[wide]]
  // CHECK-NEXT: [[fw0:%[0-9]+]] = OpFConvert %v3half [[fw]]
  // CHECK-NEXT: [[r1:%[0-9]+]] = OpCompositeExtract %v3half [[c]] 1
  // CHECK-NEXT: [[wide:%[0-9]+]] = OpFConvert %v3float [[r1]]
  // CHECK-NEXT: [[fw:%[0-9]+]] = OpFwidth %v3float [[wide]]
  // CHECK-NEXT: [[fw1:%[0-9]+]] = OpFConvert %v3half [[fw]]
  // CHECK-NEXT: OpCompositeConstruct %mat2v3half [[fw0]] [[fw1]]
  half2x3 fwc = fwidth(c);

  // CHECK:      [[d:%[0-9]+]] = OpLoad %half %d
  // CHECK-NEXT: [[wide:%[0-9]+]] = OpFConvert %float [[d]]
  // CHECK-NEXT: [[fw:%[0-9]+]] = OpFwidth %float [[wide]]
  // CHECK-NEXT: OpFConvert %half [[fw]]
  half1x1 fwd = fwidth(d);

  return fwa + fwb + half4(fwc[0] + fwc[1], fwd[0][0]);
}
