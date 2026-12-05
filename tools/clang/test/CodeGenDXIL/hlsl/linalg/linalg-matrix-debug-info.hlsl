// REQUIRES: dxil-1-10

// Debug info for __builtin_LinAlgMatrix must describe an opaque handle rather
// than a numeric scalar with an uninitialized encoding, and must survive an
// assembler round trip.

// RUN: %dxc -T cs_6_10 -E main -Od -Zi -Qembed_debug -enable-16bit-types %s -Fc %t.od.ll
// RUN: FileCheck %s --check-prefix=CHECK < %t.od.ll
// RUN: FileCheck %s --check-prefix=NO-BASIC < %t.od.ll
// RUN: %dxa %t.od.ll -o %t.od.dxil
// RUN: %dxc -T cs_6_10 -E main -O3 -Zi -Qembed_debug -enable-16bit-types %s -Fc %t.o3.ll
// RUN: FileCheck %s --check-prefix=CHECK < %t.o3.ll
// RUN: FileCheck %s --check-prefix=NO-BASIC < %t.o3.ll
// RUN: %dxa %t.o3.ll -o %t.o3.dxil

// RUN: %dxc -T cs_6_10 -E main -fcgl -Zi -enable-16bit-types %s > %t.fcgl.ll
// RUN: FileCheck %s --check-prefix=SHAPES < %t.fcgl.ll
// RUN: FileCheck %s --check-prefix=NO-BASIC < %t.fcgl.ll

// The handle is opaque, so PIX must skip over it without corrupting the
// offset of the scalar that follows it.
// RUN: %dxc -T cs_6_10 -E main -O3 -Zi -enable-16bit-types %s | %dxopt - -S -dxil-dbg-value-to-dbg-declare | FileCheck %s --check-prefix=PIX

#include <dx/linalg.h>

using RawMatrix = __builtin_LinAlgMatrix
    [[__LinAlgMatrix_Attributes(8, 16, 16, 2, 1)]];
using Matrix = dx::linalg::Matrix<dx::linalg::ComponentType::F16, 16, 16,
                                  dx::linalg::MatrixUse::Accumulator,
                                  dx::linalg::MatrixScope::Wave>;

ByteAddressBuffer Input : register(t0);
RWByteAddressBuffer Output : register(u1);

struct Container {
  RawMatrix handle;
  float scalar;
};

RawMatrix passthrough(RawMatrix m) { return m; }

[numthreads(32, 1, 1)]
void main(uint tid : SV_GroupIndex) {
  RawMatrix matrix;
  dx::__builtin_LinAlg_MatrixLoadFromDescriptor(matrix, Input, 0, 32, 0, 128);
  dx::__builtin_LinAlg_MatrixStoreToDescriptor(passthrough(matrix), Output, 0,
                                               32, 0, 128);

  RawMatrix matrices[2];
  Matrix wrapper;

  Container container;
  container.scalar = Input.Load<float>(tid * 4);
  Output.Store<float>(512, container.scalar);
}

// NO-BASIC runs as its own FileCheck pass so it scans the whole output, not
// just the gaps between DAG matches.
// NO-BASIC-NOT: !DIBasicType(name: "__builtin_LinAlgMatrix"

// CHECK-DAG: [[RAW:![0-9]+]] = !DIDerivedType(tag: DW_TAG_typedef, name: "RawMatrix", {{.*}}baseType: [[MAT:![0-9]+]])
// CHECK-DAG: [[MAT]] = !DICompositeType(tag: DW_TAG_structure_type, name: "__builtin_LinAlgMatrix", size: 32, align: 32)
// CHECK-DAG: !DILocalVariable(tag: DW_TAG_auto_variable, name: "matrix", {{.*}}type: [[RAW]])

// SHAPES-DAG: [[RAW:![0-9]+]] = !DIDerivedType(tag: DW_TAG_typedef, name: "RawMatrix", {{.*}}baseType: [[MAT:![0-9]+]])
// SHAPES-DAG: [[MAT]] = !DICompositeType(tag: DW_TAG_structure_type, name: "__builtin_LinAlgMatrix", size: 32, align: 32)
// SHAPES-DAG: !DILocalVariable(tag: DW_TAG_auto_variable, name: "matrix", {{.*}}type: [[RAW]])
// SHAPES-DAG: !DILocalVariable(tag: DW_TAG_auto_variable, name: "matrices", {{.*}}type: [[ARR:![0-9]+]])
// SHAPES-DAG: [[ARR]] = !DICompositeType(tag: DW_TAG_array_type, baseType: [[RAW]], size: 64, align: 32
// SHAPES-DAG: !DIDerivedType(tag: DW_TAG_member, name: "handle", {{.*}}baseType: [[RAW]], size: 32, align: 32)
// SHAPES-DAG: !DIDerivedType(tag: DW_TAG_member, name: "scalar", {{.*}}size: 32, align: 32, offset: 32)
// SHAPES-DAG: !DILocalVariable(tag: DW_TAG_arg_variable, name: "m", {{.*}}type: [[RAW]])
// SHAPES-DAG: !DIDerivedType(tag: DW_TAG_member, name: "__handle", {{.*}}baseType: [[HANDLET:![0-9]+]]
// SHAPES-DAG: [[HANDLET]] = !DIDerivedType(tag: DW_TAG_typedef, name: "HandleT", {{.*}}baseType: [[MAT]])

// PIX: call void @llvm.dbg.declare(metadata {{.*}}, metadata [[CONTAINER:![0-9]+]], metadata [[SCALAR_PIECE:![0-9]+]])
// PIX-DAG: [[CONTAINER]] = !DILocalVariable(tag: DW_TAG_auto_variable, name: "container"
// PIX-DAG: [[SCALAR_PIECE]] = !DIExpression(DW_OP_bit_piece, 32, 32)