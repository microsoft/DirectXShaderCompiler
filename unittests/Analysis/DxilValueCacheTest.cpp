//===- DxilValueCacheTest.cpp - DxilValueCache unit tests -----------------===//
//
//                     The LLVM Compiler Infrastructure
//
// This file is distributed under the University of Illinois Open Source
// License. See LICENSE.TXT for details.
//
//===----------------------------------------------------------------------===//

#include "llvm/Analysis/DxilValueCache.h"
#include "llvm/AsmParser/Parser.h"
#include "llvm/IR/Constants.h"
#include "llvm/IR/InstIterator.h"
#include "llvm/IR/Instructions.h"
#include "llvm/IR/LLVMContext.h"
#include "llvm/IR/Module.h"
#include "llvm/Support/ErrorHandling.h"
#include "llvm/Support/SourceMgr.h"
#include "gtest/gtest.h"

using namespace llvm;

namespace {

std::unique_ptr<Module> parseAssembly(LLVMContext &Ctx, const char *Assembly) {
  SMDiagnostic Error;
  std::unique_ptr<Module> M = parseAssemblyString(Assembly, Error, Ctx);
  if (!M) {
    std::string ErrMsg;
    raw_string_ostream OS(ErrMsg);
    Error.print("", OS);
    report_fatal_error(OS.str().c_str());
  }
  return M;
}

Instruction *findInstruction(Function &F, StringRef Name) {
  for (Instruction &I : inst_range(F))
    if (I.getName() == Name)
      return &I;
  return nullptr;
}

BasicBlock *findBlock(Function &F, StringRef Name) {
  for (BasicBlock &BB : F)
    if (BB.getName() == Name)
      return &BB;
  return nullptr;
}

TEST(DxilValueCacheTest, ForgetInstructionAndTransitiveUsers) {
  LLVMContext Ctx;
  const char *IR = R"(
define void @f() {
entry:
  %a = add i32 1, 2
  %b = add i32 %a, 3
  %c = add i32 %b, 4
  %unrelated = add i32 10, 20
  ret void
}
)";
  std::unique_ptr<Module> M = parseAssembly(Ctx, IR);
  Function *F = M->getFunction("f");
  ASSERT_NE(F, nullptr);

  Instruction *A = findInstruction(*F, "a");
  Instruction *B = findInstruction(*F, "b");
  Instruction *C = findInstruction(*F, "c");
  Instruction *Unrelated = findInstruction(*F, "unrelated");
  ASSERT_NE(A, nullptr);
  ASSERT_NE(B, nullptr);
  ASSERT_NE(C, nullptr);
  ASSERT_NE(Unrelated, nullptr);

  DxilValueCache DVC;
  ASSERT_EQ(DVC.GetConstInt(C)->getZExtValue(), 10u);
  ASSERT_EQ(DVC.GetConstInt(Unrelated)->getZExtValue(), 30u);

  // Mutate %a and %unrelated in place, then forget only %a. %a and its
  // transitive users (%b, %c) must be recomputed while %unrelated keeps its
  // cached value.
  Type *I32Ty = Type::getInt32Ty(Ctx);
  A->setOperand(0, ConstantInt::get(I32Ty, 100));
  Unrelated->setOperand(0, ConstantInt::get(I32Ty, 999));

  DVC.ForgetValue(A);

  ConstantInt *NewA = DVC.GetConstInt(A);
  ConstantInt *NewB = DVC.GetConstInt(B);
  ConstantInt *NewC = DVC.GetConstInt(C);
  ConstantInt *CachedUnrelated = DVC.GetConstInt(Unrelated);
  ASSERT_NE(NewA, nullptr);
  ASSERT_NE(NewB, nullptr);
  ASSERT_NE(NewC, nullptr);
  ASSERT_NE(CachedUnrelated, nullptr);
  EXPECT_EQ(NewA->getZExtValue(), 102u);
  EXPECT_EQ(NewB->getZExtValue(), 105u);
  EXPECT_EQ(NewC->getZExtValue(), 109u);
  EXPECT_EQ(CachedUnrelated->getZExtValue(), 30u);
}

