// RUN: %dxc -T vs_6_0 -E main %s -spirv -verify

struct S {
  float a;
  float b;
};

RWBuffer<S> MyRWBuffer; // expected-error{{elements of typed buffers and textures must be scalars or vectors}}

RasterizerOrderedBuffer<S> MyROVBuffer; // expected-error{{elements of typed buffers and textures must be scalars or vectors}}

float4 main() : A {
  return 1.0;
}

