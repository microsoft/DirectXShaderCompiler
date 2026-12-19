// RUN: %dxc -T cs_6_0 -E main -Zi %s -spirv -verify

#include "DoesntExist.hlsl" // expected-error{{'DoesntExist.hlsl' file not found}}

void main() {}
