// RUN: %dxc -T as_6_5 -E main %s -spirv -verify

struct MeshPayload {
    float4 pos;
};

groupshared MeshPayload pld;

void main( // expected-error{{amplification entry point must have a valid numthreads attribute}}
        in uint tig : SV_GroupIndex)
{
}
