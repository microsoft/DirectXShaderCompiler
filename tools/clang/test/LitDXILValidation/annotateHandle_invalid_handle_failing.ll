; REQUIRES: dxil-1-8
; RUN: not %dxv %s 2>&1 | FileCheck %s

; Verify that the handle operand of annotateHandle must come directly from
; createHandleFromBinding, createHandleFromHeap or createHandleForLib, and must
; not be a phi or select that merges handles, undef or zeroinitializer.

; CHECK: error: Resource handle should returned by createHandle.
; CHECK-NEXT: note: at '%phi.annot = call %dx.types.Handle @dx.op.annotateHandle(i32 216, %dx.types.Handle %phi, %dx.types.ResourceProperties { i32 4107, i32 0 })' in block 'merge' of function 'main'.
; CHECK: error: Resource handle should returned by createHandle.
; CHECK-NEXT: note: at '%sel.annot = call %dx.types.Handle @dx.op.annotateHandle(i32 216, %dx.types.Handle %sel, %dx.types.ResourceProperties { i32 4107, i32 0 })' in block 'merge' of function 'main'.
; CHECK: error: Instructions should not read uninitialized value.
; CHECK-NEXT: note: at '%undef.annot = call %dx.types.Handle @dx.op.annotateHandle(i32 216, %dx.types.Handle undef, %dx.types.ResourceProperties { i32 4107, i32 0 })' in block 'merge' of function 'main'.
; CHECK: error: Instructions should not read uninitialized value.
; CHECK-NEXT: note: at '%zero.annot = call %dx.types.Handle @dx.op.annotateHandle(i32 216, %dx.types.Handle zeroinitializer, %dx.types.ResourceProperties { i32 4107, i32 0 })' in block 'merge' of function 'main'.
; CHECK: error: Resource handle should returned by createHandle.
; CHECK-NEXT: note: at '%reannot = call %dx.types.Handle @dx.op.annotateHandle(i32 216, %dx.types.Handle %h0.annot, %dx.types.ResourceProperties { i32 4107, i32 0 })' in block 'merge' of function 'main'.
; CHECK: Validation failed.

target datalayout = "e-m:e-p:32:32-i1:32-i8:8-i16:16-i32:32-i64:64-f16:16-f32:32-f64:64-n8:16:32:64"
target triple = "dxil-ms-dx"

%dx.types.Handle = type { i8* }
%dx.types.ResBind = type { i32, i32, i32, i8 }
%dx.types.ResourceProperties = type { i32, i32 }
%struct.RWByteAddressBuffer = type { i32 }

define void @main() {
entry:
  %tid = call i32 @dx.op.flattenedThreadIdInGroup.i32(i32 96)
  %cond = icmp eq i32 %tid, 0
  %h0 = call %dx.types.Handle @dx.op.createHandleFromBinding(i32 217, %dx.types.ResBind { i32 0, i32 1, i32 0, i8 1 }, i32 0, i1 false)
  %h1 = call %dx.types.Handle @dx.op.createHandleFromBinding(i32 217, %dx.types.ResBind { i32 0, i32 1, i32 0, i8 1 }, i32 1, i1 false)
  br i1 %cond, label %then, label %merge

then:
  br label %merge

merge:
  %phi = phi %dx.types.Handle [ %h0, %entry ], [ %h1, %then ]
  %phi.annot = call %dx.types.Handle @dx.op.annotateHandle(i32 216, %dx.types.Handle %phi, %dx.types.ResourceProperties { i32 4107, i32 0 })
  call void @dx.op.rawBufferStore.i32(i32 140, %dx.types.Handle %phi.annot, i32 0, i32 undef, i32 0, i32 undef, i32 undef, i32 undef, i8 1, i32 4)
  %sel = select i1 %cond, %dx.types.Handle %h0, %dx.types.Handle %h1
  %sel.annot = call %dx.types.Handle @dx.op.annotateHandle(i32 216, %dx.types.Handle %sel, %dx.types.ResourceProperties { i32 4107, i32 0 })
  call void @dx.op.rawBufferStore.i32(i32 140, %dx.types.Handle %sel.annot, i32 4, i32 undef, i32 0, i32 undef, i32 undef, i32 undef, i8 1, i32 4)
  %undef.annot = call %dx.types.Handle @dx.op.annotateHandle(i32 216, %dx.types.Handle undef, %dx.types.ResourceProperties { i32 4107, i32 0 })
  call void @dx.op.rawBufferStore.i32(i32 140, %dx.types.Handle %undef.annot, i32 8, i32 undef, i32 0, i32 undef, i32 undef, i32 undef, i8 1, i32 4)
  %zero.annot = call %dx.types.Handle @dx.op.annotateHandle(i32 216, %dx.types.Handle zeroinitializer, %dx.types.ResourceProperties { i32 4107, i32 0 })
  call void @dx.op.rawBufferStore.i32(i32 140, %dx.types.Handle %zero.annot, i32 12, i32 undef, i32 0, i32 undef, i32 undef, i32 undef, i8 1, i32 4)
  %h0.annot = call %dx.types.Handle @dx.op.annotateHandle(i32 216, %dx.types.Handle %h0, %dx.types.ResourceProperties { i32 4107, i32 0 })
  %reannot = call %dx.types.Handle @dx.op.annotateHandle(i32 216, %dx.types.Handle %h0.annot, %dx.types.ResourceProperties { i32 4107, i32 0 })
  call void @dx.op.rawBufferStore.i32(i32 140, %dx.types.Handle %reannot, i32 16, i32 undef, i32 0, i32 undef, i32 undef, i32 undef, i8 1, i32 4)
  ret void
}

declare i32 @dx.op.flattenedThreadIdInGroup.i32(i32) #0
declare %dx.types.Handle @dx.op.annotateHandle(i32, %dx.types.Handle, %dx.types.ResourceProperties) #0
declare %dx.types.Handle @dx.op.createHandleFromBinding(i32, %dx.types.ResBind, i32, i1) #0
declare void @dx.op.rawBufferStore.i32(i32, %dx.types.Handle, i32, i32, i32, i32, i32, i32, i8, i32) #1

attributes #0 = { nounwind readnone }
attributes #1 = { nounwind }

!llvm.ident = !{!0}
!dx.version = !{!1}
!dx.valver = !{!1}
!dx.shaderModel = !{!2}
!dx.resources = !{!3}
!dx.entryPoints = !{!6}

!0 = !{!"dxc(private) 1.8.0.15017 (main, 4e0f5364a-dirty)"}
!1 = !{i32 1, i32 8}
!2 = !{!"cs", i32 6, i32 8}
!3 = !{null, !4, null, null}
!4 = !{!5}
!5 = !{i32 0, %struct.RWByteAddressBuffer* undef, !"", i32 0, i32 0, i32 2, i32 11, i1 false, i1 false, i1 false, null}
!6 = !{void ()* @main, !"main", null, !3, !7}
!7 = !{i32 0, i64 8589934608, i32 4, !8}
!8 = !{i32 4, i32 1, i32 1}
