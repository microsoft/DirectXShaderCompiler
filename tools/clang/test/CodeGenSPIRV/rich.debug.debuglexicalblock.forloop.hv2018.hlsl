// RUN: %dxc -T ps_6_0 -E main -HV 2018 -fspv-debug=rich -fcgl %s -spirv | FileCheck %s

// Before HLSL 2021, a variable declared in a for loop header belongs to the
// enclosing scope and remains visible after the loop, so the loop header must
// not get its own lexical block.

// CHECK:      [[debugSet:%[0-9]+]] = OpExtInstImport "OpenCL.DebugInfo.100"
// CHECK:   [[debugSource:%[0-9]+]] = OpExtInst %void [[debugSet]] DebugSource
// CHECK:          [[main:%[0-9]+]] = OpExtInst %void [[debugSet]] DebugFunction
// CHECK: [[mainFnLexBlock:%[0-9]+]] = OpExtInst %void [[debugSet]] DebugLexicalBlock [[debugSource]] 18 1 [[main]]
// CHECK-NOT:                         DebugLexicalBlock [[debugSource]] 20 3 {{%}}
// CHECK: [[forLoopLexBlock:%[0-9]+]] = OpExtInst %void [[debugSet]] DebugLexicalBlock [[debugSource]] 20 31 [[mainFnLexBlock]]
// CHECK-NOT:                         DebugLexicalBlock [[debugSource]] 20 3 {{%}}
// CHECK: {{%[0-9]+}} = OpExtInst %void [[debugSet]] DebugLocalVariable {{%[0-9]+}} {{%[0-9]+}} [[debugSource]] 21 11 [[forLoopLexBlock]] FlagIsLocal
// CHECK: {{%[0-9]+}} = OpExtInst %void [[debugSet]] DebugLocalVariable {{%[0-9]+}} {{%[0-9]+}} [[debugSource]] 20 12 [[mainFnLexBlock]] FlagIsLocal

float4 main(float4 color : COLOR) : SV_TARGET
{
  float c = 0;
  for (int i = 0; i < 4; ++i) {
    float a = i;
    c += a;
  }
  return color + c + i;
}
