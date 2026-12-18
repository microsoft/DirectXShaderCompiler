// RUN: %dxc -T gs_6_0 -HV 202x -DSTREAM=PointStream %s | FileCheck %s
// RUN: %dxc -T gs_6_0 -HV 202x -DSTREAM=LineStream %s | FileCheck %s
// RUN: %dxc -T gs_6_0 -HV 202x -DSTREAM=TriangleStream %s | FileCheck %s
// RUN: %dxc -T gs_6_0 -HV 202x -DSTREAM=TriangleStream -fcgl %s | FileCheck %s --check-prefix=HL

struct Vertex {
  float4 position : SV_Position;
};

// HL-NOT: class.hlsl::
// HL: %"class.TriangleStream<Vertex>" = type
// HL-NOT: class.hlsl::

void Emit(Vertex v, inout hlsl::STREAM<Vertex> stream) {
  stream.Append(v);
  stream.RestartStrip();
}

[maxvertexcount(3)]
void main(point Vertex input[1], inout hlsl::STREAM<Vertex> stream) {
  Emit(input[0], stream);
}

// CHECK: call void @dx.op.storeOutput.f32(i32 5,
// CHECK: call void @dx.op.emitStream(i32 97, i8 0)
// CHECK: call void @dx.op.cutStream(i32 98, i8 0)
