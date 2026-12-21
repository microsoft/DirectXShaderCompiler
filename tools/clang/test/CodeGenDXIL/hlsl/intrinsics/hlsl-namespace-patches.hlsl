// RUN: %dxc -T hs_6_0 -HV 202x %s | FileCheck %s
// RUN: %dxc -T hs_6_0 -HV 202x -fcgl %s | FileCheck %s --check-prefix=HL

struct Vertex { float4 position : POSITION; };
struct PatchData {
  float edges[3] : SV_TessFactor;
  float inside : SV_InsideTessFactor;
};

// HL: define void {{.*}}Constants
// HL-SAME: [3 x %struct.Vertex]* %input, [3 x %struct.Vertex]* %output)

PatchData Constants(hlsl::InputPatch<Vertex, 3> input,
                    hlsl::OutputPatch<Vertex, 3> output) {
  PatchData data;
  data.edges[0] = input[0].position.x;
  data.edges[1] = output[1].position.y;
  data.edges[2] = input.Length;
  data.inside = output.Length;
  return data;
}

[domain("tri")]
[partitioning("integer")]
[outputtopology("triangle_cw")]
[patchconstantfunc("Constants")]
[outputcontrolpoints(3)]
Vertex main(hlsl::InputPatch<Vertex, 3> input,
            uint id : SV_OutputControlPointID) {
  return input[id];
}

// CHECK: call float @dx.op.loadInput.f32(i32 4,
// CHECK: call float @dx.op.loadOutputControlPoint.f32(i32 103,
// CHECK: call void @dx.op.storePatchConstant.f32(i32 106,
// CHECK: call void @dx.op.storeOutput.f32(i32 5,
