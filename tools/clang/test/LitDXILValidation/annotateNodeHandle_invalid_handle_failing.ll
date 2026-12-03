; REQUIRES: dxil-1-8
; RUN: not %dxv %s 2>&1 | FileCheck %s

; Verify that the handle operand of annotateNodeHandle must come directly from
; createNodeOutputHandle or indexNodeHandle, and the handle operand of
; annotateNodeRecordHandle must come directly from createNodeInputRecordHandle
; or allocateNodeOutputRecords. Neither may be a phi or select that merges
; handles, undef or zeroinitializer.

; CHECK: error: Resource handle should returned by createHandle.
; CHECK-NEXT: note: at '%node.phi.annot = call %dx.types.NodeHandle @dx.op.annotateNodeHandle(i32 249, %dx.types.NodeHandle %node.phi, %dx.types.NodeInfo { i32 22, i32 4 })' in block 'merge' of function 'main'.
; CHECK: error: Resource handle should returned by createHandle.
; CHECK-NEXT: note: at '%node.sel.annot = call %dx.types.NodeHandle @dx.op.annotateNodeHandle(i32 249, %dx.types.NodeHandle %node.sel, %dx.types.NodeInfo { i32 22, i32 4 })' in block 'merge' of function 'main'.
; CHECK: error: Instructions should not read uninitialized value.
; CHECK-NEXT: note: at '%node.undef.annot = call %dx.types.NodeHandle @dx.op.annotateNodeHandle(i32 249, %dx.types.NodeHandle undef, %dx.types.NodeInfo { i32 22, i32 4 })' in block 'merge' of function 'main'.
; CHECK: error: Instructions should not read uninitialized value.
; CHECK-NEXT: note: at '%node.zero.annot = call %dx.types.NodeHandle @dx.op.annotateNodeHandle(i32 249, %dx.types.NodeHandle zeroinitializer, %dx.types.NodeInfo { i32 22, i32 4 })' in block 'merge' of function 'main'.
; CHECK: error: Resource handle should returned by createHandle.
; CHECK-NEXT: note: at '%node.reannot = call %dx.types.NodeHandle @dx.op.annotateNodeHandle(i32 249, %dx.types.NodeHandle %out.annot, %dx.types.NodeInfo { i32 22, i32 4 })' in block 'merge' of function 'main'.
; CHECK: error: Resource handle should returned by createHandle.
; CHECK-NEXT: note: at '%rec.phi.annot = call %dx.types.NodeRecordHandle @dx.op.annotateNodeRecordHandle(i32 251, %dx.types.NodeRecordHandle %rec.phi, %dx.types.NodeRecordInfo { i32 38, i32 4 })' in block 'merge' of function 'main'.
; CHECK: error: Resource handle should returned by createHandle.
; CHECK-NEXT: note: at '%rec.sel.annot = call %dx.types.NodeRecordHandle @dx.op.annotateNodeRecordHandle(i32 251, %dx.types.NodeRecordHandle %rec.sel, %dx.types.NodeRecordInfo { i32 38, i32 4 })' in block 'merge' of function 'main'.
; CHECK: error: Instructions should not read uninitialized value.
; CHECK-NEXT: note: at '%rec.undef.annot = call %dx.types.NodeRecordHandle @dx.op.annotateNodeRecordHandle(i32 251, %dx.types.NodeRecordHandle undef, %dx.types.NodeRecordInfo { i32 97, i32 4 })' in block 'merge' of function 'main'.
; CHECK: error: Instructions should not read uninitialized value.
; CHECK-NEXT: note: at '%rec.zero.annot = call %dx.types.NodeRecordHandle @dx.op.annotateNodeRecordHandle(i32 251, %dx.types.NodeRecordHandle zeroinitializer, %dx.types.NodeRecordInfo { i32 97, i32 4 })' in block 'merge' of function 'main'.
; CHECK: error: Resource handle should returned by createHandle.
; CHECK-NEXT: note: at '%rec.reannot = call %dx.types.NodeRecordHandle @dx.op.annotateNodeRecordHandle(i32 251, %dx.types.NodeRecordHandle %in.annot, %dx.types.NodeRecordInfo { i32 97, i32 4 })' in block 'merge' of function 'main'.
; CHECK: Validation failed.

