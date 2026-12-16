// RUN: %dxc -T ps_6_10 -E main -M %s | FileCheck %s
// RUN: %dxc -T ps_6_10 -E main -verify %s
// RUN: %dxc -T ps_6_10 -E main -HV 2021 -verify %s
// RUN: %dxc -T ps_6_10 -E main -HV 202x -verify %s

// Verify that nested embedded HLSL headers (those under subdirectories of
// tools/clang/lib/Headers/hlsl) are also resolvable through the angled-
// #include path without any -I argument pointing at the hlsl/ directory.

// expected-no-diagnostics

#include <dx/linalg.h>

#if __HLSL_VERSION > 2021
using namespace hlsl;
#endif

float4 main() : SV_Target { return 0; }

// CHECK: <built-in:hlsl>/dx/linalg.h

