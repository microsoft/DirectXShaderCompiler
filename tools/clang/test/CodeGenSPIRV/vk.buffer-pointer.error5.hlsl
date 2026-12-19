// RUN: %dxc -spirv -E main -T cs_6_7 %s -verify

struct Content {
  int a;
};

typedef vk::BufferPointer<Content> BufferContent;
typedef vk::BufferPointer<BufferContent> BufferBuffer;

//[[vk::push_constant]]
//BufferContent buffer;

RWStructuredBuffer<BufferBuffer> rwbuf;

// Wrong type in the parameter.
void foo(BufferContent bc) { // expected-note{{candidate function not viable: no known conversion from 'BufferPointer<vk::BufferPointer<Content, 0>, 0>' to 'BufferPointer<Content, 0>' for 1st argument}}
  bc.Get().a = 1;
}

[numthreads(1, 1, 1)]
void main() {
  foo(rwbuf[0]); // expected-error{{no matching function for call to 'foo'}}
}

