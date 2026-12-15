// RUN: %dxc -T cs_6_6 -E main -fcgl %s | FileCheck %s

[numthreads(8, 8, 1)]
void main(uint x : SV_GroupIndex) {
  bool p = x != 0;
  // HL operations with the same signature and attributes share a declaration.
  // Match each call to its declaration without depending on opcode numbers.
  WaveIsFirstLane();       // CHECK: call i1 [[FIRST:@"[^"]+"]]
  WaveActiveAnyTrue(p);    // CHECK: call i1 [[VOTE:@"[^"]+"]]
  WaveActiveAllTrue(p);    // CHECK: call i1 [[VOTE]]
  WaveActiveAllEqual(x);   // CHECK: call i1 [[EQUAL:@"[^"]+"]]
  WaveActiveBallot(p);     // CHECK: call <4 x i32> [[BALLOT:@"[^"]+"]]
  WaveReadLaneFirst(x);    // CHECK: call i32 [[WAVE:@"[^"]+"]]
  WaveActiveCountBits(p);  // CHECK: call i32 [[COUNT:@"[^"]+"]]
  WaveActiveSum(x);        // CHECK: call i32 [[WAVE]]
  WaveActiveProduct(x);    // CHECK: call i32 [[WAVE]]
  WaveActiveBitAnd(x);     // CHECK: call i32 [[WAVE]]
  WaveActiveBitOr(x);      // CHECK: call i32 [[WAVE]]
  WaveActiveBitXor(x);     // CHECK: call i32 [[WAVE]]
  WaveActiveMin(x);        // CHECK: call i32 [[WAVE]]
  WaveActiveMax(x);        // CHECK: call i32 [[WAVE]]
  WavePrefixCountBits(p);  // CHECK: call i32 [[COUNT]]
  WavePrefixSum(x);        // CHECK: call i32 [[WAVE]]
  WavePrefixProduct(x);    // CHECK: call i32 [[WAVE]]
  uint4 mask = WaveMatch(x);         // CHECK: call <4 x i32> [[MATCH:@"[^"]+"]]
  WaveMultiPrefixBitAnd(x, mask);    // CHECK: call i32 [[MULTI:@"[^"]+"]]
  WaveMultiPrefixBitOr(x, mask);     // CHECK: call i32 [[MULTI]]
  WaveMultiPrefixBitXor(x, mask);    // CHECK: call i32 [[MULTI]]
  WaveMultiPrefixCountBits(p, mask); // CHECK: call i32 [[MULTICOUNT:@"[^"]+"]]
  WaveMultiPrefixProduct(x, mask);   // CHECK: call i32 [[MULTI]]
  WaveMultiPrefixSum(x, mask);       // CHECK: call i32 [[MULTI]]

  // These require convergence but must not acquire dx.wave-sensitive.
  WaveReadLaneAt(x, 0);      // CHECK: call i32 [[LANE:@"[^"]+"]]
  QuadReadLaneAt(x, 0);      // CHECK: call i32 [[LANE]]
  QuadReadAcrossX(x);        // CHECK: call i32 [[ACROSS:@"[^"]+"]]
  QuadReadAcrossY(x);        // CHECK: call i32 [[ACROSS]]
  QuadReadAcrossDiagonal(x); // CHECK: call i32 [[ACROSS]]
  QuadAny(p);                // CHECK: call i1 [[QUAD:@"[^"]+"]]
  QuadAll(p);                // CHECK: call i1 [[QUAD]]

  // Neither query depends on which other lanes are active.
  uint index = WaveGetLaneIndex(); // CHECK: call i32 [[INDEX:@"[^"]+"]]
  uint size = WaveGetLaneCount();  // CHECK: call i32 [[SIZE:@"[^"]+"]]
}

// CHECK-DAG: declare i1 [[FIRST]]({{.*}}) #[[WV:[0-9]+]]
// CHECK-DAG: declare i1 [[VOTE]]({{.*}}) #[[WV]]
// CHECK-DAG: declare i1 [[EQUAL]]({{.*}}) #[[WV]]
// CHECK-DAG: declare <4 x i32> [[BALLOT]]({{.*}}) #[[WV]]
// CHECK-DAG: declare i32 [[WAVE]]({{.*}}) #[[WV]]
// CHECK-DAG: declare i32 [[COUNT]]({{.*}}) #[[WV]]
// CHECK-DAG: declare <4 x i32> [[MATCH]]({{.*}}) #[[WV]]
// CHECK-DAG: declare i32 [[MULTI]]({{.*}}) #[[WV]]
// CHECK-DAG: declare i32 [[MULTICOUNT]]({{.*}}) #[[WV]]
// CHECK-DAG: declare i32 [[LANE]]({{.*}}) #[[CV:[0-9]+]]
// CHECK-DAG: declare i32 [[ACROSS]]({{.*}}) #[[CV]]
// CHECK-DAG: declare i1 [[QUAD]]({{.*}}) #[[CV]]
// CHECK-DAG: declare i32 [[INDEX]]({{.*}}) #[[RO:[0-9]+]]
// CHECK-DAG: declare i32 [[SIZE]]({{.*}}) #[[RN:[0-9]+]]

// CHECK-DAG: attributes #[[WV]] = { convergent nounwind "dx.wave-sensitive"="y" }
// CHECK-DAG: attributes #[[CV]] = { convergent nounwind }
// CHECK-DAG: attributes #[[RO]] = { nounwind readonly }
// CHECK-DAG: attributes #[[RN]] = { nounwind readnone }
