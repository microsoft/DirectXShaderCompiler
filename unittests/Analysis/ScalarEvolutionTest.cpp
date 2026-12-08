//===- ScalarEvolutionsTest.cpp - ScalarEvolution unit tests --------------===//
//
//                     The LLVM Compiler Infrastructure
//
// This file is distributed under the University of Illinois Open Source
// License. See LICENSE.TXT for details.
//
//===----------------------------------------------------------------------===//

#include "llvm/Analysis/ScalarEvolutionExpressions.h"
#include "llvm/ADT/SmallVector.h"
#include "llvm/Analysis/LoopInfo.h"
#include "llvm/IR/Constants.h"
#include "llvm/IR/GlobalVariable.h"
#include "llvm/IR/LLVMContext.h"
#include "llvm/IR/Module.h"
#include "llvm/IR/LegacyPassManager.h"
#include "gtest/gtest.h"
// HLSL Change Begin
#include "llvm/AsmParser/Parser.h"
#include "llvm/IR/InstIterator.h"
#include "llvm/Support/SourceMgr.h"
// HLSL Change End

namespace llvm {
namespace {

// We use this fixture to ensure that we clean up ScalarEvolution before
// deleting the PassManager.
class ScalarEvolutionsTest : public testing::Test {
protected:
  ScalarEvolutionsTest() : M("", Context), SE(*new ScalarEvolution) {}
  ~ScalarEvolutionsTest() override {
    // Manually clean up, since we allocated new SCEV objects after the
    // pass was finished.
    SE.releaseMemory();
  }
  LLVMContext Context;
  Module M;
  legacy::PassManager PM;
  ScalarEvolution &SE;
};

TEST_F(ScalarEvolutionsTest, SCEVUnknownRAUW) {
  FunctionType *FTy = FunctionType::get(Type::getVoidTy(Context),
                                              std::vector<Type *>(), false);
  Function *F = cast<Function>(M.getOrInsertFunction("f", FTy));
  BasicBlock *BB = BasicBlock::Create(Context, "entry", F);
  ReturnInst::Create(Context, nullptr, BB);

  Type *Ty = Type::getInt1Ty(Context);
  Constant *Init = Constant::getNullValue(Ty);
  Value *V0 = new GlobalVariable(M, Ty, false, GlobalValue::ExternalLinkage, Init, "V0");
  Value *V1 = new GlobalVariable(M, Ty, false, GlobalValue::ExternalLinkage, Init, "V1");
  Value *V2 = new GlobalVariable(M, Ty, false, GlobalValue::ExternalLinkage, Init, "V2");

  // Create a ScalarEvolution and "run" it so that it gets initialized.
  PM.add(&SE);
  PM.run(M);

  const SCEV *S0 = SE.getSCEV(V0);
  const SCEV *S1 = SE.getSCEV(V1);
  const SCEV *S2 = SE.getSCEV(V2);

  const SCEV *P0 = SE.getAddExpr(S0, S0);
  const SCEV *P1 = SE.getAddExpr(S1, S1);
  const SCEV *P2 = SE.getAddExpr(S2, S2);

  const SCEVMulExpr *M0 = cast<SCEVMulExpr>(P0);
  const SCEVMulExpr *M1 = cast<SCEVMulExpr>(P1);
  const SCEVMulExpr *M2 = cast<SCEVMulExpr>(P2);

  EXPECT_EQ(cast<SCEVConstant>(M0->getOperand(0))->getValue()->getZExtValue(),
            2u);
  EXPECT_EQ(cast<SCEVConstant>(M1->getOperand(0))->getValue()->getZExtValue(),
            2u);
  EXPECT_EQ(cast<SCEVConstant>(M2->getOperand(0))->getValue()->getZExtValue(),
            2u);

  // Before the RAUWs, these are all pointing to separate values.
  EXPECT_EQ(cast<SCEVUnknown>(M0->getOperand(1))->getValue(), V0);
  EXPECT_EQ(cast<SCEVUnknown>(M1->getOperand(1))->getValue(), V1);
  EXPECT_EQ(cast<SCEVUnknown>(M2->getOperand(1))->getValue(), V2);

  // Do some RAUWs.
  V2->replaceAllUsesWith(V1);
  V1->replaceAllUsesWith(V0);

  // After the RAUWs, these should all be pointing to V0.
  EXPECT_EQ(cast<SCEVUnknown>(M0->getOperand(1))->getValue(), V0);
  EXPECT_EQ(cast<SCEVUnknown>(M1->getOperand(1))->getValue(), V0);
  EXPECT_EQ(cast<SCEVUnknown>(M2->getOperand(1))->getValue(), V0);
}

TEST_F(ScalarEvolutionsTest, SCEVMultiplyAddRecs) {
  Type *Ty = Type::getInt32Ty(Context);
  SmallVector<Type *, 10> Types;
  Types.append(10, Ty);
  FunctionType *FTy = FunctionType::get(Type::getVoidTy(Context), Types, false);
  Function *F = cast<Function>(M.getOrInsertFunction("f", FTy));
  BasicBlock *BB = BasicBlock::Create(Context, "entry", F);
  ReturnInst::Create(Context, nullptr, BB);

  // Create a ScalarEvolution and "run" it so that it gets initialized.
  PM.add(&SE);
  PM.run(M);

  // It's possible to produce an empty loop through the default constructor,
  // but you can't add any blocks to it without a LoopInfo pass.
  Loop L;
  const_cast<std::vector<BasicBlock*>&>(L.getBlocks()).push_back(BB);

  Function::arg_iterator AI = F->arg_begin();
  SmallVector<const SCEV *, 5> A;
  A.push_back(SE.getSCEV(&*AI++));
  A.push_back(SE.getSCEV(&*AI++));
  A.push_back(SE.getSCEV(&*AI++));
  A.push_back(SE.getSCEV(&*AI++));
  A.push_back(SE.getSCEV(&*AI++));
  const SCEV *A_rec = SE.getAddRecExpr(A, &L, SCEV::FlagAnyWrap);

  SmallVector<const SCEV *, 5> B;
  B.push_back(SE.getSCEV(&*AI++));
  B.push_back(SE.getSCEV(&*AI++));
  B.push_back(SE.getSCEV(&*AI++));
  B.push_back(SE.getSCEV(&*AI++));
  B.push_back(SE.getSCEV(&*AI++));
  const SCEV *B_rec = SE.getAddRecExpr(B, &L, SCEV::FlagAnyWrap);

  /* Spot check that we perform this transformation:
     {A0,+,A1,+,A2,+,A3,+,A4} * {B0,+,B1,+,B2,+,B3,+,B4} =
     {A0*B0,+,
      A1*B0 + A0*B1 + A1*B1,+,
      A2*B0 + 2A1*B1 + A0*B2 + 2A2*B1 + 2A1*B2 + A2*B2,+,
      A3*B0 + 3A2*B1 + 3A1*B2 + A0*B3 + 3A3*B1 + 6A2*B2 + 3A1*B3 + 3A3*B2 +
        3A2*B3 + A3*B3,+,
      A4*B0 + 4A3*B1 + 6A2*B2 + 4A1*B3 + A0*B4 + 4A4*B1 + 12A3*B2 + 12A2*B3 +
        4A1*B4 + 6A4*B2 + 12A3*B3 + 6A2*B4 + 4A4*B3 + 4A3*B4 + A4*B4,+,
      5A4*B1 + 10A3*B2 + 10A2*B3 + 5A1*B4 + 20A4*B2 + 30A3*B3 + 20A2*B4 +
        30A4*B3 + 30A3*B4 + 20A4*B4,+,
      15A4*B2 + 20A3*B3 + 15A2*B4 + 60A4*B3 + 60A3*B4 + 90A4*B4,+,
      35A4*B3 + 35A3*B4 + 140A4*B4,+,
      70A4*B4}
  */

  const SCEVAddRecExpr *Product =
      dyn_cast<SCEVAddRecExpr>(SE.getMulExpr(A_rec, B_rec));
  ASSERT_TRUE(Product);
  ASSERT_EQ(Product->getNumOperands(), 9u);

  SmallVector<const SCEV *, 16> Sum;
  Sum.push_back(SE.getMulExpr(A[0], B[0]));
  EXPECT_EQ(Product->getOperand(0), SE.getAddExpr(Sum));
  Sum.clear();

  // SCEV produces different an equal but different expression for these.
  // Re-enable when PR11052 is fixed.
#if 0
  Sum.push_back(SE.getMulExpr(A[1], B[0]));
  Sum.push_back(SE.getMulExpr(A[0], B[1]));
  Sum.push_back(SE.getMulExpr(A[1], B[1]));
  EXPECT_EQ(Product->getOperand(1), SE.getAddExpr(Sum));
  Sum.clear();

  Sum.push_back(SE.getMulExpr(A[2], B[0]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 2), A[1], B[1]));
  Sum.push_back(SE.getMulExpr(A[0], B[2]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 2), A[2], B[1]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 2), A[1], B[2]));
  Sum.push_back(SE.getMulExpr(A[2], B[2]));
  EXPECT_EQ(Product->getOperand(2), SE.getAddExpr(Sum));
  Sum.clear();

  Sum.push_back(SE.getMulExpr(A[3], B[0]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 3), A[2], B[1]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 3), A[1], B[2]));
  Sum.push_back(SE.getMulExpr(A[0], B[3]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 3), A[3], B[1]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 6), A[2], B[2]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 3), A[1], B[3]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 3), A[3], B[2]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 3), A[2], B[3]));
  Sum.push_back(SE.getMulExpr(A[3], B[3]));
  EXPECT_EQ(Product->getOperand(3), SE.getAddExpr(Sum));
  Sum.clear();

  Sum.push_back(SE.getMulExpr(A[4], B[0]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 4), A[3], B[1]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 6), A[2], B[2]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 4), A[1], B[3]));
  Sum.push_back(SE.getMulExpr(A[0], B[4]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 4), A[4], B[1]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 12), A[3], B[2]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 12), A[2], B[3]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 4), A[1], B[4]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 6), A[4], B[2]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 12), A[3], B[3]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 6), A[2], B[4]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 4), A[4], B[3]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 4), A[3], B[4]));
  Sum.push_back(SE.getMulExpr(A[4], B[4]));
  EXPECT_EQ(Product->getOperand(4), SE.getAddExpr(Sum));
  Sum.clear();

  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 5), A[4], B[1]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 10), A[3], B[2]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 10), A[2], B[3]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 5), A[1], B[4]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 20), A[4], B[2]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 30), A[3], B[3]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 20), A[2], B[4]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 30), A[4], B[3]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 30), A[3], B[4]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 20), A[4], B[4]));
  EXPECT_EQ(Product->getOperand(5), SE.getAddExpr(Sum));
  Sum.clear();

  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 15), A[4], B[2]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 20), A[3], B[3]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 15), A[2], B[4]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 60), A[4], B[3]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 60), A[3], B[4]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 90), A[4], B[4]));
  EXPECT_EQ(Product->getOperand(6), SE.getAddExpr(Sum));
  Sum.clear();

  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 35), A[4], B[3]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 35), A[3], B[4]));
  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 140), A[4], B[4]));
  EXPECT_EQ(Product->getOperand(7), SE.getAddExpr(Sum));
  Sum.clear();
