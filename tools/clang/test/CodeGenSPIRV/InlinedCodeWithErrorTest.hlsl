// RUN: %dxc -T ps_6_0 -E PSMain %s -spirv -verify

struct PSInput
{
        float4 color : COLOR;
};

float4 PSMain(PSInput input) : SV_TARGET
{
        return input; // expected-error{{cannot initialize return object of type 'float4' with an lvalue of type 'PSInput'}}
}