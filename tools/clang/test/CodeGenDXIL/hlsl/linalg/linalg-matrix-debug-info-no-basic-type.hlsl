// REQUIRES: dxil-1-10

// Check each form of the debug info emitted by the regression test.

// RUN: %dxc -T cs_6_10 -E main -Od -Zi -Qembed_debug -enable-16bit-types %S/linalg-matrix-debug-info.hlsl -Fc %t.od.ll
// RUN: FileCheck %s < %t.od.ll
// RUN: %dxc -T cs_6_10 -E main -O3 -Zi -Qembed_debug -enable-16bit-types %S/linalg-matrix-debug-info.hlsl -Fc %t.o3.ll
// RUN: FileCheck %s < %t.o3.ll
// RUN: %dxc -T cs_6_10 -E main -fcgl -Zi -enable-16bit-types %S/linalg-matrix-debug-info.hlsl | FileCheck %s

// CHECK-NOT: !DIBasicType(name: "__builtin_LinAlgMatrix"
