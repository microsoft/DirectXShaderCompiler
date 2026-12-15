// RUN: %dxc -T cs_6_6 -E vote -HV 2021 -O3 -DVOTE=WaveActiveAnyTrue %s | FileCheck %s -check-prefix=ANY
// RUN: %dxc -T cs_6_6 -E vote -HV 2021 -O3 -DVOTE=WaveActiveAllTrue %s | FileCheck %s -check-prefix=ALL
// RUN: %dxc -T cs_6_6 -E main -O3 %s | FileCheck %s -check-prefix=SUM
// RUN: %dxc -T cs_6_6 -E main -O3 -DREAD=WaveReadLaneAt %s | FileCheck %s -check-prefix=LANE
// RUN: %dxc -T cs_6_6 -E main -O3 -DREAD=QuadReadLaneAt %s | FileCheck %s -check-prefix=QUAD

StructuredBuffer<uint4> input;
RWStructuredBuffer<uint> output;

#ifdef VOTE
// The short-circuit path already knows the outcome of if (cond), but
// lanes on that path must still vote together with those evaluating the RHS.
// ANY-NOT: call i1 @dx.op.waveAnyTrue
// ANY: call i1 @dx.op.waveAnyTrue(i32 113, i1 %
// ANY-NOT: call i1 @dx.op.waveAnyTrue
// ALL-NOT: call i1 @dx.op.waveAllTrue
// ALL: call i1 @dx.op.waveAllTrue(i32 114, i1 %
// ALL-NOT: call i1 @dx.op.waveAllTrue
[numthreads(64, 1, 1)]
void vote(uint tid : SV_DispatchThreadID) {
  uint4 a = input[tid];
  uint4 b = input[tid + 64];
  bool ax = a.x != 0;
  bool ay = a.y != 0;
  bool bx = b.x != 0;
  bool by = b.y != 0;
  bool cond = (ax && ay) || (bx && by);
  bool result = VOTE(cond);
  uint value = 0;
  if (cond)
    value = a.z;
  if (result)
    output[tid] = value + b.z;
}
#else

// Even with a constant argument, the sum depends on the active lanes at the join.
// A lane read also needs its source lane to be active.
// SUM-NOT: call i32 @dx.op.waveActiveOp
// SUM: [[COND:%.*]] = phi i1
// SUM-NEXT: call i32 @dx.op.waveActiveOp.i32(i32 119, i32 1,
// SUM-NEXT: br i1 [[COND]],
// SUM-NOT: call i32 @dx.op.waveActiveOp
// LANE: call i32 @dx.op.waveReadLaneAt.i32
// LANE-NOT: call i32 @dx.op.waveReadLaneAt.i32
// QUAD: call i32 @dx.op.quadReadLaneAt.i32
// QUAD-NOT: call i32 @dx.op.quadReadLaneAt.i32
[numthreads(64, 1, 1)]
void main(uint tid : SV_DispatchThreadID) {
  bool cond = true;
  if (input[tid].x == 0)
    cond = input[tid + 64].x != 0;

#ifdef READ
  uint result = READ(tid, 0);
#else
  uint result = WaveActiveSum(1u);
#endif
  uint value = 0;
  if (cond)
    value = input[tid].z;
  output[tid] = value + result;
}
#endif
