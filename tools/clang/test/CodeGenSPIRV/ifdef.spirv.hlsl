// RUN: %dxc -T ps_6_0 -E main %s -spirv -verify

#ifndef __spirv__
[[vk::constant_id(1)]] const float foo = 0.3;
#endif

#ifdef __spirv__
[[vk::constant_id(1)]] const float bar = 0.3;
#endif

float4 main(float4 color : COLOR) : SV_TARGET
{
    color.x = foo; // expected-error{{use of undeclared identifier 'foo'}} expected-error{{expected expression}}

#ifdef __spirv__
    color.y = bar;
    color.z = zoo; // expected-error{{use of undeclared identifier 'zoo'}}
#endif
    return color;
}
