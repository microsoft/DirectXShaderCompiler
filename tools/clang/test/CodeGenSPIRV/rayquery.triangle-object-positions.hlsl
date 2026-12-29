// RUN: %dxc -T cs_6_10 -E main -fspv-target-env=vulkan1.2 -fcgl %s -spirv | FileCheck %s
// RUN: %dxc -T cs_6_10 -E main -HV 202x -fspv-target-env=vulkan1.2 -fcgl %s -spirv | FileCheck %s

// Run legalization, optimization, and validation too.
// RUN: %dxc -T cs_6_10 -E main -fspv-target-env=vulkan1.2 %s -spirv | FileCheck %s --check-prefix=OPT
// RUN: %dxc -T cs_6_10 -E main -fspv-target-env=vulkan1.2 -O0 %s -spirv | FileCheck %s --check-prefix=OPT

// RUN: not %dxc -T cs_6_10 -E main -fspv-target-env=vulkan1.2 -fspv-extension=SPV_KHR_ray_query -fcgl %s -spirv 2>&1 | FileCheck %s --check-prefix=EXT

// CHECK-NOT: OpCapability RayTracingPositionFetchKHR
// CHECK-DAG: OpCapability RayQueryKHR
// CHECK-DAG: OpCapability RayQueryPositionFetchKHR
// CHECK-DAG: OpExtension "SPV_KHR_ray_query"
// CHECK-DAG: OpExtension "SPV_KHR_ray_tracing_position_fetch"

// CHECK-DAG: [[ARR:%[_a-zA-Z0-9]+]] = OpTypeArray %v3float %uint_3
// CHECK-DAG: %BuiltInTrianglePositions = OpTypeStruct %v3float %v3float %v3float

// OPT-DAG: OpCapability RayQueryPositionFetchKHR
// OPT-DAG: OpExtension "SPV_KHR_ray_tracing_position_fetch"
// OPT:     OpRayQueryGetIntersectionTriangleVertexPositionsKHR {{%[_a-zA-Z0-9]+}} {{%[_a-zA-Z0-9]+}} %uint_0
// OPT:     OpRayQueryGetIntersectionTriangleVertexPositionsKHR {{%[_a-zA-Z0-9]+}} {{%[_a-zA-Z0-9]+}} %uint_1

#if __HLSL_VERSION > 2021
// HLSL 202x declares the built-in types and functions in the hlsl namespace.
using namespace hlsl;
#endif

RaytracingAccelerationStructure Scene;
RWStructuredBuffer<float3> Output;

[numthreads(1, 1, 1)]
void main() {
  RayDesc ray = {float3(0, 0, 0), 0.0, float3(0, 0, 1), 1000.0};
  RayQuery<RAY_FLAG_NONE> q;
  q.TraceRayInline(Scene, RAY_FLAG_NONE, 0xFF, ray);

  while (q.Proceed()) {
    if (q.CandidateType() == CANDIDATE_NON_OPAQUE_TRIANGLE) {
// The instruction returns an array, but the HLSL result is a struct.
// CHECK:      [[CAND:%[0-9]+]] = OpRayQueryGetIntersectionTriangleVertexPositionsKHR [[ARR]] %q %uint_0
// CHECK-NEXT: [[P0:%[0-9]+]] = OpCompositeExtract %v3float [[CAND]] 0
// CHECK-NEXT: [[P1:%[0-9]+]] = OpCompositeExtract %v3float [[CAND]] 1
// CHECK-NEXT: [[P2:%[0-9]+]] = OpCompositeExtract %v3float [[CAND]] 2
// CHECK-NEXT: [[RES:%[0-9]+]] = OpCompositeConstruct %BuiltInTrianglePositions [[P0]] [[P1]] [[P2]]
// CHECK-NEXT: OpStore %candidate [[RES]]
// EXT: [[@LINE+1]]:{{[0-9]+}}: error: SPIR-V extension 'SPV_KHR_ray_tracing_position_fetch' required for RayQuery triangle object positions but not permitted to use
      BuiltInTrianglePositions candidate = q.CandidateTriangleObjectPositions();
      Output[0] = candidate.p0 + candidate.p1 + candidate.p2;
    }
  }

  if (q.CommittedStatus() == COMMITTED_TRIANGLE_HIT) {
// Access a member of the result directly, without a named variable.
// CHECK:      [[COMM:%[0-9]+]] = OpRayQueryGetIntersectionTriangleVertexPositionsKHR [[ARR]] %q %uint_1
// CHECK:      [[RES:%[0-9]+]] = OpCompositeConstruct %BuiltInTrianglePositions
// CHECK:      OpStore {{%[0-9]+}} {{%[0-9]+}}
    Output[1] = q.CommittedTriangleObjectPositions().p1;
  }
}
