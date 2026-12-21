// REQUIRES: dxil-1-10
// RUN: %dxc -T lib_6_10 -HV 2016 %s | FileCheck %s
// RUN: %dxc -T lib_6_10 -HV 2017 %s | FileCheck %s
// RUN: %dxc -T lib_6_10 -HV 2018 %s | FileCheck %s
// RUN: %dxc -T lib_6_10 -HV 2021 %s | FileCheck %s
// RUN: %dxc -T lib_6_10 -HV 202x %s | FileCheck %s

#if __HLSL_VERSION > 2021
#define NS hlsl::
#else
#define NS
#endif

struct [raypayload] Payload {
  float value : write(caller, closesthit) : read(caller);
};

// CHECK-LABEL: define void {{.*}}ClosestHit
// CHECK: call <9 x float> @dx.op.triangleObjectPosition.f32(i32 318)
// CHECK: extractelement <9 x float> {{.*}}, i32 0
// CHECK: extractelement <9 x float> {{.*}}, i32 4
// CHECK: extractelement <9 x float> {{.*}}, i32 8
// CHECK: fadd fast float
// CHECK: store float
[shader("closesthit")]
void ClosestHit(inout Payload payload,
                NS BuiltInTriangleIntersectionAttributes attributes) {
  NS BuiltInTrianglePositions positions = NS TriangleObjectPositions();
  payload.value = positions.p0.x + positions.p1.y + positions.p2.z +
                  attributes.barycentrics.x + attributes.barycentrics.y;
}
