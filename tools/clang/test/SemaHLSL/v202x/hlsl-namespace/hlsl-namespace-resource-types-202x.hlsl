// RUN: %dxc -T lib_6_6 -HV 202x -verify %s

// Resource types require qualification or an explicit using-declaration or
// using-directive; neither unqualified nor global-qualified lookup finds them.
SamplerState unqualifiedSampler; // expected-error{{unknown type name 'SamplerState'}}
SamplerComparisonState unqualifiedComparison; // expected-error{{unknown type name 'SamplerComparisonState'}}
sampler unqualifiedAlias; // expected-error{{unknown type name 'sampler'}}
ByteAddressBuffer unqualifiedBuffer; // expected-error{{unknown type name 'ByteAddressBuffer'}}
RWByteAddressBuffer unqualifiedRWBuffer; // expected-error{{unknown type name 'RWByteAddressBuffer'}}
RasterizerOrderedByteAddressBuffer unqualifiedROV; // expected-error{{unknown type name 'RasterizerOrderedByteAddressBuffer'}}
RaytracingAccelerationStructure unqualifiedScene; // expected-error{{unknown type name 'RaytracingAccelerationStructure'}}
RayDesc unqualifiedRay; // expected-error{{unknown type name 'RayDesc'}}
BuiltInTrianglePositions unqualifiedPositions; // expected-error{{unknown type name 'BuiltInTrianglePositions'}}
BuiltInTriangleIntersectionAttributes unqualifiedAttributes; // expected-error{{unknown type name 'BuiltInTriangleIntersectionAttributes'}}

::SamplerState globalSampler; // expected-error{{no type named 'SamplerState' in the global namespace}}
::SamplerComparisonState globalComparison; // expected-error{{no type named 'SamplerComparisonState' in the global namespace}}
::sampler globalAlias; // expected-error{{no type named 'sampler' in the global namespace}}
::ByteAddressBuffer globalBuffer; // expected-error{{no type named 'ByteAddressBuffer' in the global namespace}}
::RWByteAddressBuffer globalRWBuffer; // expected-error{{no type named 'RWByteAddressBuffer' in the global namespace}}
::RasterizerOrderedByteAddressBuffer globalROV; // expected-error{{no type named 'RasterizerOrderedByteAddressBuffer' in the global namespace}}
::RaytracingAccelerationStructure globalScene; // expected-error{{no type named 'RaytracingAccelerationStructure' in the global namespace}}
::RayDesc globalRay; // expected-error{{no type named 'RayDesc' in the global namespace}}
::BuiltInTrianglePositions globalPositions; // expected-error{{no type named 'BuiltInTrianglePositions' in the global namespace}}
::BuiltInTriangleIntersectionAttributes globalAttributes; // expected-error{{no type named 'BuiltInTriangleIntersectionAttributes' in the global namespace}}

void Qualified(hlsl::SamplerState s, hlsl::sampler alias,
               hlsl::SamplerComparisonState comparison,
               hlsl::ByteAddressBuffer input,
               hlsl::RWByteAddressBuffer output,
               hlsl::RasterizerOrderedByteAddressBuffer rov,
               hlsl::RaytracingAccelerationStructure scene) {
  s = alias;
  alias = s;
}

float QualifiedRayTypes(hlsl::RayDesc ray,
                        hlsl::BuiltInTrianglePositions positions,
                        hlsl::BuiltInTriangleIntersectionAttributes attributes) {
  return ray.Origin.x + ray.TMin + ray.Direction.y + ray.TMax +
         positions.p0.x + positions.p1.y + positions.p2.z +
         attributes.barycentrics.x;
}

namespace imported {
using hlsl::SamplerState;
using hlsl::SamplerComparisonState;
using hlsl::sampler;
using hlsl::ByteAddressBuffer;
using hlsl::RWByteAddressBuffer;
using hlsl::RasterizerOrderedByteAddressBuffer;
using hlsl::RaytracingAccelerationStructure;
using hlsl::RayDesc;
using hlsl::BuiltInTrianglePositions;
using hlsl::BuiltInTriangleIntersectionAttributes;

void UsingRayDeclarations(RayDesc ray, BuiltInTrianglePositions positions,
                          BuiltInTriangleIntersectionAttributes attributes) {}

void UsingDeclarations(SamplerState s, sampler alias,
                       SamplerComparisonState comparison,
                       ByteAddressBuffer input, RWByteAddressBuffer output,
                       RasterizerOrderedByteAddressBuffer rov,
                       RaytracingAccelerationStructure scene) {}
}

namespace directive {
using namespace hlsl;
void UsingRayDirective(RayDesc ray, BuiltInTrianglePositions positions,
                       BuiltInTriangleIntersectionAttributes attributes) {}
void UsingDirective(SamplerState s, sampler alias,
                    SamplerComparisonState comparison,
                    ByteAddressBuffer input, RWByteAddressBuffer output,
                    RasterizerOrderedByteAddressBuffer rov,
                    RaytracingAccelerationStructure scene) {}
}

void FunctionScope() {
  using namespace hlsl;
  SamplerState s;
  sampler alias;
  SamplerComparisonState comparison;
  ByteAddressBuffer input;
  RWByteAddressBuffer output;
  RasterizerOrderedByteAddressBuffer rov;
  RaytracingAccelerationStructure scene;
  RayDesc ray;
  BuiltInTrianglePositions positions;
  BuiltInTriangleIntersectionAttributes attributes;
}

ByteAddressBuffer noLeakedUsing; // expected-error{{unknown type name 'ByteAddressBuffer'}}

namespace outer {
namespace hlsl {}
void Nested(hlsl::SamplerState s) {} // expected-error{{no type named 'SamplerState' in namespace 'outer::hlsl'}}
void GlobalNamespace(::hlsl::SamplerState s) {}
void NestedRay(hlsl::RayDesc ray) {} // expected-error{{no type named 'RayDesc' in namespace 'outer::hlsl'}}
void NestedPositions(hlsl::BuiltInTrianglePositions positions) {} // expected-error{{no type named 'BuiltInTrianglePositions' in namespace 'outer::hlsl'}}
void NestedAttributes(hlsl::BuiltInTriangleIntersectionAttributes attributes) {} // expected-error{{no type named 'BuiltInTriangleIntersectionAttributes' in namespace 'outer::hlsl'}}
void GlobalRayTypes(::hlsl::RayDesc ray,
                    ::hlsl::BuiltInTrianglePositions positions,
                    ::hlsl::BuiltInTriangleIntersectionAttributes attributes) {}
}

// The old global names are available for user declarations.
struct SamplerState { float value; };
struct ByteAddressBuffer { uint value; };
float UserTypes(SamplerState s, ByteAddressBuffer b) {
  return s.value + b.value;
}
