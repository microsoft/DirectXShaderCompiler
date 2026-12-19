// RUN: %dxc -T ps_6_0 -E main %s -spirv -verify

float4 main(float4 color : COLOR, float vface : VFACE) : SV_TARGET // expected-warning{{Ignoring unsupported 'VFACE' in the target attribute string}}
{
  return (vface > 0) ? color : (color*2);
}