TEST(DxilValueCacheTest, ForgetBranchConditionInvalidatesSuccessors) {
  LLVMContext Ctx;
  const char *IR = R"(
define void @f() {
entry:
  %cond = icmp eq i32 1, 1
  br i1 %cond, label %then, label %else
then:
  br label %merge
else:
  br label %merge
merge:
  %p = phi i32 [ 10, %then ], [ 20, %else ]
  %u = add i32 %p, 1
  ret void
}
)";
  std::unique_ptr<Module> M = parseAssembly(Ctx, IR);
  Function *F = M->getFunction("f");
  ASSERT_NE(F, nullptr);

  Instruction *Cond = findInstruction(*F, "cond");
  Instruction *P = findInstruction(*F, "p");
  Instruction *U = findInstruction(*F, "u");
  BasicBlock *ThenBB = findBlock(*F, "then");
  BasicBlock *ElseBB = findBlock(*F, "else");
  ASSERT_NE(Cond, nullptr);
  ASSERT_NE(P, nullptr);
  ASSERT_NE(U, nullptr);
  ASSERT_NE(ThenBB, nullptr);
  ASSERT_NE(ElseBB, nullptr);

  DxilValueCache DVC;
  ASSERT_EQ(DVC.GetConstInt(U)->getZExtValue(), 11u);
  ASSERT_FALSE(DVC.IsUnreachable(ThenBB));
  ASSERT_TRUE(DVC.IsUnreachable(ElseBB));

  // Flip %cond from true to false and forget %cond. Successor block
  // reachability, the merge PHI, and its users must be invalidated.
  Type *I32Ty = Type::getInt32Ty(Ctx);
  Cond->setOperand(1, ConstantInt::get(I32Ty, 2));
  DVC.ForgetValue(Cond);

  EXPECT_TRUE(DVC.IsUnreachable(ThenBB));
  EXPECT_FALSE(DVC.IsUnreachable(ElseBB));
  ConstantInt *NewP = DVC.GetConstInt(P);
  ConstantInt *NewU = DVC.GetConstInt(U);
  ASSERT_NE(NewP, nullptr);
  ASSERT_NE(NewU, nullptr);
  EXPECT_EQ(NewP->getZExtValue(), 20u);
  EXPECT_EQ(NewU->getZExtValue(), 21u);
}

TEST(DxilValueCacheTest, ForgetSwitchTerminatorInvalidatesSuccessors) {
  LLVMContext Ctx;
  const char *IR = R"(
define void @f() {
entry:
  switch i32 1, label %default [
    i32 1, label %case1
    i32 2, label %case2
  ]
case1:
  br label %merge
case2:
  br label %merge
default:
  br label %merge
merge:
  %p = phi i32 [ 100, %case1 ], [ 200, %case2 ], [ 300, %default ]
  ret void
}
)";
  std::unique_ptr<Module> M = parseAssembly(Ctx, IR);
  Function *F = M->getFunction("f");
  ASSERT_NE(F, nullptr);

  BasicBlock *EntryBB = findBlock(*F, "entry");
  BasicBlock *Case1BB = findBlock(*F, "case1");
  BasicBlock *Case2BB = findBlock(*F, "case2");
  Instruction *P = findInstruction(*F, "p");
  ASSERT_NE(EntryBB, nullptr);
  ASSERT_NE(Case1BB, nullptr);
  ASSERT_NE(Case2BB, nullptr);
  ASSERT_NE(P, nullptr);

  SwitchInst *Sw = cast<SwitchInst>(EntryBB->getTerminator());

  DxilValueCache DVC;
  ASSERT_EQ(DVC.GetConstInt(P)->getZExtValue(), 100u);
  ASSERT_FALSE(DVC.IsUnreachable(Case1BB));
  ASSERT_TRUE(DVC.IsUnreachable(Case2BB));

  // Redirect the switch to case2 and forget the switch terminator.
  Type *I32Ty = Type::getInt32Ty(Ctx);
  Sw->setCondition(ConstantInt::get(I32Ty, 2));
  DVC.ForgetValue(Sw);

  EXPECT_TRUE(DVC.IsUnreachable(Case1BB));
  EXPECT_FALSE(DVC.IsUnreachable(Case2BB));
  ConstantInt *NewP = DVC.GetConstInt(P);
  ASSERT_NE(NewP, nullptr);
  EXPECT_EQ(NewP->getZExtValue(), 200u);
}

