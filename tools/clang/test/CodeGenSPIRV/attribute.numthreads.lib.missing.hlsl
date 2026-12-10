// RUN: %dxc -T lib_6_4 -E main %s -spirv -verify

[shader("compute")]
[numthreads(16, 16, 1)]
void entryHistogram(uint3 id: SV_DispatchThreadID, uint idx: SV_GroupIndex)
{
}

[shader("compute")]
void entryAverage(uint3 id: SV_DispatchThreadID, uint idx: SV_GroupIndex) // expected-error{{compute entry point must have a valid numthreads attribute}}
{
}
