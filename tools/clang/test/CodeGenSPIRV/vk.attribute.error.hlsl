// RUN: %dxc -T ps_6_0 -E main %s -spirv -verify

struct S {
    [[vk::binding(5)]] // expected-error{{'binding' attribute only applies to global variables, cbuffers, and tbuffers}}
    float4 f;
    [[vk::counter_binding(11)]] // expected-error{{'counter_binding' attribute only applies to RWStructuredBuffers, AppendStructuredBuffers, and ConsumeStructuredBuffers}}
    float4 g;
};

[[vk::counter_binding(3)]] // expected-error{{'counter_binding' attribute only applies to RWStructuredBuffers, AppendStructuredBuffers, and ConsumeStructuredBuffers}}
SamplerState mySampler;
[[vk::counter_binding(4)]] // expected-error{{'counter_binding' attribute only applies to RWStructuredBuffers, AppendStructuredBuffers, and ConsumeStructuredBuffers}}
Texture2D    myTexture;
[[vk::counter_binding(5)]] // expected-error{{'counter_binding' attribute only applies to RWStructuredBuffers, AppendStructuredBuffers, and ConsumeStructuredBuffers}}
StructuredBuffer<S> mySBuffer;

[[vk::location(5)]] // expected-error{{'location' attribute only applies to functions, parameters, and fields}}
ConsumeStructuredBuffer<S> myCSBuffer;

[[vk::location(12)]] // expected-error{{'location' attribute only applies to functions, parameters, and fields}}
cbuffer myCBuffer {
    float field;
}

[[vk::binding(10)]] // expected-error{{'binding' attribute only applies to global variables, cbuffers, and tbuffers}}
float4 main([[vk::binding(15)]] float4 a: A // expected-error{{'binding' attribute only applies to global variables, cbuffers, and tbuffers}}
           ) : SV_Target {
 return 1.0;
}

struct T {
    [[vk::push_constant]] // expected-error{{'push_constant' attribute only applies to global variables of struct type}}
    float4 f;
};

[[vk::push_constant]] // expected-error{{'push_constant' attribute only applies to global variables of struct type}}
float foo([[vk::push_constant]] int param) // expected-error{{'push_constant' attribute only applies to global variables of struct type}}
{
    return param;
}

[[vk::push_constant(5)]] // expected-error{{'push_constant' attribute takes no arguments}}
T pcs;

struct SRB_NV {
    [[vk::shader_record_nv]] // expected-error{{'shader_record_nv' attribute only applies to cbuffer or ConstantBuffer}}
    float4 f;
};

[[vk::shader_record_nv]] // expected-error{{'shader_record_nv' attribute only applies to cbuffer or ConstantBuffer}}
float foosrbnv([[vk::shader_record_nv]] int param) // expected-error{{'shader_record_nv' attribute only applies to cbuffer or ConstantBuffer}}
{
    return param;
}

[[vk::shader_record_nv(5)]] // expected-error{{'shader_record_nv' attribute takes no arguments}}
SRB_NV recordBufNV;

struct SRB_EXT {
    [[vk::shader_record_ext]] // expected-error{{'shader_record_ext' attribute only applies to cbuffer or ConstantBuffer}}
    float4 f;
};

[[vk::shader_record_ext]] // expected-error{{'shader_record_ext' attribute only applies to cbuffer or ConstantBuffer}}
float foosrbext([[vk::shader_record_ext]] int param) // expected-error{{'shader_record_ext' attribute only applies to cbuffer or ConstantBuffer}}
{
    return param;
}

[[vk::shader_record_ext(5)]] // expected-error{{'shader_record_ext' attribute takes no arguments}}
SRB_EXT recordBufEXT;
