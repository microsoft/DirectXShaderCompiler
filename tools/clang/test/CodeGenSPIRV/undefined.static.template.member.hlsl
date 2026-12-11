// RUN: not %dxc -T ps_6_7 -E main -fcgl %s -spirv 2>&1 | FileCheck %s
// RUN: %dxc -T ps_6_7 -E main %s -spirv -verify

template<uint32_t N, typename T=double>
struct GaussLegendreValues 
{
    const static T wi[N]; // expected-warning{{variable 'GaussLegendreValues<2, double>::wi' has internal linkage but is not defined}}
};

static int test_value = 1567;

float main() : SV_Target
{
    return float(GaussLegendreValues<2>::wi[test_value]); // expected-note{{used here}}
}

// CHECK: fatal error: found unregistered decl
// CHECK-NEXT: const static T wi[N];
