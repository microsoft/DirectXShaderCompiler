// RUN: %dxc -T lib_6_3 -HV 202x -verify %s
// RUN: %dxc -T lib_6_3 -HV 202x -DFAIL -verify %s

template<int N>
void checkLocal() {
  constexpr float value = (float)N;
  static_assert(value == 1.0f, "local constexpr template value");
#ifdef FAIL
  // expected-error@-2 {{static_assert failed "local constexpr template value"}}
#endif
}

template<int N>
constexpr float globalValue = (float)N; // expected-warning {{variable templates are a C++14 extension}}

template<int N>
constexpr int globalSize = N; // expected-warning {{variable templates are a C++14 extension}}

static_assert(globalValue<1> == 1.0f, "global constexpr variable template");
int sizedByTemplate[globalSize<2>];

#ifdef FAIL
static_assert(globalValue<2> == 1.0f, "global constexpr template value"); // expected-error {{static_assert failed "global constexpr template value"}}
#endif

[shader("compute")]
[numthreads(1, 1, 1)]
void main() {
  checkLocal<1>();
#ifdef FAIL
  checkLocal<2>(); // expected-note {{in instantiation of function template specialization 'checkLocal<2>' requested here}}
#endif
}