#endif

  Sum.push_back(SE.getMulExpr(SE.getConstant(Ty, 70), A[4], B[4]));
  EXPECT_EQ(Product->getOperand(8), SE.getAddExpr(Sum));
}

// HLSL Change Begin
class ScalarEvolutionsDVCInvalidationTest : public testing::Test {
protected:
  LLVMContext Ctx;

  static Instruction *findInstruction(Function &F, StringRef Name) {
    for (Instruction &I : inst_range(F))
      if (I.getName() == Name)
        return &I;
    return nullptr;
  }

  static BasicBlock *findBlock(Function &F, StringRef Name) {
    for (BasicBlock &BB : F)
      if (BB.getName() == Name)
        return &BB;
    return nullptr;
  }

  // The legacy PassManager releases DominatorTree and LoopInfo as soon as
  // ScalarEvolution::runOnFunction returns, so loop trip-count queries must run
  // inside a pass requiring both LoopInfoWrapperPass and ScalarEvolution.
  template <typename CallbackT>
  void runWithSE(const char *IR, CallbackT Callback) {
    SMDiagnostic Error;
    std::unique_ptr<Module> M = parseAssemblyString(IR, Error, Ctx);
    ASSERT_NE(M.get(), nullptr);

    PassRegistry &Registry = *PassRegistry::getPassRegistry();
    initializeLoopInfoWrapperPassPass(Registry);
    initializeScalarEvolutionPass(Registry);

    static char ID = 0;
    struct TestPass : public FunctionPass {
      CallbackT Callback;
      explicit TestPass(CallbackT CB) : FunctionPass(ID), Callback(CB) {}
      void getAnalysisUsage(AnalysisUsage &AU) const override {
        AU.setPreservesAll();
        AU.addRequired<LoopInfoWrapperPass>();
        AU.addRequired<ScalarEvolution>();
      }
      bool runOnFunction(Function &F) override {
        Callback(F, getAnalysis<LoopInfoWrapperPass>().getLoopInfo(),
                 getAnalysis<ScalarEvolution>());
        return false;
      }
    };

    legacy::PassManager PM;
    PM.add(new TestPass(Callback));
    PM.run(*M);
  }
};

