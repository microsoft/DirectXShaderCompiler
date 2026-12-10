// RUN: %dxc -E main -T gs_6_0 %s | FileCheck %s

// An empty stream output element type flattens to nothing past the stream
// object. Make sure it compiles to an empty output signature instead of
// reading past the end of the flattened annotation list.

// CHECK: OutputTopology=point
// CHECK: SigOutputElements: 0
// CHECK: define void @main()

struct GSOut {};

[maxvertexcount(1)]
void main(inout PointStream<GSOut> stream) {}
