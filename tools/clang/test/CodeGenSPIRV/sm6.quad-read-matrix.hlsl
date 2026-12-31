// RUN: %dxc -T cs_6_0 -E main -fspv-target-env=vulkan1.1 -fcgl  %s -spirv | FileCheck %s

// The quad operations only accept scalars and vectors, so each row of a matrix
// must be passed to its own operation.

struct S {
    column_major float2x3 f;
       row_major   int3x2 i;
       row_major  bool2x2 b;
                 float2x2 d;
                 float1x3 r;
                   int3x1 c;
};

RWStructuredBuffer<S> values;

[numthreads(4, 1, 1)]
void main(uint3 id: SV_DispatchThreadID) {
    uint x = id.x;

// CHECK:         [[f:%[0-9]+]] = OpLoad %mat2v3float
// CHECK-NEXT:   [[f0:%[0-9]+]] = OpCompositeExtract %v3float [[f]] 0
// CHECK-NEXT:  [[qf0:%[0-9]+]] = OpGroupNonUniformQuadBroadcast %v3float %uint_3 [[f0]] %uint_3
// CHECK-NEXT:   [[f1:%[0-9]+]] = OpCompositeExtract %v3float [[f]] 1
// CHECK-NEXT:  [[qf1:%[0-9]+]] = OpGroupNonUniformQuadBroadcast %v3float %uint_3 [[f1]] %uint_3
// CHECK-NEXT:      {{%[0-9]+}} = OpCompositeConstruct %mat2v3float [[qf0]] [[qf1]]
    values[x].f = QuadReadLaneAt(values[x].f, 3);

// Non-floating-point matrices are arrays of vectors.
// CHECK:         [[i:%[0-9]+]] = OpLoad %_arr_v2int_uint_3
// CHECK-NEXT:   [[i0:%[0-9]+]] = OpCompositeExtract %v2int [[i]] 0
// CHECK-NEXT:  [[qi0:%[0-9]+]] = OpGroupNonUniformQuadSwap %v2int %uint_3 [[i0]] %uint_0
// CHECK-NEXT:   [[i1:%[0-9]+]] = OpCompositeExtract %v2int [[i]] 1
// CHECK-NEXT:  [[qi1:%[0-9]+]] = OpGroupNonUniformQuadSwap %v2int %uint_3 [[i1]] %uint_0
// CHECK-NEXT:   [[i2:%[0-9]+]] = OpCompositeExtract %v2int [[i]] 2
// CHECK-NEXT:  [[qi2:%[0-9]+]] = OpGroupNonUniformQuadSwap %v2int %uint_3 [[i2]] %uint_0
// CHECK-NEXT:      {{%[0-9]+}} = OpCompositeConstruct %_arr_v2int_uint_3_0 [[qi0]] [[qi1]] [[qi2]]
    values[x].i = QuadReadAcrossX(values[x].i);

// Boolean matrices are converted to floating-point ones for the operation.
// CHECK:         [[b:%[0-9]+]] = OpCompositeConstruct %mat2v2float
// CHECK-NEXT:   [[b0:%[0-9]+]] = OpCompositeExtract %v2float [[b]] 0
// CHECK-NEXT:  [[qb0:%[0-9]+]] = OpGroupNonUniformQuadSwap %v2float %uint_3 [[b0]] %uint_1
// CHECK-NEXT:   [[b1:%[0-9]+]] = OpCompositeExtract %v2float [[b]] 1
// CHECK-NEXT:  [[qb1:%[0-9]+]] = OpGroupNonUniformQuadSwap %v2float %uint_3 [[b1]] %uint_1
// CHECK-NEXT:      {{%[0-9]+}} = OpCompositeConstruct %mat2v2float [[qb0]] [[qb1]]
    values[x].b = QuadReadAcrossY(values[x].b);

// CHECK:         [[d:%[0-9]+]] = OpLoad %mat2v2float
// CHECK-NEXT:   [[d0:%[0-9]+]] = OpCompositeExtract %v2float [[d]] 0
// CHECK-NEXT:  [[qd0:%[0-9]+]] = OpGroupNonUniformQuadSwap %v2float %uint_3 [[d0]] %uint_2
// CHECK-NEXT:   [[d1:%[0-9]+]] = OpCompositeExtract %v2float [[d]] 1
// CHECK-NEXT:  [[qd1:%[0-9]+]] = OpGroupNonUniformQuadSwap %v2float %uint_3 [[d1]] %uint_2
// CHECK-NEXT:      {{%[0-9]+}} = OpCompositeConstruct %mat2v2float [[qd0]] [[qd1]]
    values[x].d = QuadReadAcrossDiagonal(values[x].d);

// Matrices with a single row or column are vectors.
// CHECK:         [[r:%[0-9]+]] = OpLoad %v3float
// CHECK-NEXT:      {{%[0-9]+}} = OpGroupNonUniformQuadBroadcast %v3float %uint_3 [[r]] %uint_2
    values[x].r = QuadReadLaneAt(values[x].r, 2);

// CHECK:         [[c:%[0-9]+]] = OpLoad %v3int
// CHECK-NEXT:      {{%[0-9]+}} = OpGroupNonUniformQuadSwap %v3int %uint_3 [[c]] %uint_1
    values[x].c = QuadReadAcrossY(values[x].c);
}
