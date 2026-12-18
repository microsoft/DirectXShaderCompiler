// RUN: %dxc -T lib_6_3 -HV 202x -verify %s

constexpr int values[2] = {1, 2};
static_assert(values[0] == 1 && values[1] == 2, "constexpr array initializer");

// Flattened initializers remain unsupported in constant evaluation.
constexpr int nested[2][2] = {{1, 2}, {3, 4}}; // expected-error {{constexpr variable 'nested' must be initialized by a constant expression}}
constexpr int flattened[2] = {int2(1, 2)}; // expected-error {{constexpr variable 'flattened' must be initialized by a constant expression}}

[shader("compute")]
[numthreads(1, 1, 1)]
void main() {
  constexpr int localValues[2] = {5, 6};
  static_assert(localValues[1] == 6, "local constexpr array");
}