target datalayout = "e-m:e-p:32:32-i1:32-i8:32-i16:32-i32:32-i64:64-f16:32-f32:32-f64:64-n8:16:32:64"
target triple = "dxil-ms-dx"

%dx.types.NodeHandle = type { i8* }
%dx.types.NodeInfo = type { i32, i32 }
%dx.types.NodeRecordHandle = type { i8* }
%dx.types.NodeRecordInfo = type { i32, i32 }
%struct.R = type { i32 }

define void @main() {
entry:
  %out = call %dx.types.NodeHandle @dx.op.createNodeOutputHandle(i32 247, i32 0)
  %out.annot = call %dx.types.NodeHandle @dx.op.annotateNodeHandle(i32 249, %dx.types.NodeHandle %out, %dx.types.NodeInfo { i32 22, i32 4 })
  %in = call %dx.types.NodeRecordHandle @dx.op.createNodeInputRecordHandle(i32 250, i32 0)
  %in.annot = call %dx.types.NodeRecordHandle @dx.op.annotateNodeRecordHandle(i32 251, %dx.types.NodeRecordHandle %in, %dx.types.NodeRecordInfo { i32 97, i32 4 })
  %ptr = call %struct.R addrspace(6)* @dx.op.getNodeRecordPtr.struct.R(i32 239, %dx.types.NodeRecordHandle %in.annot, i32 0)
  %gep = getelementptr %struct.R, %struct.R addrspace(6)* %ptr, i32 0, i32 0
  %v = load i32, i32 addrspace(6)* %gep, align 4
  %idx0 = call %dx.types.NodeHandle @dx.op.indexNodeHandle(i32 248, %dx.types.NodeHandle %out.annot, i32 0)
  %idx1 = call %dx.types.NodeHandle @dx.op.indexNodeHandle(i32 248, %dx.types.NodeHandle %out.annot, i32 %v)
  %idx0.annot = call %dx.types.NodeHandle @dx.op.annotateNodeHandle(i32 249, %dx.types.NodeHandle %idx0, %dx.types.NodeInfo { i32 22, i32 4 })
  %rec0 = call %dx.types.NodeRecordHandle @dx.op.allocateNodeOutputRecords(i32 238, %dx.types.NodeHandle %idx0.annot, i32 1, i1 true)
  %rec1 = call %dx.types.NodeRecordHandle @dx.op.allocateNodeOutputRecords(i32 238, %dx.types.NodeHandle %idx0.annot, i32 1, i1 true)
  %cond = icmp eq i32 %v, 0
  br i1 %cond, label %then, label %merge

then:
  br label %merge

merge:
  %node.phi = phi %dx.types.NodeHandle [ %idx0, %entry ], [ %idx1, %then ]
  %rec.phi = phi %dx.types.NodeRecordHandle [ %rec0, %entry ], [ %rec1, %then ]
  %node.phi.annot = call %dx.types.NodeHandle @dx.op.annotateNodeHandle(i32 249, %dx.types.NodeHandle %node.phi, %dx.types.NodeInfo { i32 22, i32 4 })
  %rec.phi.annot = call %dx.types.NodeRecordHandle @dx.op.annotateNodeRecordHandle(i32 251, %dx.types.NodeRecordHandle %rec.phi, %dx.types.NodeRecordInfo { i32 38, i32 4 })
  %node.sel = select i1 %cond, %dx.types.NodeHandle %idx0, %dx.types.NodeHandle %idx1
  %node.sel.annot = call %dx.types.NodeHandle @dx.op.annotateNodeHandle(i32 249, %dx.types.NodeHandle %node.sel, %dx.types.NodeInfo { i32 22, i32 4 })
  %rec.sel = select i1 %cond, %dx.types.NodeRecordHandle %rec0, %dx.types.NodeRecordHandle %rec1
  %rec.sel.annot = call %dx.types.NodeRecordHandle @dx.op.annotateNodeRecordHandle(i32 251, %dx.types.NodeRecordHandle %rec.sel, %dx.types.NodeRecordInfo { i32 38, i32 4 })
  %node.undef.annot = call %dx.types.NodeHandle @dx.op.annotateNodeHandle(i32 249, %dx.types.NodeHandle undef, %dx.types.NodeInfo { i32 22, i32 4 })
  %rec.undef.annot = call %dx.types.NodeRecordHandle @dx.op.annotateNodeRecordHandle(i32 251, %dx.types.NodeRecordHandle undef, %dx.types.NodeRecordInfo { i32 97, i32 4 })
  %node.zero.annot = call %dx.types.NodeHandle @dx.op.annotateNodeHandle(i32 249, %dx.types.NodeHandle zeroinitializer, %dx.types.NodeInfo { i32 22, i32 4 })
  %rec.zero.annot = call %dx.types.NodeRecordHandle @dx.op.annotateNodeRecordHandle(i32 251, %dx.types.NodeRecordHandle zeroinitializer, %dx.types.NodeRecordInfo { i32 97, i32 4 })
  %node.reannot = call %dx.types.NodeHandle @dx.op.annotateNodeHandle(i32 249, %dx.types.NodeHandle %out.annot, %dx.types.NodeInfo { i32 22, i32 4 })
  %rec.reannot = call %dx.types.NodeRecordHandle @dx.op.annotateNodeRecordHandle(i32 251, %dx.types.NodeRecordHandle %in.annot, %dx.types.NodeRecordInfo { i32 97, i32 4 })
  ret void
}

