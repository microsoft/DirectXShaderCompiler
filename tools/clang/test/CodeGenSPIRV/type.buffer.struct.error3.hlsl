// RUN: %dxc -T ps_6_0 -E main %s -spirv -verify

struct B {
    float2 b;
};

struct S {
    float2 a;
    B      b;
};

Buffer<S> MyBuffer; // expected-error{{elements of typed buffers and textures must be scalars or vectors}}

float4 main(): SV_Target {
    return MyBuffer[0].a.x;
}
