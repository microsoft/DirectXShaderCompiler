// RUN: %dxc -T lib_6_10 -fspv-target-env=vulkan1.1spirv1.4 -fcgl %s -spirv | FileCheck %s
// RUN: %dxc -T lib_6_10 -fspv-target-env=vulkan1.2 -fcgl %s -spirv | FileCheck %s
// RUN: %dxc -T lib_6_10 -HV 202x -fspv-target-env=vulkan1.2 -fcgl %s -spirv | FileCheck %s

// Run legalization, optimization, and validation too. The validator requires
// the built-in to be a float3[3] that only hit shaders reference.
// RUN: %dxc -T lib_6_10 -fspv-target-env=vulkan1.2 %s -spirv | FileCheck %s --check-prefix=OPT
// RUN: %dxc -T lib_6_10 -fspv-target-env=vulkan1.2 -O0 %s -spirv | FileCheck %s --check-prefix=OPT

// CHECK-DAG: OpCapability RayTracingKHR
// CHECK-DAG: OpCapability RayTracingPositionFetchKHR
// CHECK-DAG: OpExtension "SPV_KHR_ray_tracing"
// CHECK-DAG: OpExtension "SPV_KHR_ray_tracing_position_fetch"

// Both entry points share a single built-in variable.
// CHECK:     OpDecorate [[POS:%[0-9]+]] BuiltIn HitTriangleVertexPositionsKHR
// CHECK-NOT: BuiltIn HitTriangleVertexPositionsKHR

// CHECK-DAG: [[ARR:%[_a-zA-Z0-9]+]] = OpTypeArray %v3float %uint_3
// CHECK-DAG: [[PTR:%[_a-zA-Z0-9]+]] = OpTypePointer Input [[ARR]]
// CHECK-DAG: %BuiltInTrianglePositions = OpTypeStruct %v3float %v3float %v3float
// CHECK:     [[POS]] = OpVariable [[PTR]] Input

// OPT-DAG: OpCapability RayTracingPositionFetchKHR
// OPT-DAG: OpExtension "SPV_KHR_ray_tracing_position_fetch"
// OPT-DAG: OpEntryPoint ClosestHitKHR %ClosestHit "ClosestHit" {{.*}}[[POS:%[0-9]+]]
// OPT-DAG: OpEntryPoint AnyHitKHR %AnyHit "AnyHit" {{.*}}[[POS]]
// OPT:     OpDecorate [[POS]] BuiltIn HitTriangleVertexPositionsKHR

#if __HLSL_VERSION > 2021
// HLSL 202x declares the built-in types and functions in the hlsl namespace.
using namespace hlsl;
#endif

struct [raypayload] Payload {
  float4 color : write(caller, closesthit, anyhit) : read(caller);
};

// The built-in is an array, but the HLSL result is a struct.
// CHECK-LABEL: %src_ClosestHit = OpFunction
// CHECK:       [[LD:%[0-9]+]] = OpLoad [[ARR]] [[POS]]
// CHECK-NEXT:  [[P0:%[0-9]+]] = OpCompositeExtract %v3float [[LD]] 0
// CHECK-NEXT:  [[P1:%[0-9]+]] = OpCompositeExtract %v3float [[LD]] 1
// CHECK-NEXT:  [[P2:%[0-9]+]] = OpCompositeExtract %v3float [[LD]] 2
// CHECK-NEXT:  [[RES:%[0-9]+]] = OpCompositeConstruct %BuiltInTrianglePositions [[P0]] [[P1]] [[P2]]
// CHECK-NEXT:  OpStore %positions [[RES]]
// CHECK-NOT:   OpGroupNonUniform
// CHECK:       OpFunctionEnd
[shader("closesthit")]
void ClosestHit(inout Payload payload, in BuiltInTriangleIntersectionAttributes attr) {
  BuiltInTrianglePositions positions = TriangleObjectPositions();
  payload.color = float4(positions.p0.x, positions.p1.y, positions.p2.z, 1.0);
}

// Access a member of the result directly, without a named variable.
// CHECK-LABEL: %src_AnyHit = OpFunction
// CHECK:       [[LD:%[0-9]+]] = OpLoad [[ARR]] [[POS]]
// CHECK:       [[RES:%[0-9]+]] = OpCompositeConstruct %BuiltInTrianglePositions
// CHECK:       OpFunctionEnd
[shader("anyhit")]
void AnyHit(inout Payload payload, in BuiltInTriangleIntersectionAttributes attr) {
  payload.color = float4(TriangleObjectPositions().p1, 1.0);
}
