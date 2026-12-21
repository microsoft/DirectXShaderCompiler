//===--------- DxilValueCache.h - Dxil Constant Value Cache --------------===//
//
//                     The LLVM Compiler Infrastructure
//
// This file is distributed under the University of Illinois Open Source
// License. See LICENSE.TXT for details.
//
//===----------------------------------------------------------------------===//

#ifndef LLVM_ANALYSIS_DXILVALUECACHE_H
#define LLVM_ANALYSIS_DXILVALUECACHE_H

#include "llvm/ADT/ArrayRef.h"
#include "llvm/ADT/SmallPtrSet.h"
#include "llvm/IR/ValueMap.h"
#include "llvm/Pass.h"

namespace llvm {

class Module;
class DominatorTree;
class Constant;
class ConstantInt;
class PHINode;
class TerminatorInst;

struct DxilValueCache : public FunctionPass {
  static char ID;

  // Special Weak Value to Weak Value map.
  struct WeakValueMap {
    struct ValueVH : public CallbackVH {
      DxilValueCache *DVC;
      ValueVH(Value *V, DxilValueCache *DVC = nullptr)
          : CallbackVH(V), DVC(DVC) {}
      void allUsesReplacedWith(Value *) override;
    };
    struct ValueEntry {
      WeakTrackingVH Value;
      ValueVH Self;
      ValueEntry() : Value(nullptr), Self(nullptr) {}
      inline void Set(llvm::Value *Key, llvm::Value *V,
                      DxilValueCache *Cache = nullptr) {
        Self = ValueVH(Key, Cache);
        Value = V;
      }
      inline bool IsStale() const { return Self == nullptr; }
    };
    explicit WeakValueMap(DxilValueCache *DVC = nullptr);
    ValueMap<const Value *, ValueEntry> Map;
    Value *Get(Value *V);
    // Returns the cached value for V, or null, without computing anything.
    Value *Lookup(const Value *V) const;
    void Set(Value *Key, Value *V);
    bool Erase(Value *V);
    bool Empty() const { return Map.empty(); }
    bool Seen(Value *v);
    void SetSentinel(Value *V);
    void ResetUnknowns(SmallVectorImpl<Value *> &Evicted);
    void ResetAll();
    void dump() const;

  private:
    Value *GetSentinel(LLVMContext &Ctx);
    std::unique_ptr<PHINode> Sentinel;
    DxilValueCache *DVC = nullptr;
  };

private:
  WeakValueMap Map;
  bool (*ShouldSkipCallback)(Value *V) = nullptr;
  Function *F = nullptr;

  void MarkUnreachable(BasicBlock *BB);
  bool IsUnreachable_(BasicBlock *BB);
  bool MayBranchTo(BasicBlock *A, BasicBlock *B);
  Value *TryGetCachedValue(Value *V);
  Value *ProcessValue(Value *V, DominatorTree *DT);

  Value *ProcessAndSimplify_PHI(Instruction *I, DominatorTree *DT);
  Value *ProcessAndSimplify_Br(Instruction *I, DominatorTree *DT);
  Value *ProcessAndSimplify_Switch(Instruction *I, DominatorTree *DT);
  Value *ProcessAndSimplify_Load(Instruction *LI, DominatorTree *DT);
  Value *SimplifyAndCacheResult(Instruction *I, DominatorTree *DT);
  void ForgetTerminatorSuccessors(TerminatorInst *Term,
                                  SmallVectorImpl<Value *> &Worklist,
                                  SmallPtrSetImpl<BasicBlock *> &VisitedBlocks);
  void ForgetDependents(ArrayRef<Value *> Values);

public:
  StringRef getPassName() const override;
  DxilValueCache();
  void getAnalysisUsage(AnalysisUsage &) const override;
  bool runOnFunction(Function &F) override;
  void releaseMemory() override { ResetAll(); }
  void print(raw_ostream &OS, const Module *M = nullptr) const override;

  void dump() const;
  Value *GetValue(Value *V, DominatorTree *DT = nullptr);
  Constant *GetConstValue(Value *V, DominatorTree *DT = nullptr);
  ConstantInt *GetConstInt(Value *V, DominatorTree *DT = nullptr);
  void ResetUnknowns();
  void ResetAll() { Map.ResetAll(); }
  void ForgetValue(Value *V) { ForgetValues(V); }
  void ForgetValues(ArrayRef<Value *> Values);
  bool IsUnreachable(BasicBlock *BB, DominatorTree *DT = nullptr);
  void SetShouldSkipCallback(bool (*Callback)(Value *V)) {
    ShouldSkipCallback = Callback;
  };
};

void initializeDxilValueCachePass(class llvm::PassRegistry &);
Pass *createDxilValueCachePass();

} // namespace llvm

#endif
