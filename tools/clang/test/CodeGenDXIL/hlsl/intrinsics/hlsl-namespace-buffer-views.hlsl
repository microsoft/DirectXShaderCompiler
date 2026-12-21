// RUN: %dxc -T ps_6_0 -HV 2016 %s | FileCheck %s
// RUN: %dxc -T ps_6_0 -HV 2017 %s | FileCheck %s
// RUN: %dxc -T ps_6_0 -HV 2018 %s | FileCheck %s
// RUN: %dxc -T ps_6_0 -HV 2021 %s | FileCheck %s
// RUN: %dxc -T ps_6_0 -HV 202x %s | FileCheck %s

#if __HLSL_VERSION > 2021
#define NS hlsl::
#else
#define NS
#endif

struct Data {
  float value;
};

NS ConstantBuffer<Data> constants : register(b0);
NS TextureBuffer<Data> textureBuffer : register(t0);

float main() : SV_Target {
  return constants.value + textureBuffer.value;
}

// CHECK-DAG: call %dx.types.CBufRet.f32 @dx.op.cbufferLoadLegacy.f32
// CHECK-DAG: call %dx.types.ResRet.i32 @dx.op.bufferLoad.i32
// CHECK: fadd fast float
// CHECK: call void @dx.op.storeOutput.f32
