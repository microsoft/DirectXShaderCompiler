// RUN: %dxc -T lib_6_6 -HV 2016 %s -verify
// RUN: %dxc -T lib_6_6 -HV 2017 %s -verify
// RUN: %dxc -T lib_6_6 -HV 2018 %s -verify
// RUN: %dxc -T lib_6_6 -HV 2021 %s -verify

// Before HLSL 202x, using-directives may name the implicit 'hlsl' namespace,
// but intrinsics remain global and are not available as namespace members.

void GlobalResourceTypes(SamplerState s, sampler alias,
                         SamplerComparisonState comparison,
                         ByteAddressBuffer input, RWByteAddressBuffer output,
                         RasterizerOrderedByteAddressBuffer rov,
                         RaytracingAccelerationStructure scene) {
  s = alias;
  alias = s;
}

float GlobalRayTypes(RayDesc ray, BuiltInTrianglePositions positions,
                     BuiltInTriangleIntersectionAttributes attributes) {
  return ray.Origin.x + ray.TMin + ray.Direction.y + ray.TMax +
         positions.p0.x + positions.p1.y + positions.p2.z +
         attributes.barycentrics.x;
}

hlsl::SamplerState qualifiedSampler; // expected-error{{no type named 'SamplerState' in namespace 'hlsl'}}
hlsl::SamplerComparisonState qualifiedComparison; // expected-error{{no type named 'SamplerComparisonState' in namespace 'hlsl'}}
hlsl::sampler qualifiedAlias; // expected-error{{no type named 'sampler' in namespace 'hlsl'}}
hlsl::ByteAddressBuffer qualifiedBuffer; // expected-error{{no type named 'ByteAddressBuffer' in namespace 'hlsl'}}
hlsl::RWByteAddressBuffer qualifiedRWBuffer; // expected-error{{no type named 'RWByteAddressBuffer' in namespace 'hlsl'}}
hlsl::RasterizerOrderedByteAddressBuffer qualifiedROV; // expected-error{{no type named 'RasterizerOrderedByteAddressBuffer' in namespace 'hlsl'}}
hlsl::RaytracingAccelerationStructure qualifiedScene; // expected-error{{no type named 'RaytracingAccelerationStructure' in namespace 'hlsl'}}
hlsl::RayDesc qualifiedRay; // expected-error{{no type named 'RayDesc' in namespace 'hlsl'}}
hlsl::BuiltInTrianglePositions qualifiedPositions; // expected-error{{no type named 'BuiltInTrianglePositions' in namespace 'hlsl'}}
hlsl::BuiltInTriangleIntersectionAttributes qualifiedAttributes; // expected-error{{no type named 'BuiltInTriangleIntersectionAttributes' in namespace 'hlsl'}}

float UsesFunctionScope(float x) {
  using namespace hlsl;
#if __HLSL_VERSION < 2021
  // expected-warning@-2{{keyword 'using' is a HLSL 2021 feature}}
#endif
  return sin(x);
}

float UsesBlockScope(float x) {
  {
    using namespace hlsl;
#if __HLSL_VERSION < 2021
    // expected-warning@-2{{keyword 'using' is a HLSL 2021 feature}}
#endif
    x = cos(x);
  }
  return sin(x);
}

namespace N {
  using namespace hlsl;
#if __HLSL_VERSION < 2021
  // expected-warning@-2{{keyword 'using' is a HLSL 2021 feature}}
#endif

  float UsesNamespaceScope(float x) {
    return sin(x) + ::cos(x);
  }
}

using namespace hlsl;
#if __HLSL_VERSION < 2021
// expected-warning@-2{{keyword 'using' is a HLSL 2021 feature}}
#endif

// Qualified lookup must fail even before a global overload is used.
float NoQualifiedIntrinsic(float x) {
  return hlsl::tan(x); // expected-error{{no member named 'tan' in namespace 'hlsl'}}
}

// Reopening the namespace must not populate it with intrinsics.
namespace hlsl {
  float UserFunction(float x) {
    return sin(x);
  }
}

[shader("compute")]
[numthreads(1,1,1)]
void main() {
  float a = sin(0.5);           // OK
  float b = ::sin(0.5);         // OK
  float c = hlsl::sin(0.5);     // expected-error{{no member named 'sin' in namespace 'hlsl'}}
  float d = ::hlsl::cos(0.5);   // expected-error{{no member named 'cos' in namespace 'hlsl'}}
  float e = hlsl::UserFunction(0.5);
}
