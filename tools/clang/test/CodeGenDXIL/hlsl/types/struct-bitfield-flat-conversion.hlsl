// RUN: %dxc -T cs_6_0 -E main -HV 2021 %s | FileCheck %s

// Flat conversions, splats and aggregate initializer lists treat each bitfield
// as one scalar element. Bits a and b share one 32-bit storage unit, so every
// conversion must read and write them at their own offset and width rather
// than as the whole storage unit. The inputs come from buffers, so the checks
// follow the masks and shifts of each conversion to its store.

struct Bits {
  uint a : 16;
  uint b : 16;
  uint c;
};

struct Plain {
  uint a;
  uint b;
  uint c;
};

struct Base {
  uint base;
};

struct DerivedBits : Base {
  uint a : 16;
  uint b : 16;
  uint c;
};

struct DerivedPlain : Base {
  uint a;
  uint b;
  uint c;
};

struct SignedBits {
  int a : 4;
  int b : 28;
};

struct BoolBits {
  bool a : 1;
  bool b : 1;
  uint c;
};

struct PlainBools {
  bool a;
  bool b;
  uint c;
};

struct Pair {
  uint a : 16;
  uint b : 16;
};

StructuredBuffer<Bits> BitsIn : register(t0);
StructuredBuffer<Plain> PlainIn : register(t1);
StructuredBuffer<uint4> VecIn : register(t2);
StructuredBuffer<DerivedBits> DerivedIn : register(t3);
StructuredBuffer<SignedBits> SignedIn : register(t4);
StructuredBuffer<BoolBits> BoolIn : register(t5);
RWStructuredBuffer<uint4> Out : register(u0);
RWStructuredBuffer<int2> SignedOut : register(u1);
RWStructuredBuffer<Bits> BitsOut : register(u2);

