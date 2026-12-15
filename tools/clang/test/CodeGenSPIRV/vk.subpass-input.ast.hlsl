// RUN: %dxc -T ps_6_0 -HV 2016 -spirv -ast-dump-implicit %s | FileCheck %s --check-prefix=LEGACY
// RUN: %dxc -T ps_6_0 -HV 2017 -spirv -ast-dump-implicit %s | FileCheck %s --check-prefix=LEGACY
// RUN: %dxc -T ps_6_0 -HV 2018 -spirv -ast-dump-implicit %s | FileCheck %s --check-prefix=LEGACY
// RUN: %dxc -T ps_6_0 -HV 2021 -spirv -ast-dump-implicit %s | FileCheck %s --check-prefix=LEGACY
// RUN: %dxc -T ps_6_0 -HV 202x -spirv -ast-dump-implicit %s | FileCheck %s --check-prefix=MODERN

// LEGACY: NamespaceDecl {{.*}} vk
// LEGACY: UsingDecl {{.*}} implicit ::SubpassInput
// LEGACY-NEXT: {{.*}}UsingShadowDecl {{.*}} implicit ClassTemplate {{.*}} 'SubpassInput'
// LEGACY: UsingDecl {{.*}} implicit ::SubpassInputMS
// LEGACY-NEXT: {{.*}}UsingShadowDecl {{.*}} implicit ClassTemplate {{.*}} 'SubpassInputMS'

// MODERN: NamespaceDecl {{.*}} vk
// MODERN: ClassTemplateDecl {{.*}} SubpassInput
// MODERN: ClassTemplateDecl {{.*}} SubpassInputMS

void main() {}