TEST(DxilValueCacheTest, ForgetBasicBlockInvalidatesInstructionsAndSuccessors) {
  LLVMContext Ctx;
  const char *IR = R"(
define void @f() {
entry:
  %x = add i32 1, 2
  br i1 true, label %then, label %else
then:
  br label %merge
else:
  br label %merge
merge:
  %p = phi i32 [ %x, %then ], [ 50, %else ]
  %y = add i32 %p, 1
  ret void
}
)";
  std::unique_ptr<Module> M = parseAssembly(Ctx, IR);
  Function *F = M->getFunction("f");
  ASSERT_NE(F, nullptr);

  BasicBlock *EntryBB = findBlock(*F, "entry");
  BasicBlock *ThenBB = findBlock(*F, "then");
  BasicBlock *ElseBB = findBlock(*F, "else");
  Instruction *X = findInstruction(*F, "x");
  Instruction *Y = findInstruction(*F, "y");
  ASSERT_NE(EntryBB, nullptr);
  ASSERT_NE(ThenBB, nullptr);
  ASSERT_NE(ElseBB, nullptr);
  ASSERT_NE(X, nullptr);
  ASSERT_NE(Y, nullptr);

  DxilValueCache DVC;
  ASSERT_EQ(DVC.GetConstInt(Y)->getZExtValue(), 4u);
  ASSERT_FALSE(DVC.IsUnreachable(ThenBB));
  ASSERT_TRUE(DVC.IsUnreachable(ElseBB));

  // Mutate both an instruction and the branch condition in entry, then forget
  // the entry BasicBlock.
  Type *I32Ty = Type::getInt32Ty(Ctx);
  X->setOperand(0, ConstantInt::get(I32Ty, 10));
  cast<BranchInst>(EntryBB->getTerminator())
      ->setCondition(ConstantInt::getFalse(Ctx));
  DVC.ForgetValue(EntryBB);

  ConstantInt *NewX = DVC.GetConstInt(X);
  ConstantInt *NewY = DVC.GetConstInt(Y);
  ASSERT_NE(NewX, nullptr);
  ASSERT_NE(NewY, nullptr);
  EXPECT_EQ(NewX->getZExtValue(), 12u);
  EXPECT_TRUE(DVC.IsUnreachable(ThenBB));
  EXPECT_FALSE(DVC.IsUnreachable(ElseBB));
  EXPECT_EQ(NewY->getZExtValue(), 51u);
}

TEST(DxilValueCacheTest, ForgetReplacedBranchTerminatorInvalidatesSuccessors) {
  LLVMContext Ctx;
  const char *IR = R"(
define void @f() {
entry:
  br i1 true, label %then, label %else
then:
  br label %merge
else:
  br label %merge
merge:
  %p = phi i32 [ 10, %then ], [ 20, %else ]
  ret void
}
)";
  std::unique_ptr<Module> M = parseAssembly(Ctx, IR);
  Function *F = M->getFunction("f");
  ASSERT_NE(F, nullptr);

  BasicBlock *EntryBB = findBlock(*F, "entry");
  BasicBlock *ThenBB = findBlock(*F, "then");
  BasicBlock *ElseBB = findBlock(*F, "else");
  Instruction *P = findInstruction(*F, "p");
  ASSERT_NE(EntryBB, nullptr);
  ASSERT_NE(ThenBB, nullptr);
  ASSERT_NE(ElseBB, nullptr);
  ASSERT_NE(P, nullptr);

  DxilValueCache DVC;
  ASSERT_EQ(DVC.GetConstInt(P)->getZExtValue(), 10u);
  ASSERT_FALSE(DVC.IsUnreachable(ThenBB));
  ASSERT_TRUE(DVC.IsUnreachable(ElseBB));

  // Replace entry's terminator with a new, uncached branch and forget it.
  EntryBB->getTerminator()->eraseFromParent();
  BranchInst *NewBr =
      BranchInst::Create(ThenBB, ElseBB, ConstantInt::getFalse(Ctx), EntryBB);
  DVC.ForgetValue(NewBr);

  EXPECT_TRUE(DVC.IsUnreachable(ThenBB));
  EXPECT_FALSE(DVC.IsUnreachable(ElseBB));
  ConstantInt *NewP = DVC.GetConstInt(P);
  ASSERT_NE(NewP, nullptr);
  EXPECT_EQ(NewP->getZExtValue(), 20u);
}

