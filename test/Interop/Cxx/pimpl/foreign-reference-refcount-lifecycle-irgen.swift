// RUN: %empty-directory(%t)
// RUN: split-file %s %t
// RUN: %target-swift-frontend -emit-ir -Osize %t/owners.swift -module-name PimplForeignReference \
// RUN:   -cxx-interoperability-mode=default -I %S/Inputs -plugin-path %swift-plugin-dir \
// RUN:   -target %target-swift-5.8-abi-triple | %FileCheck %s
// RUN: %target-swift-frontend -emit-ir -Onone %t/owners.swift -module-name PimplForeignReference \
// RUN:   -cxx-interoperability-mode=default -I %S/Inputs -plugin-path %swift-plugin-dir \
// RUN:   -target %target-swift-5.8-abi-triple | %FileCheck %s

// REQUIRES: swift_swift_parser

// The lifecycle methods of a shared reference type shouldn't retain the
// owner. Today callers retain and release it around the call, because foreign
// reference parameters, `self` included, are passed +0 unowned rather than
// guaranteed (rdar://191135319).
// XFAIL: *

//--- owners.swift
import PimplOwners

@Pimpl("swiftStorage", copyable: true)
extension SharedOwner {
  var count: Int = 0
  var requiredItem: Item = Item.create(0)
}

// CHECK-LABEL: define {{.*}} @"$s21PimplForeignReference5setupyySo11SharedOwnerVF"(
// CHECK-NOT:     {{retain|release}}SharedOwner
// CHECK:       {{^}}}
@inline(never) public func setup(_ owner: SharedOwner) {
  owner.initPimpl()
}

// CHECK-LABEL: define {{.*}} @"$s21PimplForeignReference4copyyySo11SharedOwnerV_ADtF"(
// CHECK-NOT:     {{retain|release}}SharedOwner
// CHECK:       {{^}}}
@inline(never) public func copy(_ owner: SharedOwner, _ other: SharedOwner) {
  owner.initPimpl(copying: other)
}

// CHECK-LABEL: define {{.*}} @"$s21PimplForeignReference8teardownyySo11SharedOwnerVF"(
// CHECK-NOT:     {{retain|release}}SharedOwner
// CHECK:       {{^}}}
@inline(never) public func teardown(_ owner: SharedOwner) {
  owner.deinitPimpl()
}
