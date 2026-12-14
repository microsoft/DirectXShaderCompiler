// RUN: %dxc -T vs_6_0 -E main -fcgl  %s -spirv | FileCheck %s

RWBuffer<uint>     MyRWBuffer;
RWTexture2D<int>   MyRWTexture;
RWBuffer<uint4>    MyRWBuffer4;
RWTexture3D<uint3> MyRWTexture3;
RWTexture2D<float4> MyRWTextures[2];

// CHECK:      [[c25:%[0-9]+]] = OpConstantComposite %v3uint %uint_25 %uint_25 %uint_25
// CHECK:      [[c26:%[0-9]+]] = OpConstantComposite %v4uint %uint_26 %uint_26 %uint_26 %uint_26
// CHECK:      [[c28:%[0-9]+]] = OpConstantComposite %v2uint %uint_28 %uint_28

void main() {
    // <scalar-value>.x
// CHECK:      [[buf:%[0-9]+]] = OpLoad %type_buffer_image %MyRWBuffer
// CHECK-NEXT:                OpImageWrite [[buf]] %uint_1 %uint_15
    MyRWBuffer[1].x = 15;

    // <scalar-value>.x
// CHECK:      [[tex:%[0-9]+]] = OpLoad %type_2d_image %MyRWTexture
// CHECK-NEXT:                OpImageWrite [[tex]] {{%[0-9]+}} %int_16
    MyRWTexture[uint2(2, 3)].x = 16;

    // Out-of-order swizzling
// CHECK:      [[buf_0:%[0-9]+]] = OpLoad %type_buffer_image_0 %MyRWBuffer4
// CHECK-NEXT: [[old:%[0-9]+]] = OpImageRead %v4uint [[buf_0]] %uint_4 None
// CHECK-NEXT: [[new:%[0-9]+]] = OpVectorShuffle %v4uint [[old]] [[c25]] 6 1 4 5
// CHECK-NEXT: [[buf_1:%[0-9]+]] = OpLoad %type_buffer_image_0 %MyRWBuffer4
// CHECK-NEXT:                OpImageWrite [[buf_1]] %uint_4 [[new]]
    MyRWBuffer4[4].zwx = 25;

    // Swizzling resulting in the original vector
// CHECK:      [[buf_2:%[0-9]+]] = OpLoad %type_buffer_image_0 %MyRWBuffer4
// CHECK-NEXT:                OpImageWrite [[buf_2]] %uint_4 [[c26]]
    MyRWBuffer4[4].xyzw = 26;

    // Selecting one element
// CHECK:      [[tex_0:%[0-9]+]] = OpLoad %type_3d_image %MyRWTexture3
// CHECK-NEXT: [[old_0:%[0-9]+]] = OpImageRead %v4uint [[tex_0]] {{%[0-9]+}} None
// CHECK-NEXT:  [[v3:%[0-9]+]] = OpVectorShuffle %v3uint [[old_0]] [[old_0]] 0 1 2
// CHECK-NEXT: [[new_0:%[0-9]+]] = OpCompositeInsert %v3uint %uint_27 [[v3]] 1
// CHECK-NEXT: [[tex_1:%[0-9]+]] = OpLoad %type_3d_image %MyRWTexture3
// CHECK-NEXT:                OpImageWrite [[tex_1]] {{%[0-9]+}} [[new_0]]
    MyRWTexture3[uint3(5, 6, 7)].y = 27;

    // In-order swizzling
// CHECK:      [[tex_2:%[0-9]+]] = OpLoad %type_3d_image %MyRWTexture3
// CHECK-NEXT: [[old_1:%[0-9]+]] = OpImageRead %v4uint [[tex_2]] {{%[0-9]+}} None
// CHECK-NEXT:  [[v3_0:%[0-9]+]] = OpVectorShuffle %v3uint [[old_1]] [[old_1]] 0 1 2
// CHECK-NEXT: [[new_1:%[0-9]+]] = OpVectorShuffle %v3uint [[v3_0]] [[c28]] 3 4 2
// CHECK-NEXT: [[tex_3:%[0-9]+]] = OpLoad %type_3d_image %MyRWTexture3
// CHECK-NEXT:                OpImageWrite [[tex_3]] {{%[0-9]+}} [[new_1]]
    MyRWTexture3[uint3(8, 9, 10)].xy = 28;

// CHECK:      [[buf_3:%[0-9]+]] = OpLoad %type_buffer_image %MyRWBuffer
// CHECK-NEXT: [[old_2:%[0-9]+]] = OpImageRead %v4uint [[buf_3]] %uint_11 None
// CHECK-NEXT: [[val:%[0-9]+]] = OpCompositeExtract %uint [[old_2]] 0
// CHECK-NEXT: [[add:%[0-9]+]] = OpIAdd %uint [[val]] %uint_30
// CHECK-NEXT: [[buf_4:%[0-9]+]] = OpLoad %type_buffer_image %MyRWBuffer
// CHECK-NEXT:                OpImageWrite [[buf_4]] %uint_11 [[add]]
    MyRWBuffer[11] += 30;

// CHECK:      [[tex_4:%[0-9]+]] = OpLoad %type_2d_image %MyRWTexture
// CHECK-NEXT: [[old_3:%[0-9]+]] = OpImageRead %v4int [[tex_4]] {{%[0-9]+}} None
// CHECK-NEXT: [[val_0:%[0-9]+]] = OpCompositeExtract %int [[old_3]] 0
// CHECK-NEXT: [[mul:%[0-9]+]] = OpIMul %int [[val_0]] %int_31
// CHECK-NEXT: [[tex_5:%[0-9]+]] = OpLoad %type_2d_image %MyRWTexture
// CHECK-NEXT:                OpImageWrite [[tex_5]] {{%[0-9]+}} [[mul]]
    MyRWTexture[uint2(12, 13)] *= 31;

    // A swizzle write evaluates the resource index and the coordinate once,
    // and reads and writes the same texel.
    uint resourceIndex = 0;
    uint coordX = 1;
// CHECK:      [[cx:%[0-9]+]] = OpLoad %uint %coordX
// CHECK-NEXT: [[cxn:%[0-9]+]] = OpIAdd %uint [[cx]] %uint_1
// CHECK-NEXT: OpStore %coordX [[cxn]]
// CHECK:      [[coord:%[0-9]+]] = OpCompositeConstruct %v2uint [[cx]] %uint_2
// CHECK:      [[ri:%[0-9]+]] = OpLoad %uint %resourceIndex
// CHECK-NEXT: [[rin:%[0-9]+]] = OpIAdd %uint [[ri]] %uint_1
// CHECK-NEXT: OpStore %resourceIndex [[rin]]
// CHECK-NEXT: [[ptr:%[0-9]+]] = OpAccessChain {{%[_a-zA-Z0-9]+}} %MyRWTextures [[ri]]
// CHECK-NOT:  %coordX
// CHECK-NOT:  %resourceIndex
// CHECK:      [[img1:%[0-9]+]] = OpLoad {{%[_a-zA-Z0-9]+}} [[ptr]]
// CHECK-NEXT: [[old_4:%[0-9]+]] = OpImageRead %v4float [[img1]] [[coord]] None
// CHECK-NEXT: [[new_2:%[0-9]+]] = OpVectorShuffle %v4float [[old_4]] {{%[0-9]+}} 5 4 2 3
// CHECK-NEXT: [[img2:%[0-9]+]] = OpLoad {{%[_a-zA-Z0-9]+}} [[ptr]]
// CHECK-NEXT:                OpImageWrite [[img2]] [[coord]] [[new_2]]
    MyRWTextures[resourceIndex++][uint2(coordX++, 2)].yx = float2(4, 5);

    // The index should be incremented once. Both the read and the write should
    // use its value from before the increment.
    uint index = 5;
// CHECK:      [[idx:%[0-9]+]] = OpLoad %uint %index
// CHECK-NEXT: [[idxn:%[0-9]+]] = OpIAdd %uint [[idx]] %uint_1
// CHECK-NEXT: OpStore %index [[idxn]]
// CHECK-NEXT: [[buf_5:%[0-9]+]] = OpLoad %type_buffer_image %MyRWBuffer
// CHECK-NEXT: [[old_5:%[0-9]+]] = OpImageRead %v4uint [[buf_5]] [[idx]] None
// CHECK-NEXT: [[elem:%[0-9]+]] = OpCompositeExtract %uint [[old_5]] 0
// CHECK-NEXT: [[sum:%[0-9]+]] = OpIAdd %uint [[elem]] %uint_1
// CHECK-NEXT: [[buf_6:%[0-9]+]] = OpLoad %type_buffer_image %MyRWBuffer
// CHECK-NEXT:                OpImageWrite [[buf_6]] [[idx]] [[sum]]
    MyRWBuffer[index++].x += 1;

    // The same holds for a repeated .x.
// CHECK:      [[idx_0:%[0-9]+]] = OpLoad %uint %index
// CHECK-NEXT: [[idxn_0:%[0-9]+]] = OpIAdd %uint [[idx_0]] %uint_1
// CHECK-NEXT: OpStore %index [[idxn_0]]
// CHECK-NEXT: [[buf_7:%[0-9]+]] = OpLoad %type_buffer_image %MyRWBuffer
// CHECK-NEXT: [[old_6:%[0-9]+]] = OpImageRead %v4uint [[buf_7]] [[idx_0]] None
// CHECK-NEXT: [[elem_0:%[0-9]+]] = OpCompositeExtract %uint [[old_6]] 0
// CHECK-NEXT: [[sum_0:%[0-9]+]] = OpIAdd %uint [[elem_0]] %uint_2
// CHECK-NEXT: [[buf_8:%[0-9]+]] = OpLoad %type_buffer_image %MyRWBuffer
// CHECK-NEXT:                OpImageWrite [[buf_8]] [[idx_0]] [[sum_0]]
    MyRWBuffer[index++].x.x += 2;

    // The same holds with parentheses around the element.
// CHECK:      [[idx_1:%[0-9]+]] = OpLoad %uint %index
// CHECK-NEXT: [[idxn_1:%[0-9]+]] = OpIAdd %uint [[idx_1]] %uint_1
// CHECK-NEXT: OpStore %index [[idxn_1]]
// CHECK-NEXT: [[buf_9:%[0-9]+]] = OpLoad %type_buffer_image %MyRWBuffer
// CHECK-NEXT: [[old_7:%[0-9]+]] = OpImageRead %v4uint [[buf_9]] [[idx_1]] None
// CHECK-NEXT: [[elem_1:%[0-9]+]] = OpCompositeExtract %uint [[old_7]] 0
// CHECK-NEXT: [[sum_1:%[0-9]+]] = OpIAdd %uint [[elem_1]] %uint_3
// CHECK-NEXT: [[buf_10:%[0-9]+]] = OpLoad %type_buffer_image %MyRWBuffer
// CHECK-NEXT:                OpImageWrite [[buf_10]] [[idx_1]] [[sum_1]]
    (MyRWBuffer[index++]).x += 3;

    // The same holds with parentheses around a vector element.
// CHECK:      [[idx_2:%[0-9]+]] = OpLoad %uint %index
// CHECK-NEXT: [[idxn_2:%[0-9]+]] = OpIAdd %uint [[idx_2]] %uint_1
// CHECK-NEXT: OpStore %index [[idxn_2]]
// CHECK-NEXT: [[buf_11:%[0-9]+]] = OpLoad %type_buffer_image_0 %MyRWBuffer4
// CHECK-NEXT: [[old_8:%[0-9]+]] = OpImageRead %v4uint [[buf_11]] [[idx_2]] None
// CHECK-NEXT: [[elem_2:%[0-9]+]] = OpCompositeExtract %uint [[old_8]] 0
// CHECK-NEXT: [[sum_2:%[0-9]+]] = OpIAdd %uint [[elem_2]] %uint_4
// CHECK-NEXT: [[buf_12:%[0-9]+]] = OpLoad %type_buffer_image_0 %MyRWBuffer4
// CHECK-NEXT: [[old_9:%[0-9]+]] = OpImageRead %v4uint [[buf_12]] [[idx_2]] None
// CHECK-NEXT: [[vec:%[0-9]+]] = OpCompositeInsert %v4uint [[sum_2]] [[old_9]] 0
// CHECK-NEXT: [[buf_13:%[0-9]+]] = OpLoad %type_buffer_image_0 %MyRWBuffer4
// CHECK-NEXT:                OpImageWrite [[buf_13]] [[idx_2]] [[vec]]
    (MyRWBuffer4[index++]).x += 4;
}
