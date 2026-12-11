// RUN: %dxc -T cs_6_3 -E main -fspv-target-env=vulkan1.2 %s -spirv -verify

void Fun() {
  RayQuery<0> RayQ = 0; // expected-error{{cannot initialize a variable of type 'RayQuery<0>' with an rvalue of type 'literal int'}}
}

struct SomeStruct {
  void DummyMethod() {};
};

[numthreads(1, 1, 1)]
void main() {
  SomeStruct Payload;
  Payload.DummyMethod();

  RayQuery<0> RayQ = {0}; // expected-error{{type mismatch}}
  Fun();
}