[numthreads(1, 1, 1)]
void main() {
  Bits s = BitsIn[0];
  Plain p = PlainIn[0];

  // Struct to struct: a and b come from the low and high halves of one word.
  // CHECK: [[S_AB:%[0-9]+]] = extractvalue %dx.types.ResRet.i32 {{%[0-9]+}}, 0
  // CHECK: [[S_C:%[0-9]+]] = extractvalue %dx.types.ResRet.i32 {{%[0-9]+}}, 0
  // CHECK: [[P_A:%[0-9]+]] = extractvalue %dx.types.ResRet.i32 {{%[0-9]+}}, 0
  // CHECK: [[P_B:%[0-9]+]] = extractvalue %dx.types.ResRet.i32 {{%[0-9]+}}, 0
  // CHECK: [[P_C:%[0-9]+]] = extractvalue %dx.types.ResRet.i32 {{%[0-9]+}}, 0
  // CHECK: [[A0:%[0-9]+]] = and i32 [[S_AB]], 65535
  // CHECK: [[B0:%[0-9]+]] = lshr i32 [[S_AB]], 16
  // CHECK: call void @dx.op.bufferStore.i32(i32 69, %dx.types.Handle {{%[0-9]+}}, i32 0, i32 0, i32 [[A0]], i32 [[B0]], i32 [[S_C]], i32 0, i8 15)
  Plain p2 = (Plain)s;
  Out[0] = uint4(p2.a, p2.b, p2.c, 0);

  // Struct to struct the other way: each field is truncated to its own width.
  // CHECK: [[A1:%[0-9]+]] = and i32 [[P_A]], 65535
  // CHECK: [[B1:%[0-9]+]] = and i32 [[P_B]], 65535
  // CHECK: call void @dx.op.bufferStore.i32(i32 69, %dx.types.Handle {{%[0-9]+}}, i32 1, i32 0, i32 [[A1]], i32 [[B1]], i32 [[P_C]], i32 0, i8 15)
  Bits s2 = (Bits)p;
  Out[1] = uint4(s2.a, s2.b, s2.c, 0);

  // Vector to struct.
  // CHECK: [[V:%[0-9]+]] = call %dx.types.ResRet.i32 @dx.op.bufferLoad.i32(i32 68, %dx.types.Handle {{%[0-9]+}}, i32 0, i32 0)
  // CHECK: [[V_X:%[0-9]+]] = extractvalue %dx.types.ResRet.i32 [[V]], 0
  // CHECK: [[V_Y:%[0-9]+]] = extractvalue %dx.types.ResRet.i32 [[V]], 1
  // CHECK: [[V_Z:%[0-9]+]] = extractvalue %dx.types.ResRet.i32 [[V]], 2
  // CHECK: [[A2:%[0-9]+]] = and i32 [[V_X]], 65535
  // CHECK: [[B2:%[0-9]+]] = and i32 [[V_Y]], 65535
  // CHECK: call void @dx.op.bufferStore.i32(i32 69, %dx.types.Handle {{%[0-9]+}}, i32 2, i32 0, i32 [[A2]], i32 [[B2]], i32 [[V_Z]], i32 0, i8 15)
  Bits s3 = (Bits)VecIn[0].xyz;
  Out[2] = uint4(s3.a, s3.b, s3.c, 0);

  // Splat: a and b each hold the truncated scalar, and c holds all of it.
  // CHECK: [[SPLAT:%[0-9]+]] = extractvalue %dx.types.ResRet.i32 {{%[0-9]+}}, 0
  // CHECK: [[A3:%[0-9]+]] = and i32 [[SPLAT]], 65535
  // CHECK: call void @dx.op.bufferStore.i32(i32 69, %dx.types.Handle {{%[0-9]+}}, i32 3, i32 0, i32 [[A3]], i32 [[A3]], i32 [[SPLAT]], i32 0, i8 15)
  Bits s4 = (Bits)VecIn[1].x;
  Out[3] = uint4(s4.a, s4.b, s4.c, 0);

  // An initializer list with a struct element splits it like the cast above.
  // CHECK: call void @dx.op.bufferStore.i32(i32 69, %dx.types.Handle {{%[0-9]+}}, i32 4, i32 0, i32 [[A1]], i32 [[B1]], i32 [[P_C]], i32 0, i8 15)
  Bits s5 = {p};
  Out[4] = uint4(s5.a, s5.b, s5.c, 0);

  // A struct with bitfields in an initializer list is split per field.
  // CHECK: call void @dx.op.bufferStore.i32(i32 69, %dx.types.Handle {{%[0-9]+}}, i32 5, i32 0, i32 [[A0]], i32 [[B0]], i32 [[S_C]], i32 0, i8 15)
  Plain p3 = {s};
  Out[5] = uint4(p3.a, p3.b, p3.c, 0);

  // Base class members come first.
  // CHECK: [[D_BASE:%[0-9]+]] = extractvalue %dx.types.ResRet.i32 {{%[0-9]+}}, 0
  // CHECK: [[D_AB:%[0-9]+]] = extractvalue %dx.types.ResRet.i32 {{%[0-9]+}}, 0
  // CHECK: [[D_C:%[0-9]+]] = extractvalue %dx.types.ResRet.i32 {{%[0-9]+}}, 0
  // CHECK: [[A4:%[0-9]+]] = and i32 [[D_AB]], 65535
  // CHECK: [[B4:%[0-9]+]] = lshr i32 [[D_AB]], 16
  // CHECK: call void @dx.op.bufferStore.i32(i32 69, %dx.types.Handle {{%[0-9]+}}, i32 6, i32 0, i32 [[D_BASE]], i32 [[A4]], i32 [[B4]], i32 [[D_C]], i8 15)
  DerivedPlain dp = (DerivedPlain)DerivedIn[0];
  Out[6] = uint4(dp.base, dp.a, dp.b, dp.c);

  // A signed bitfield is sign-extended when it is read as an element.
  // CHECK: [[SB:%[0-9]+]] = extractvalue %dx.types.ResRet.i32 {{%[0-9]+}}, 0
  // CHECK: [[SB_SHL:%[0-9]+]] = shl i32 [[SB]], 28
  // CHECK: [[SB_A:%[0-9]+]] = ashr exact i32 [[SB_SHL]], 28
  // CHECK: [[SB_B:%[0-9]+]] = ashr i32 [[SB]], 4
  // CHECK: call void @dx.op.bufferStore.i32(i32 69, %dx.types.Handle {{%[0-9]+}}, i32 0, i32 0, i32 [[SB_A]], i32 [[SB_B]], i32 undef, i32 undef, i8 3)
  SignedOut[0] = (int2)SignedIn[0];

  // Boolean bitfields read their own bit as 0 or 1.
  // CHECK: [[BB_AB:%[0-9]+]] = extractvalue %dx.types.ResRet.i32 {{%[0-9]+}}, 0
  // CHECK: [[BB_C:%[0-9]+]] = extractvalue %dx.types.ResRet.i32 {{%[0-9]+}}, 0
  // CHECK: [[BB_A:%[0-9]+]] = and i32 [[BB_AB]], 1
  // CHECK: [[BB_SHR:%[0-9]+]] = lshr i32 [[BB_AB]], 1
  // CHECK: [[BB_B:%[0-9]+]] = and i32 [[BB_SHR]], 1
  // CHECK: call void @dx.op.bufferStore.i32(i32 69, %dx.types.Handle {{%[0-9]+}}, i32 7, i32 0, i32 [[BB_A]], i32 [[BB_B]], i32 [[BB_C]], i32 0, i8 15)
  BoolBits bb = BoolIn[0];
  Out[7] = uint4((uint3)bb, 0);

  // CHECK: call void @dx.op.bufferStore.i32(i32 69, %dx.types.Handle {{%[0-9]+}}, i32 8, i32 0, i32 [[BB_A]], i32 [[BB_B]], i32 [[BB_C]], i32 0, i8 15)
  PlainBools pb = (PlainBools)bb;
  Out[8] = uint4(pb.a, pb.b, pb.c, 0);

  // Vector to a struct with boolean bitfields: each element becomes 0 or 1.
  // CHECK: [[V2:%[0-9]+]] = call %dx.types.ResRet.i32 @dx.op.bufferLoad.i32(i32 68, %dx.types.Handle {{%[0-9]+}}, i32 2, i32 0)
  // CHECK: [[V2_X:%[0-9]+]] = extractvalue %dx.types.ResRet.i32 [[V2]], 0
  // CHECK: [[V2_Y:%[0-9]+]] = extractvalue %dx.types.ResRet.i32 [[V2]], 1
  // CHECK: [[V2_Z:%[0-9]+]] = extractvalue %dx.types.ResRet.i32 [[V2]], 2
  // CHECK: [[NZ_X:%[0-9]+]] = icmp ne i32 [[V2_X]], 0
  // CHECK: [[NZ_Y:%[0-9]+]] = icmp ne i32 [[V2_Y]], 0
  // CHECK: [[BB2_A:%[0-9]+]] = zext i1 [[NZ_X]] to i32
  // CHECK: [[BB2_B:%[0-9]+]] = zext i1 [[NZ_Y]] to i32
  // CHECK: call void @dx.op.bufferStore.i32(i32 69, %dx.types.Handle {{%[0-9]+}}, i32 9, i32 0, i32 [[BB2_A]], i32 [[BB2_B]], i32 [[V2_Z]], i32 0, i8 15)
  BoolBits bb2 = (BoolBits)VecIn[2].xyz;
  Out[9] = uint4(bb2.a, bb2.b, bb2.c, 0);

  // Arrays of structs with bitfields convert element by element.
  // CHECK: [[V3:%[0-9]+]] = call %dx.types.ResRet.i32 @dx.op.bufferLoad.i32(i32 68, %dx.types.Handle {{%[0-9]+}}, i32 3, i32 0)
  // CHECK: [[V3_X:%[0-9]+]] = extractvalue %dx.types.ResRet.i32 [[V3]], 0
  // CHECK: [[V3_Y:%[0-9]+]] = extractvalue %dx.types.ResRet.i32 [[V3]], 1
  // CHECK: [[V3_Z:%[0-9]+]] = extractvalue %dx.types.ResRet.i32 [[V3]], 2
  // CHECK: [[V3_W:%[0-9]+]] = extractvalue %dx.types.ResRet.i32 [[V3]], 3
  // CHECK: [[ARR0_A:%[0-9]+]] = and i32 [[V3_X]], 65535
  // CHECK: [[ARR0_B:%[0-9]+]] = and i32 [[V3_Y]], 65535
  // CHECK: [[ARR1_A:%[0-9]+]] = and i32 [[V3_Z]], 65535
  // CHECK: [[ARR1_B:%[0-9]+]] = and i32 [[V3_W]], 65535
  // CHECK: call void @dx.op.bufferStore.i32(i32 69, %dx.types.Handle {{%[0-9]+}}, i32 10, i32 0, i32 [[ARR0_A]], i32 [[ARR0_B]], i32 [[ARR1_A]], i32 [[ARR1_B]], i8 15)
  Pair arr[2] = (Pair[2])VecIn[3];
  Out[10] = uint4(arr[0].a, arr[0].b, arr[1].a, arr[1].b);

  // Writing a converted struct to a buffer inserts each bitfield into the
  // shared word without touching the other bitfield.
  // CHECK: [[V4:%[0-9]+]] = call %dx.types.ResRet.i32 @dx.op.bufferLoad.i32(i32 68, %dx.types.Handle {{%[0-9]+}}, i32 4, i32 0)
  // CHECK: [[V4_X:%[0-9]+]] = extractvalue %dx.types.ResRet.i32 [[V4]], 0
  // CHECK: [[V4_Y:%[0-9]+]] = extractvalue %dx.types.ResRet.i32 [[V4]], 1
  // CHECK: [[V4_Z:%[0-9]+]] = extractvalue %dx.types.ResRet.i32 [[V4]], 2
  // CHECK: [[OLD0:%[0-9]+]] = extractvalue %dx.types.ResRet.i32 {{%[0-9]+}}, 0
  // CHECK: [[NEW_A:%[0-9]+]] = and i32 [[V4_X]], 65535
  // CHECK: [[KEEP_B:%[0-9]+]] = and i32 [[OLD0]], -65536
  // CHECK: [[WORD0:%[0-9]+]] = or i32 [[KEEP_B]], [[NEW_A]]
  // CHECK: call void @dx.op.bufferStore.i32(i32 69, %dx.types.Handle [[BITS_OUT:%[0-9]+]], i32 0, i32 0, i32 [[WORD0]], i32 undef, i32 undef, i32 undef, i8 1)
  // CHECK: [[OLD1:%[0-9]+]] = extractvalue %dx.types.ResRet.i32 {{%[0-9]+}}, 0
  // CHECK: [[NEW_B:%[0-9]+]] = shl i32 [[V4_Y]], 16
  // CHECK: [[KEEP_A:%[0-9]+]] = and i32 [[OLD1]], 65535
  // CHECK: [[WORD1:%[0-9]+]] = or i32 [[KEEP_A]], [[NEW_B]]
  // CHECK: call void @dx.op.bufferStore.i32(i32 69, %dx.types.Handle [[BITS_OUT]], i32 0, i32 0, i32 [[WORD1]], i32 undef, i32 undef, i32 undef, i8 1)
  // CHECK: call void @dx.op.bufferStore.i32(i32 69, %dx.types.Handle [[BITS_OUT]], i32 0, i32 4, i32 [[V4_Z]], i32 undef, i32 undef, i32 undef, i8 1)
  BitsOut[0] = (Bits)VecIn[4].xyz;
}
