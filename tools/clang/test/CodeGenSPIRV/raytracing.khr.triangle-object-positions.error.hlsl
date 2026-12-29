// RUN: not %dxc -T lib_6_10 -fspv-target-env=vulkan1.1 -fcgl %s -spirv 2>&1 | FileCheck %s --check-prefix=ENV
// RUN: not %dxc -T lib_6_10 -fspv-target-env=vulkan1.2 -fspv-extension=SPV_KHR_ray_tracing -fcgl %s -spirv 2>&1 | FileCheck %s --check-prefix=EXT
// RUN: not %dxc -T lib_6_10 -fspv-target-env=vulkan1.2 -fspv-extension=SPV_NV_ray_tracing -fspv-extension=SPV_KHR_ray_tracing_position_fetch -fcgl %s -spirv 2>&1 | FileCheck %s --check-prefix=NV

struct [raypayload] Payload {
  float4 color : write(caller, closesthit) : read(caller);
};

[shader("closesthit")]
void main(inout Payload payload, in BuiltInTriangleIntersectionAttributes attr) {
// ENV: [[@LINE+3]]:{{[0-9]+}}: error: Vulkan 1.1 with SPIR-V 1.4 is required for TriangleObjectPositions() but not permitted to use
// EXT: [[@LINE+2]]:{{[0-9]+}}: error: SPIR-V extension 'SPV_KHR_ray_tracing_position_fetch' required for TriangleObjectPositions() but not permitted to use
// NV: [[@LINE+1]]:{{[0-9]+}}: error: SPIR-V extension 'SPV_KHR_ray_tracing' required for TriangleObjectPositions() but not permitted to use
  payload.color = float4(TriangleObjectPositions().p0, 1.0);
}