TEST_F(ScalarEvolutionsDVCInvalidationTest, ForgetValueInvalidatesDVC) {
  const char *IR = R"(
define void @f(i32 %unknown) {
entry:
  br i1 true, label %then, label %else
then:
  br label %merge
else:
  br label %merge
merge:
  %limit = phi i32 [ 4, %then ], [ %unknown, %else ]
  br label %loop1

loop1:
  %i1 = phi i32 [ 0, %merge ], [ %i1.next, %loop1 ]
  %i1.next = add i32 %i1, 1
  %cond1 = icmp eq i32 %i1.next, %limit
  br i1 %cond1, label %loop2, label %loop1

loop2:
  %i2 = phi i32 [ 0, %loop1 ], [ %i2.next, %loop2 ]
  %i2.next = add i32 %i2, 1
  %cond2 = icmp eq i32 %i2.next, %limit
  br i1 %cond2, label %exit, label %loop2

exit:
  ret void
}
)";
  runWithSE(IR, [&](Function &F, LoopInfo &LI, ScalarEvolution &SE) {
    PHINode *Limit = cast<PHINode>(findInstruction(F, "limit"));
    BasicBlock *Loop1BB = findBlock(F, "loop1");
    BasicBlock *Loop2BB = findBlock(F, "loop2");
    ASSERT_NE(Limit, nullptr);
    ASSERT_NE(Loop1BB, nullptr);
    ASSERT_NE(Loop2BB, nullptr);

    Loop *L1 = LI.getLoopFor(Loop1BB);
    Loop *L2 = LI.getLoopFor(Loop2BB);
    ASSERT_NE(L1, nullptr);
    ASSERT_NE(L2, nullptr);

    // Populate ScalarEvolution's DxilValueCache with %limit = 4 via loop1.
    const SCEVConstant *BE1 =
        dyn_cast<SCEVConstant>(SE.getBackedgeTakenCount(L1));
    ASSERT_NE(BE1, nullptr);
    EXPECT_EQ(BE1->getValue()->getZExtValue(), 3u);

    // Mutate %limit to 8 and invalidate it via forgetValue; loop2 must see 8.
    Limit->setIncomingValue(0, ConstantInt::get(Type::getInt32Ty(Ctx), 8));
    SE.forgetValue(Limit);

    const SCEVConstant *BE2 =
        dyn_cast<SCEVConstant>(SE.getBackedgeTakenCount(L2));
    ASSERT_NE(BE2, nullptr);
    EXPECT_EQ(BE2->getValue()->getZExtValue(), 7u);
  });
}

