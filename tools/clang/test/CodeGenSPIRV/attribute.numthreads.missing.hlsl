// RUN: %dxc -T cs_6_0 -E main %s -spirv -verify

// expected-error@+1{{compute entry point must have a valid numthreads attribute}}
void main() {}
