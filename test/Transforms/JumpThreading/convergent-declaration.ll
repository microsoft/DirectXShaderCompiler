; RUN: opt -jump-threading -S < %s | FileCheck %s

; DXC marks the callee declaration, not the call site. Threading the
; repeated condition must not split the call across the incoming paths.
declare void @wave() convergent
declare void @left()
declare void @right()

; CHECK-LABEL: define void @test(
; CHECK-NOT: call void @wave()
; CHECK: join:
; CHECK-NEXT: call void @wave()
; CHECK-NOT: call void @wave()
; CHECK: }
define void @test(i1 %cond) {
entry:
  br i1 %cond, label %a, label %b

a:
  call void @left()
  br label %join

b:
  call void @right()
  br label %join

join:
  call void @wave()
  br i1 %cond, label %c, label %d

c:
  call void @left()
  ret void

d:
  call void @right()
  ret void
}
