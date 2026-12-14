// RUN: %dxc -T ps_6_6 -HV 202x %s | FileCheck %s
// RUN: %dxc -T ps_6_6 -HV 202x -fcgl %s | FileCheck %s --check-prefix=HL
// RUN: %dxc -T ps_6_6 -HV 202x -DRESOURCE_FIRST %s | FileCheck %s --check-prefix=RESOURCE
// RUN: %dxc -T ps_6_6 -HV 202x -DRESOURCE_FIRST -fcgl %s | FileCheck %s --check-prefixes=HL,RESOURCE-HL
// RUN: %dxc -T ps_6_6 -HV 202x -DRESOURCE_LAST %s | FileCheck %s --check-prefixes=RESOURCE,CBUFFER
// RUN: %dxc -T ps_6_6 -HV 202x -DRESOURCE_LAST -fcgl %s | FileCheck %s --check-prefixes=HL,RESOURCE-HL

#ifdef RESOURCE_FIRST
hlsl::ByteAddressBuffer input;
#endif

struct ByteAddressBuffer { uint value; };
struct SamplerState { uint value; };
template <typename T> struct PointStream { T value; };
template <uint Flags> class RayQuery { uint value; };

struct Payload { uint value; };
struct ByteAddressBufferData { uint value; };
template <typename T> struct UserRecord { T value; };
namespace custom {
struct ByteAddressBuffer { uint value; };
}

uint Splat(uint value) {
  ByteAddressBuffer buffer = (ByteAddressBuffer)value;
  SamplerState sampler = (SamplerState)value;
  PointStream<uint> stream = (PointStream<uint>)value;
  RayQuery<0> query = (RayQuery<0>)value;
  Payload payload = (Payload)value;
  ByteAddressBufferData data = (ByteAddressBufferData)value;
  UserRecord<uint> record = (UserRecord<uint>)value;
  custom::ByteAddressBuffer qualified = (custom::ByteAddressBuffer)value;
  return buffer.value + sampler.value + stream.value + query.value +
         payload.value + data.value + record.value + qualified.value;
}

#ifdef RESOURCE_LAST
hlsl::ByteAddressBuffer input;
hlsl::ConstantBuffer<ByteAddressBuffer> constants[2];
#endif

uint main(uint value : INPUT) : SV_Target {
#ifdef RESOURCE_FIRST
  value += input.Load(0);
#endif
  uint result = Splat(value);
#ifdef RESOURCE_LAST
  result += input.Load(0) + constants[0].value;
#endif
  return result;
}

// HL-DAG: %struct.user.ByteAddressBuffer = type { i32 }
// HL-DAG: %struct.user.SamplerState = type { i32 }
// HL-DAG: %"struct.user.PointStream<unsigned int>" = type { i32 }
// HL-DAG: %"class.user.RayQuery<0>" = type { i32 }
// HL-DAG: %struct.Payload = type { i32 }
// HL-DAG: %struct.ByteAddressBufferData = type { i32 }
// HL-DAG: %"struct.UserRecord<unsigned int>" = type { i32 }
// HL-DAG: %"struct.custom::ByteAddressBuffer" = type { i32 }
// RESOURCE-HL-DAG: %struct.ByteAddressBuffer = type { i32 }

// CHECK-NOT: @dx.op.createHandle
// CHECK: %[[VALUE:[0-9]+]] = call i32 @dx.op.loadInput.i32
// CHECK-NOT: @dx.op.createHandle
// CHECK: %[[RESULT:[0-9]+]] = shl i32 %[[VALUE]], 3
// CHECK-NOT: @dx.op.createHandle
// CHECK: call void @dx.op.storeOutput.i32(i32 5, i32 0, i32 0, i8 0, i32 %[[RESULT]])
// CHECK-NOT: @dx.op.createHandle
// RESOURCE: call %dx.types.ResRet.i32 @dx.op.rawBufferLoad.i32(i32 139,
// CBUFFER: call %dx.types.CBufRet.i32 @dx.op.cbufferLoadLegacy.i32(i32 59,
// RESOURCE: call void @dx.op.storeOutput.i32(i32 5, i32 0, i32 0, i8 0, i32
