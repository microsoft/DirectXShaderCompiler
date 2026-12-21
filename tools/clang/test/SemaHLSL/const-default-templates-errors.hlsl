// RUN: %dxc -T ps_6_0 -HV 2021 -verify %s
// RUN: %dxc -T ps_6_0 -HV 202x -verify %s

// Invalid template types must be diagnosed without attempting to classify
// dependent fields left behind by failed instantiation.
template <typename T> struct Invalid {
  typename T::type v; // expected-error {{type 'int' cannot be used prior to '::' because it has no members}}
};
Invalid<int> g_invalid; // expected-note {{in instantiation of template class 'Invalid<int>' requested here}}

template <typename T> using Identity = T;
Identity<void> g_void; // expected-error {{variable has incomplete type 'Identity<void>' (aka 'void')}}

float4 main() : SV_Target { return 0; }
