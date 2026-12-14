// RUN: %dxc -T ps_6_6 -HV 202x %s | FileCheck %s
// RUN: %dxc -T ps_6_6 -HV 202x -fcgl %s | FileCheck %s --check-prefix=HL

// Keep the backend resource type names independent of the source namespace.
// HL-DAG: %struct.SamplerState = type { i32 }
// HL-DAG: %struct.SamplerComparisonState = type { i32 }
// HL-DAG: %struct.ByteAddressBuffer = type { i32 }
// HL-DAG: %struct.RWByteAddressBuffer = type { i32 }
// HL-DAG: %struct.RasterizerOrderedByteAddressBuffer = type { i32 }

hlsl::Texture2D<float> texture;
hlsl::SamplerState ordinarySampler;
hlsl::sampler aliasSampler;
hlsl::SamplerComparisonState comparisonSampler;
hlsl::ByteAddressBuffer input;
hlsl::RWByteAddressBuffer output;
hlsl::RasterizerOrderedByteAddressBuffer orderedOutput;

float main(float2 uv : TEXCOORD) : SV_Target {
  float sampled = texture.Sample(ordinarySampler, uv);
  float aliased = texture.Sample(aliasSampler, uv);
  float compared = texture.SampleCmp(comparisonSampler, uv, 0.5);
  uint value = input.Load(0);
  uint previous;
  output.InterlockedAdd(0, value, previous);
  output.Store(4, previous);
  orderedOutput.Store(0, value);
  return sampled + aliased + compared;
}

// CHECK: call %dx.types.ResRet.f32 @dx.op.sample.f32(i32 60,
// CHECK: call %dx.types.ResRet.f32 @dx.op.sample.f32(i32 60,
// CHECK: call %dx.types.ResRet.f32 @dx.op.sampleCmp.f32(i32 64,
// CHECK: call %dx.types.ResRet.i32 @dx.op.rawBufferLoad.i32(i32 139,
// CHECK: call i32 @dx.op.atomicBinOp.i32(i32 78,
// CHECK: call void @dx.op.rawBufferStore.i32(i32 140,
// CHECK: call void @dx.op.rawBufferStore.i32(i32 140,
