// RUN: %dxc -T lib_6_8 -HV 2016 -verify %s
// RUN: %dxc -T lib_6_8 -HV 2017 -verify %s
// RUN: %dxc -T lib_6_8 -HV 2018 -verify %s
// RUN: %dxc -T lib_6_8 -HV 2021 -verify %s
// RUN: %dxc -T lib_6_8 -HV 202x -verify %s

#if __HLSL_VERSION > 2021
#define NS hlsl::
#else
#define NS
#endif

struct Data { float value; };

// Exercise resource templates in their language-version-specific namespace.
namespace qualified {
NS ConstantBuffer<Data> constants;
NS TextureBuffer<Data> textureBuffer;
NS Buffer<float4> buffer;
NS Texture1D<float4> t1;
NS Texture1DArray<float4> t1a;
NS Texture2D<float4> t2;
NS Texture2DArray<float4> t2a;
NS Texture3D<float4> t3;
NS TextureCube<float4> tc;
NS TextureCubeArray<float4> tca;
NS Texture2DMS<float4, 4> tms;
NS Texture2DMSArray<float4, 4> tmsa;
NS RWBuffer<uint> rwBuffer;
NS RWTexture1D<float4> rw1;
NS RWTexture1DArray<float4> rw1a;
NS RWTexture2D<float4> rw2;
NS RWTexture2DArray<float4> rw2a;
NS RWTexture3D<float4> rw3;
NS RWTexture2DMS<float4, 4> rwms;
NS RWTexture2DMSArray<float4, 4> rwmsa;
NS StructuredBuffer<float4> structured;
NS RWStructuredBuffer<float4> rwStructured;
NS AppendStructuredBuffer<float4> append;
NS ConsumeStructuredBuffer<float4> consume;
NS RasterizerOrderedBuffer<uint> rovBuffer;
NS RasterizerOrderedStructuredBuffer<float4> rovStructured;
NS RasterizerOrderedTexture1D<float4> rov1;
NS RasterizerOrderedTexture1DArray<float4> rov1a;
NS RasterizerOrderedTexture2D<float4> rov2;
NS RasterizerOrderedTexture2DArray<float4> rov2a;
NS RasterizerOrderedTexture3D<float4> rov3;

struct Vertex { float4 position : SV_Position; };
void Streams(inout NS PointStream<Vertex> points,
             inout NS LineStream<Vertex> lines,
             inout NS TriangleStream<Vertex> triangles) {}
void Patches(NS InputPatch<Vertex, 3> input,
             NS OutputPatch<Vertex, 4> output) {
  Vertex a = input[2];
  Vertex b = output[3];
}

float ReadBufferViews() {
  return constants.value + textureBuffer.value;
}

// Default element types and sample counts survive the namespace move.
NS Buffer defaultBuffer;
NS Texture1D default1;
NS Texture1DArray default1a;
NS Texture2D default2;
NS Texture2DArray default2a;
NS Texture3D default3;
NS TextureCube defaultCube;
NS TextureCubeArray defaultCubeArray;
NS Texture2DMS<float4> defaultSamples;
NS RWTexture2DMS<float4> defaultRWSamples;
NS FeedbackTexture2D<SAMPLER_FEEDBACK_MIN_MIP> feedback;
NS RayQuery<RAY_FLAG_NONE> query;
}

