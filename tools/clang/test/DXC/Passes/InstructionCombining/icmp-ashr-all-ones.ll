; RUN: opt < %s -instcombine -S | FileCheck %s

; (icmp eq (ashr C1, %V), -1) has more than one answer when C1 is negative and
; not the minimum signed value: -8 >> 3 is -1, and so is -8 >> 31. Check that
; InstCombine does not fold it to a single shift amount.

target datalayout = "e-m:e-p:32:32-i1:32-i8:32-i16:32-i32:32-i64:64-f16:32-f32:32-f64:64-n8:16:32:64"
target triple = "dxil-ms-dx"

; CHECK-LABEL: @ashr_eq_all_ones(
; CHECK-NEXT: %[[CMP:.*]] = icmp ugt i32 %V, 2
; CHECK-NEXT: ret i1 %[[CMP]]
define i1 @ashr_eq_all_ones(i32 %V) {
  %shr = ashr i32 -8, %V
  %cmp = icmp eq i32 %shr, -1
  ret i1 %cmp
}

; CHECK-LABEL: @ashr_ne_all_ones(
; CHECK-NEXT: %[[CMP:.*]] = icmp ult i32 %V, 3
; CHECK-NEXT: ret i1 %[[CMP]]
define i1 @ashr_ne_all_ones(i32 %V) {
  %shr = ashr i32 -8, %V
  %cmp = icmp ne i32 %shr, -1
  ret i1 %cmp
}

; PR24873, from the upstream fix.
; CHECK-LABEL: @ashr_eq_all_ones_i64(
; CHECK-NEXT: %[[CMP:.*]] = icmp ugt i64 %V, 61
; CHECK-NEXT: ret i1 %[[CMP]]
define i1 @ashr_eq_all_ones_i64(i64 %V) {
  %shr = ashr i64 -4611686018427387904, %V
  %cmp = icmp eq i64 %shr, -1
  ret i1 %cmp
}

; The sign bit alone reaches -1 only at the largest shift.
; CHECK-LABEL: @ashr_sign_bit_eq_all_ones(
; CHECK-NEXT: %[[CMP:.*]] = icmp eq i32 %V, 31
; CHECK-NEXT: ret i1 %[[CMP]]
define i1 @ashr_sign_bit_eq_all_ones(i32 %V) {
  %shr = ashr i32 -2147483648, %V
  %cmp = icmp eq i32 %shr, -1
  ret i1 %cmp
}

; -8 >> 2 is -2, and no other shift of -8 is.
; CHECK-LABEL: @ashr_eq_minus_two(
; CHECK-NEXT: %[[CMP:.*]] = icmp eq i32 %V, 2
; CHECK-NEXT: ret i1 %[[CMP]]
define i1 @ashr_eq_minus_two(i32 %V) {
  %shr = ashr i32 -8, %V
  %cmp = icmp eq i32 %shr, -2
  ret i1 %cmp
}

; The same code folds lshr, where a given nonzero result comes from only one
; shift amount.
; CHECK-LABEL: @lshr_eq_one(
; CHECK-NEXT: %[[CMP:.*]] = icmp eq i32 %V, 3
; CHECK-NEXT: ret i1 %[[CMP]]
define i1 @lshr_eq_one(i32 %V) {
  %shr = lshr i32 8, %V
  %cmp = icmp eq i32 %shr, 1
  ret i1 %cmp
}

; A negative constant is a large unsigned one here, so -8 >> 29 is 7.
; CHECK-LABEL: @lshr_negative_eq_seven(
; CHECK-NEXT: %[[CMP:.*]] = icmp eq i32 %V, 29
; CHECK-NEXT: ret i1 %[[CMP]]
define i1 @lshr_negative_eq_seven(i32 %V) {
  %shr = lshr i32 -8, %V
  %cmp = icmp eq i32 %shr, 7
  ret i1 %cmp
}

; No shift of -8 gives 5.
; CHECK-LABEL: @lshr_no_match(
; CHECK-NEXT: ret i1 false
define i1 @lshr_no_match(i32 %V) {
  %shr = lshr i32 -8, %V
  %cmp = icmp eq i32 %shr, 5
  ret i1 %cmp
}