TEST_F(ScalarEvolutionsDVCInvalidationTest, ForgetLoopInvalidatesDVC) {
  const char *IR = R"(
define void @f(i32 %unknown) {
entry:
  br label %loop

loop:
  %i = phi i32 [ 0, %entry ], [ %i.next, %latch ]
  br i1 true, label %then, label %else
then:
  br label %latch
else:
  br label %latch
latch:
  %limit = phi i32 [ 4, %then ], [ %unknown, %else ]
  %i.next = add i32 %i, 1
  %cond = icmp eq i32 %i.next, %limit
  br i1 %cond, label %exit, label %loop

exit:
  ret void
}
)";
  runWithSE(IR, [&](Function &F, LoopInfo &LI, ScalarEvolution &SE) {
    PHINode *Limit = cast<PHINode>(findInstruction(F, "limit"));
    BasicBlock *LoopBB = findBlock(F, "loop");
    ASSERT_NE(Limit, nullptr);
    ASSERT_NE(LoopBB, nullptr);

    Loop *L = LI.getLoopFor(LoopBB);
    ASSERT_NE(L, nullptr);

    // Populate ScalarEvolution's DxilValueCache with %limit = 4 inside %loop.
    const SCEVConstant *BE1 =
        dyn_cast<SCEVConstant>(SE.getBackedgeTakenCount(L));
    ASSERT_NE(BE1, nullptr);
    EXPECT_EQ(BE1->getValue()->getZExtValue(), 3u);

    // Mutate %limit to 8 and invalidate the loop via forgetLoop.
    Limit->setIncomingValue(0, ConstantInt::get(Type::getInt32Ty(Ctx), 8));
    SE.forgetLoop(L);

    const SCEVConstant *BE2 =
        dyn_cast<SCEVConstant>(SE.getBackedgeTakenCount(L));
    ASSERT_NE(BE2, nullptr);
    EXPECT_EQ(BE2->getValue()->getZExtValue(), 7u);
  });
}