TEST(DxilValueCacheTest,
     ForgetBranchConditionAfterResetUnknownsInvalidatesSuccessors) {
  LLVMContext Ctx;
  const char *IR = R"(
define void @f() {
entry:
  %cond = icmp eq i32 1, 1
  br i1 %cond, label %then, label %else
then:
  br label %merge
else:
  br label %merge
merge:
  %p = phi i32 [ 10, %then ], [ 20, %else ]
  ret void
}
)";
  std::unique_ptr<Module> M = parseAssembly(Ctx, IR);
  Function *F = M->getFunction("f");
  ASSERT_NE(F, nullptr);

  Instruction *Cond = findInstruction(*F, "cond");
  Instruction *P = findInstruction(*F, "p");
  BasicBlock *ThenBB = findBlock(*F, "then");
  BasicBlock *ElseBB = findBlock(*F, "else");
  ASSERT_NE(Cond, nullptr);
  ASSERT_NE(P, nullptr);
  ASSERT_NE(ThenBB, nullptr);
  ASSERT_NE(ElseBB, nullptr);

  DxilValueCache DVC;
  ASSERT_EQ(DVC.GetConstInt(P)->getZExtValue(), 10u);
  ASSERT_FALSE(DVC.IsUnreachable(ThenBB));
  ASSERT_TRUE(DVC.IsUnreachable(ElseBB));

  // Evict sentinel entries (including the branch terminator), then mutate and
  // forget %cond.
  DVC.ResetUnknowns();
  Cond->setOperand(1, ConstantInt::get(Type::getInt32Ty(Ctx), 2));
  DVC.ForgetValue(Cond);

  EXPECT_TRUE(DVC.IsUnreachable(ThenBB));
  EXPECT_FALSE(DVC.IsUnreachable(ElseBB));
  ConstantInt *NewP = DVC.GetConstInt(P);
  ASSERT_NE(NewP, nullptr);
  EXPECT_EQ(NewP->getZExtValue(), 20u);
}

TEST(DxilValueCacheTest,
     ForgetTerminatorWithInsertedForwardingBlockInvalidatesSuccessors) {
  LLVMContext Ctx;
  const char *IR = R"(
define void @f() {
entry:
  br i1 true, label %a, label %b
a:
  br label %merge
b:
  br label %merge
merge:
  %p = phi i32 [ 10, %a ], [ 20, %b ]
  ret void
}
)";
  std::unique_ptr<Module> M = parseAssembly(Ctx, IR);
  Function *F = M->getFunction("f");
  ASSERT_NE(F, nullptr);

  BasicBlock *EntryBB = findBlock(*F, "entry");
  BasicBlock *ABB = findBlock(*F, "a");
  BasicBlock *BBB = findBlock(*F, "b");
  Instruction *P = findInstruction(*F, "p");
  ASSERT_NE(EntryBB, nullptr);
  ASSERT_NE(ABB, nullptr);
  ASSERT_NE(BBB, nullptr);
  ASSERT_NE(P, nullptr);

  DxilValueCache DVC;
  ASSERT_EQ(DVC.GetConstInt(P)->getZExtValue(), 10u);
  ASSERT_TRUE(DVC.IsUnreachable(BBB));

  // Insert a new forwarding block %split -> %b, redirect %entry to branch to
  // %split instead of %b, and forget %entry's terminator.
  BasicBlock *SplitBB = BasicBlock::Create(Ctx, "split", F, BBB);
  BranchInst::Create(BBB, SplitBB);
  BranchInst *Br = cast<BranchInst>(EntryBB->getTerminator());
  Br->setCondition(ConstantInt::getFalse(Ctx));
  Br->setSuccessor(1, SplitBB);
  DVC.ForgetValue(Br);

  EXPECT_FALSE(DVC.IsUnreachable(BBB));
  ConstantInt *NewP = DVC.GetConstInt(P);
  ASSERT_NE(NewP, nullptr);
  EXPECT_EQ(NewP->getZExtValue(), 20u);
}

TEST(DxilValueCacheTest,
     ForgetInstructionAfterResetUnknownsInvalidatesCachedUser) {
  LLVMContext Ctx;
  const char *IR = R"(
define void @f(i32 %arg) {
entry:
  %x = or i32 %arg, 1
  %cmp = icmp eq i32 %x, 0
  ret void
}
)";
  std::unique_ptr<Module> M = parseAssembly(Ctx, IR);
  Function *F = M->getFunction("f");
  ASSERT_NE(F, nullptr);

  Instruction *X = findInstruction(*F, "x");
  Instruction *Cmp = findInstruction(*F, "cmp");
  ASSERT_NE(X, nullptr);
  ASSERT_NE(Cmp, nullptr);

  DxilValueCache DVC;
  ConstantInt *CachedCmp = DVC.GetConstInt(Cmp);
  ASSERT_NE(CachedCmp, nullptr);
  ASSERT_EQ(CachedCmp->getZExtValue(), 0u);

  // Evict unknown sentinel entries (including %x), then mutate and forget %x.
  DVC.ResetUnknowns();
  X->setOperand(1, ConstantInt::get(Type::getInt32Ty(Ctx), 0));
  DVC.ForgetValue(X);

  EXPECT_EQ(DVC.GetConstInt(Cmp), nullptr);
}

} // end anonymous namespace
