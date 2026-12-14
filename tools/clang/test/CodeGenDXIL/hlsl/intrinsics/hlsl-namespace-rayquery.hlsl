// RUN: %dxc -T vs_6_5 -HV 2016 %s | FileCheck %s
// RUN: %dxc -T vs_6_5 -HV 2017 %s | FileCheck %s
// RUN: %dxc -T vs_6_5 -HV 2018 %s | FileCheck %s
// RUN: %dxc -T vs_6_5 -HV 2021 %s | FileCheck %s
// RUN: %dxc -T vs_6_5 -HV 202x %s | FileCheck %s

#if __HLSL_VERSION > 2021
#define NS hlsl::
#else
#define NS
#endif

NS RaytracingAccelerationStructure scene;

uint Trace(NS RayQuery<RAY_FLAG_FORCE_OPAQUE, 0> query, NS RayDesc ray) {
  query.TraceRayInline(scene, RAY_FLAG_NONE, 255, ray);
  while (query.Proceed()) {}
  return query.CommittedStatus();
}

uint main(NS RayDesc ray : RAYDESC) : OUT {
  NS RayQuery<RAY_FLAG_FORCE_OPAQUE> query =
      NS RayQuery<RAY_FLAG_FORCE_OPAQUE>();
  return Trace(query, ray);
}

// CHECK: %[[QUERY:[^ ]+]] = call i32 @dx.op.allocateRayQuery(i32 178, i32 1)
// CHECK: call void @dx.op.rayQuery_TraceRayInline(i32 179, i32 %[[QUERY]],
// CHECK: call i1 @dx.op.rayQuery_Proceed.i1(i32 180, i32 %[[QUERY]])
// CHECK: call i32 @dx.op.rayQuery_StateScalar.i32(i32 184, i32 %[[QUERY]])
// CHECK: call void @dx.op.storeOutput.i32