TEST_F(ScalarEvolutionsDVCInvalidationTest,
       ForgetLoopDispositionsInvalidatesDVC) {
  const char *IR = R"(
define void @f(i32 %unknown) {
entry:
  br i1 true, label %then, label %else
then:
  br label %merge
else:
  br label %merge
merge:
  %limit = phi i32 [ 4, %then ], [ %unknown, %else ]
  br label %loop1

loop1:
  %i1 = phi i32 [ 0, %merge ], [ %i1.next, %loop1 ]
  %i1.next = add i32 %i1, 1
  %cond1 = icmp eq i32 %i1.next, %limit
  br i1 %cond1, label %loop2, label %loop1

loop2:
  %i2 = phi i32 [ 0, %loop1 ], [ %i2.next, %loop2 ]
  %i2.next = add i32 %i2, 1
  %cond2 = icmp eq i32 %i2.next, %limit
  br i1 %cond2, label %exit, label %loop2

exit:
  ret void
}
)";
  runWithSE(IR, [&](Function &F, LoopInfo &LI, ScalarEvolution &SE) {
    PHINode *Limit = cast<PHINode>(findInstruction(F, "limit"));
    BasicBlock *Loop1BB = findBlock(F, "loop1");
    BasicBlock *Loop2BB = findBlock(F, "loop2");
    ASSERT_NE(Limit, nullptr);
    ASSERT_NE(Loop1BB, nullptr);
    ASSERT_NE(Loop2BB, nullptr);

    Loop *L1 = LI.getLoopFor(Loop1BB);
    Loop *L2 = LI.getLoopFor(Loop2BB);
    ASSERT_NE(L1, nullptr);
    ASSERT_NE(L2, nullptr);

    // Populate ScalarEvolution's DxilValueCache with %limit = 4 via loop1.
    const SCEVConstant *BE1 =
        dyn_cast<SCEVConstant>(SE.getBackedgeTakenCount(L1));
    ASSERT_NE(BE1, nullptr);
    EXPECT_EQ(BE1->getValue()->getZExtValue(), 3u);

    // Mutate %limit to 8 and reset via forgetLoopDispositions; loop2 must
    // see 8.
    Limit->setIncomingValue(0, ConstantInt::get(Type::getInt32Ty(Ctx), 8));
    SE.forgetLoopDispositions(L1);

    const SCEVConstant *BE2 =
        dyn_cast<SCEVConstant>(SE.getBackedgeTakenCount(L2));
    ASSERT_NE(BE2, nullptr);
    EXPECT_EQ(BE2->getValue()->getZExtValue(), 7u);
  });
}