declare %struct.R addrspace(6)* @dx.op.getNodeRecordPtr.struct.R(i32, %dx.types.NodeRecordHandle, i32) #0
declare %dx.types.NodeRecordHandle @dx.op.allocateNodeOutputRecords(i32, %dx.types.NodeHandle, i32, i1) #1
declare %dx.types.NodeHandle @dx.op.indexNodeHandle(i32, %dx.types.NodeHandle, i32) #0
declare %dx.types.NodeHandle @dx.op.annotateNodeHandle(i32, %dx.types.NodeHandle, %dx.types.NodeInfo) #0
declare %dx.types.NodeRecordHandle @dx.op.annotateNodeRecordHandle(i32, %dx.types.NodeRecordHandle, %dx.types.NodeRecordInfo) #0
declare %dx.types.NodeRecordHandle @dx.op.createNodeInputRecordHandle(i32, i32) #0
declare %dx.types.NodeHandle @dx.op.createNodeOutputHandle(i32, i32) #0

attributes #0 = { nounwind readnone }
attributes #1 = { nounwind }

!dx.version = !{!0}
!dx.valver = !{!0}
!dx.shaderModel = !{!1}
!dx.typeAnnotations = !{!2}
!dx.entryPoints = !{!6, !7}

!0 = !{i32 1, i32 8}
!1 = !{!"lib", i32 6, i32 8}
!2 = !{i32 1, void ()* @main, !3}
!3 = !{!4}
!4 = !{i32 0, !5, !5}
!5 = !{}
!6 = !{null, !"", null, null, null}
!7 = !{void ()* @main, !"main", null, null, !8}
!8 = !{i32 8, i32 15, i32 13, i32 1, i32 15, !9, i32 16, i32 -1, i32 18, !10, i32 20, !11, i32 21, !14, i32 4, !10, i32 5, !17}
!9 = !{!"main", i32 0}
!10 = !{i32 1, i32 1, i32 1}
!11 = !{!12}
!12 = !{i32 1, i32 97, i32 2, !13}
!13 = !{i32 0, i32 4, i32 2, i32 4}
!14 = !{!15}
!15 = !{i32 1, i32 22, i32 2, !13, i32 3, i32 1, i32 0, !16}
!16 = !{!"outs", i32 0}
!17 = !{i32 0}