#if __HLSL_VERSION > 2021
Texture2D<float4> missingImport; // expected-error{{unknown type name 'Texture2D'}} expected-error{{expected unqualified-id}}
::RWBuffer<uint> missingGlobal; // expected-error{{no type named 'RWBuffer' in the global namespace}} expected-error{{expected unqualified-id}}
StructuredBuffer<float> missingStructured; // expected-error{{unknown type name 'StructuredBuffer'}} expected-error{{expected unqualified-id}}
ConstantBuffer<Data> missingConstants; // expected-error{{unknown type name 'ConstantBuffer'}} expected-error{{expected unqualified-id}}
TextureBuffer<Data> missingTextureBuffer; // expected-error{{unknown type name 'TextureBuffer'}} expected-error{{expected unqualified-id}}
::ConstantBuffer<Data> missingGlobalConstants; // expected-error{{no type named 'ConstantBuffer' in the global namespace}} expected-error{{expected unqualified-id}}
::TextureBuffer<Data> missingGlobalTextureBuffer; // expected-error{{no type named 'TextureBuffer' in the global namespace}} expected-error{{expected unqualified-id}}
RayQuery<RAY_FLAG_NONE> missingQuery; // expected-error{{unknown type name 'RayQuery'}} expected-error{{expected unqualified-id}}
::RayQuery<RAY_FLAG_NONE> missingGlobalQuery; // expected-error{{no type named 'RayQuery' in the global namespace}} expected-error{{expected unqualified-id}}
void MissingStream(inout PointStream<float4> stream) {} // expected-error{{unknown type name 'PointStream'}} expected-error{{expected ')'}} expected-note{{to match this '('}}
void MissingPatch(InputPatch<float4, 3> patch) {} // expected-error{{unknown type name 'InputPatch'}} expected-error{{expected ')'}} expected-note{{to match this '('}}

namespace imported {
using hlsl::Texture2D;
using hlsl::RWBuffer;
using hlsl::StructuredBuffer;
using hlsl::InputPatch;
using hlsl::ConstantBuffer;
using hlsl::TextureBuffer;
using hlsl::RayQuery;
RayQuery<RAY_FLAG_NONE> query;
ConstantBuffer<Data> constants;
TextureBuffer<Data> textureBuffer;
Texture2D texture;
RWBuffer<uint> output;
template <typename T> struct Holder { StructuredBuffer<T> buffer; };
Holder<float> holder;
void Patch(InputPatch<qualified::Vertex, 3> patch) {}
}

namespace directive {
using namespace hlsl;
RayQuery<RAY_FLAG_NONE> query;
TextureCube cube;
RWTexture2DMS<float4, 4> multisampled;
ConstantBuffer<Data> constants;
TextureBuffer<Data> textureBuffer;
}

void LocalUsing() {
  using hlsl::Texture2D;
  Texture2D<float> texture;
  using hlsl::RayQuery;
  RayQuery<RAY_FLAG_FORCE_OPAQUE, 0> query = RayQuery<RAY_FLAG_FORCE_OPAQUE>();
}

namespace outer {
namespace hlsl {}
void Nested(hlsl::Buffer<float> b) {} // expected-error{{no template named 'Buffer' in namespace 'outer::hlsl'}}
void Global(::hlsl::Buffer<float> b) {}
void GlobalBufferViews(::hlsl::ConstantBuffer<Data> constants,
                       ::hlsl::TextureBuffer<Data> textureBuffer) {}
void NestedQuery(hlsl::RayQuery<RAY_FLAG_NONE> query) {} // expected-error{{no template named 'RayQuery' in namespace 'outer::hlsl'}}
void GlobalQuery(::hlsl::RayQuery<RAY_FLAG_NONE> query) {}
}
#else
hlsl::ConstantBuffer<Data> noQualifiedConstants; // expected-error{{no template named 'ConstantBuffer' in namespace 'hlsl'}}
hlsl::TextureBuffer<Data> noQualifiedTextureBuffer; // expected-error{{no template named 'TextureBuffer' in namespace 'hlsl'}}
hlsl::Texture2D<float> noQualifiedTexture; // expected-error{{no template named 'Texture2D' in namespace 'hlsl'}}
hlsl::RWBuffer<uint> noQualifiedBuffer; // expected-error{{no template named 'RWBuffer' in namespace 'hlsl'}}
hlsl::StructuredBuffer<float> noQualifiedStructured; // expected-error{{no template named 'StructuredBuffer' in namespace 'hlsl'}}
hlsl::RayQuery<RAY_FLAG_NONE> query; // expected-error{{no template named 'RayQuery' in namespace 'hlsl'}}
void NoQualifiedStream(inout hlsl::PointStream<float4> stream) {} // expected-error{{no template named 'PointStream' in namespace 'hlsl'}}
void NoQualifiedPatch(hlsl::InputPatch<float4, 3> patch) {} // expected-error{{no template named 'InputPatch' in namespace 'hlsl'}}
#endif

// These specialized builders and numeric templates remain global.
vector<float, 4> v;
matrix<float, 2, 3> m;