TEST_F(ScalarEvolutionsDVCInvalidationTest,
       ForgetValueInvalidatesStartValueDVC) {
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
  %start = phi i32 [ 0, %then ], [ 4, %else ]
  br label %loop1

loop1:
  %i1 = phi i32 [ %start, %merge ], [ %i1.next, %loop1 ]
  %i1.next = add i32 %i1, 1
  %cmp1 = icmp eq i32 %i1.next, 8
  br i1 %cmp1, label %loop2, label %loop1

loop2:
  %i2 = phi i32 [ %start, %loop1 ], [ %i2.next, %loop2 ]
  %i2.next = add i32 %i2, 1
  %cmp2 = icmp eq i32 %i2.next, 8
  br i1 %cmp2, label %exit, label %loop2

exit:
  ret void
}
)";
  runWithSE(IR, [&](Function &F, LoopInfo &LI, ScalarEvolution &SE) {
    Instruction *Cond = findInstruction(F, "cond");
    BasicBlock *Loop1BB = findBlock(F, "loop1");
    BasicBlock *Loop2BB = findBlock(F, "loop2");
    ASSERT_NE(Cond, nullptr);
    ASSERT_NE(Loop1BB, nullptr);
    ASSERT_NE(Loop2BB, nullptr);

    Loop *L1 = LI.getLoopFor(Loop1BB);
    Loop *L2 = LI.getLoopFor(Loop2BB);
    ASSERT_NE(L1, nullptr);
    ASSERT_NE(L2, nullptr);

    // Populate ScalarEvolution's DxilValueCache with %start = 0 via loop1.
    const SCEVConstant *BE1 =
        dyn_cast<SCEVConstant>(SE.getBackedgeTakenCount(L1));
    ASSERT_NE(BE1, nullptr);
    EXPECT_EQ(BE1->getValue()->getZExtValue(), 7u);

    // Flip %cond so %start becomes 4 and invalidate %cond via forgetValue.
    Cond->setOperand(1, ConstantInt::get(Type::getInt32Ty(Ctx), 2));
    SE.forgetValue(Cond);

    const SCEVConstant *BE2 =
        dyn_cast<SCEVConstant>(SE.getBackedgeTakenCount(L2));
    ASSERT_NE(BE2, nullptr);
    EXPECT_EQ(BE2->getValue()->getZExtValue(), 3u);
  });
}

TEST_F(ScalarEvolutionsDVCInvalidationTest, ForgetLoopInvalidatesBodyStepDVC) {
  const char *IR = R"(
define void @f() {
entry:
  br label %loop

loop:
  %i = phi i32 [ 0, %entry ], [ %i.next, %latch ]
  br i1 true, label %then, label %else
then:
  br label %latch
else:
  br label %latch
latch:
  %step = phi i32 [ 1, %then ], [ 2, %else ]
  %i.next = add i32 %i, %step
  %cond = icmp eq i32 %i.next, 8
  br i1 %cond, label %exit, label %loop

exit:
  ret void
}
)";
  runWithSE(IR, [&](Function &F, LoopInfo &LI, ScalarEvolution &SE) {
    BasicBlock *LoopBB = findBlock(F, "loop");
    ASSERT_NE(LoopBB, nullptr);

    Loop *L = LI.getLoopFor(LoopBB);
    ASSERT_NE(L, nullptr);

    // Populate ScalarEvolution's DxilValueCache with %step = 1 inside %loop.
    const SCEVConstant *BE1 =
        dyn_cast<SCEVConstant>(SE.getBackedgeTakenCount(L));
    ASSERT_NE(BE1, nullptr);
    EXPECT_EQ(BE1->getValue()->getZExtValue(), 7u);

    // Flip the branch inside %loop so %step becomes 2, then call forgetLoop.
    cast<BranchInst>(LoopBB->getTerminator())
        ->setCondition(ConstantInt::getFalse(Ctx));
    SE.forgetLoop(L);

    const SCEVConstant *BE2 =
        dyn_cast<SCEVConstant>(SE.getBackedgeTakenCount(L));
    ASSERT_NE(BE2, nullptr);
    EXPECT_EQ(BE2->getValue()->getZExtValue(), 3u);
  });
}

