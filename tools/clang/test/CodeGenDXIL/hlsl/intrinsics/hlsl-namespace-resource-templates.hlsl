// RUN: %dxc -T ps_6_6 -HV 202x %s | FileCheck %s
// RUN: %dxc -T ps_6_6 -HV 202x -fcgl %s | FileCheck %s --check-prefix=HL

// HL-DAG: %"class.Buffer<float>" = type
// HL-DAG: %"class.RWBuffer<float>" = type
// HL-DAG: %"class.StructuredBuffer<float>" = type
// HL-DAG: %"class.RWStructuredBuffer<float>" = type
// HL-DAG: %"class.AppendStructuredBuffer<float>" = type
// HL-DAG: %"class.ConsumeStructuredBuffer<float>" = type
// HL-DAG: %"class.RasterizerOrderedBuffer<float>" = type
// HL-DAG: %"class.RasterizerOrderedStructuredBuffer<float>" = type
// HL-DAG: %"class.RWTexture2D<float>" = type
// HL-DAG: %"class.Texture2DMS<float, 4>" = type

hlsl::Buffer<float> typed;
hlsl::StructuredBuffer<float> structured;
hlsl::ConsumeStructuredBuffer<float> consume;
hlsl::RWBuffer<float> rwTyped;
hlsl::RWStructuredBuffer<float> rwStructured;
hlsl::AppendStructuredBuffer<float> append;
hlsl::RasterizerOrderedBuffer<float> rovTyped;
hlsl::RasterizerOrderedStructuredBuffer<float> rovStructured;
hlsl::RWTexture2D<float> rwTexture;
hlsl::Texture2DMS<float, 4> multisampled;

template <typename T>
float LoadFirst(hlsl::StructuredBuffer<T> buffer) {
  return buffer.Load(0);
}

void main(uint index : INDEX) {
  float value = typed.Load(index) + LoadFirst(structured) + consume.Consume();
  rwTyped[index] = value;
  rwStructured[index] = value;
  append.Append(value);
  rovTyped[index] = value;
  rovStructured[index] = value;
  rwTexture[uint2(index, 0)] = multisampled.Load(int2(index, 0), 2) + value;
}

// CHECK: call %dx.types.ResRet.f32 @dx.op.bufferLoad.f32
// CHECK: call %dx.types.ResRet.f32 @dx.op.rawBufferLoad.f32
// CHECK: call i32 @dx.op.bufferUpdateCounter(i32 70, {{.*}}, i8 -1)
// CHECK: call %dx.types.ResRet.f32 @dx.op.rawBufferLoad.f32
// CHECK: call void @dx.op.bufferStore.f32
// CHECK: call void @dx.op.rawBufferStore.f32
// CHECK: call i32 @dx.op.bufferUpdateCounter(i32 70, {{.*}}, i8 1)
// CHECK: call void @dx.op.rawBufferStore.f32
// CHECK: call void @dx.op.bufferStore.f32
// CHECK: call void @dx.op.rawBufferStore.f32
// CHECK: call %dx.types.ResRet.f32 @dx.op.textureLoad.f32(i32 66,
// CHECK: call void @dx.op.textureStore.f32(i32 67,
