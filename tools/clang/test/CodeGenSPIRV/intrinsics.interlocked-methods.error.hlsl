// RUN: %dxc -T cs_6_0 -E main %s -spirv -verify

groupshared float MyFloat;
RWBuffer<float> MyBuffer;

typedef int MyIntegerType;
RWStructuredBuffer<MyIntegerType> MySBuffer;

[numthreads(1, 1, 1)]
void main()
{
  InterlockedAdd(MyFloat, 1); // expected-error{{no matching function for call to 'InterlockedAdd'}}
  // expected-note@-1{{no known conversion from '__attribute__((address_space(3))) float' to 'unsigned long long &' for 1st argument}}
  // expected-note@-2{{no known conversion from '__attribute__((address_space(3))) float' to 'int &' for 1st argument}}
  InterlockedCompareStore(MyBuffer[0], MySBuffer[0], MySBuffer[1]); // expected-error{{no matching function for call to 'InterlockedCompareStore'}}
  // expected-note@-1{{no known conversion from 'float' to 'unsigned long long &' for 1st argument}}
  // expected-note@-2{{no known conversion from 'float' to 'int &' for 1st argument}}
  InterlockedXor(MySBuffer[2], 5);
}