TEST_F(ScalarEvolutionsDVCInvalidationTest,
       ForgetLoopInvalidatesHeaderPredTerminatorDVC) {
  const char *IR = R"(
define void @f() {
entry:
  br i1 true, label %loop1, label %other

loop1:
  %i1 = phi i32 [ 0, %entry ], [ %i1.next, %loop1 ]
  %inv = phi i32 [ 4, %entry ], [ %inv, %loop1 ]
  %x1 = and i32 %i1, 7
  %i1.next = add i32 %x1, 1
  %cond1 = icmp eq i32 %i1.next, %inv
  br i1 %cond1, label %merge, label %loop1

other:
  br label %merge

merge:
  %limit2 = phi i32 [ 4, %loop1 ], [ 8, %other ]
  br label %loop2

loop2:
  %i2 = phi i32 [ 0, %merge ], [ %i2.next, %loop2 ]
  %x2 = and i32 %i2, 7
  %i2.next = add i32 %x2, 1
  %cond2 = icmp eq i32 %i2.next, %limit2
  br i1 %cond2, label %exit, label %loop2

exit:
  ret void
}
)";
  runWithSE(IR, [&](Function &F, LoopInfo &LI, ScalarEvolution &SE) {
    BasicBlock *EntryBB = findBlock(F, "entry");
    BasicBlock *Loop1BB = findBlock(F, "loop1");
    BasicBlock *Loop2BB = findBlock(F, "loop2");
    ASSERT_NE(EntryBB, nullptr);
    ASSERT_NE(Loop1BB, nullptr);
    ASSERT_NE(Loop2BB, nullptr);

    Loop *L1 = LI.getLoopFor(Loop1BB);
    Loop *L2 = LI.getLoopFor(Loop2BB);
    ASSERT_NE(L1, nullptr);
    ASSERT_NE(L2, nullptr);

    // Querying loop1 evaluates %inv, which caches %entry's terminator and marks
    // its other successor (%other) unreachable in ScalarEvolution's DVC.
    const SCEVConstant *BE1 =
        dyn_cast<SCEVConstant>(SE.getBackedgeTakenCount(L1));
    ASSERT_NE(BE1, nullptr);
    EXPECT_EQ(BE1->getValue()->getZExtValue(), 3u);

    // Flip %entry's branch so %other becomes reachable, then invalidate loop1.
    // forgetLoop must forget %entry's terminator so %other is no longer cached
    // as unreachable when loop2 queries %limit2.
    cast<BranchInst>(EntryBB->getTerminator())
        ->setCondition(ConstantInt::getFalse(Ctx));
    SE.forgetLoop(L1);

    EXPECT_TRUE(isa<SCEVCouldNotCompute>(SE.getBackedgeTakenCount(L2)));
  });
}

TEST_F(ScalarEvolutionsDVCInvalidationTest, RAUWInvalidatesDVCUsers) {
  const char *IR = R"(
define void @f(i32 %unknown) {
entry:
  br i1 true, label %then, label %else
then:
  br label %merge
else:
  br label %merge
merge:
  %limit = phi i32 [ 4, %then ], [ %unknown, %else ]
  %bound = add i32 %limit, 1
  br label %loop1

loop1:
  %i1 = phi i32 [ 0, %merge ], [ %i1.next, %loop1 ]
  %i1.next = add i32 %i1, 1
  %cond1 = icmp eq i32 %i1.next, %bound
  br i1 %cond1, label %loop2, label %loop1

loop2:
  %i2 = phi i32 [ 0, %loop1 ], [ %i2.next, %loop2 ]
  %x2 = and i32 %i2, 15
  %i2.next = add i32 %x2, 1
  %cond2 = icmp eq i32 %i2.next, %bound
  br i1 %cond2, label %exit, label %loop2

exit:
  ret void
}
)";
  runWithSE(IR, [&](Function &F, LoopInfo &LI, ScalarEvolution &SE) {
    Instruction *Limit = findInstruction(F, "limit");
    BasicBlock *Loop1BB = findBlock(F, "loop1");
    BasicBlock *Loop2BB = findBlock(F, "loop2");
    ASSERT_NE(Limit, nullptr);
    ASSERT_NE(Loop1BB, nullptr);
    ASSERT_NE(Loop2BB, nullptr);

    Loop *L1 = LI.getLoopFor(Loop1BB);
    Loop *L2 = LI.getLoopFor(Loop2BB);
    ASSERT_NE(L1, nullptr);
    ASSERT_NE(L2, nullptr);

    // Populate ScalarEvolution's DxilValueCache with %limit = 4, %bound = 5.
    const SCEVConstant *BE1 =
        dyn_cast<SCEVConstant>(SE.getBackedgeTakenCount(L1));
    ASSERT_NE(BE1, nullptr);
    EXPECT_EQ(BE1->getValue()->getZExtValue(), 4u);

    // Replace %limit with 8 without calling forgetValue. SE must update
    // automatically on RAUW (including its owned DVC), so loop2 must see 9.
    Limit->replaceAllUsesWith(ConstantInt::get(Type::getInt32Ty(Ctx), 8));

    const SCEVConstant *BE2 =
        dyn_cast<SCEVConstant>(SE.getBackedgeTakenCount(L2));
    ASSERT_NE(BE2, nullptr);
    EXPECT_EQ(BE2->getValue()->getZExtValue(), 8u);
  });
}
// HLSL Change End

}  // end anonymous namespace
}  // end namespace llvm
