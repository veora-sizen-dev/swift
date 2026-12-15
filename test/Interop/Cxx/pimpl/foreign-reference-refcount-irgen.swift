// RUN: %empty-directory(%t)
// RUN: split-file %s %t
// RUN: %target-swift-frontend -emit-ir -Osize %t/owners.swift -module-name PimplForeignReference \
// RUN:   -cxx-interoperability-mode=default -I %S/Inputs -plugin-path %swift-plugin-dir \
// RUN:   -target %target-swift-5.8-abi-triple | %FileCheck %s

// REQUIRES: swift_swift_parser

// Reading a shared reference out of a property retains neither the field nor
// the owner, even at -Osize, and `deinitPimpl()` doesn't retain the owner.
// Optional chaining, which keeps the `_read` coroutine out of line, isn't
// checked.

//--- owners.swift
import PimplOwners

final class SwiftObject {
  var value = 0
}

@inline(never) func takeObject(_ object: SwiftObject) { object.value += 1 }

@Pimpl("swiftStorage")
extension SharedOwner {
  var item: Item?
  var requiredItem: Item = Item.create(0)
  var object: SwiftObject?
}

// `deinitPimpl()`, which the IR has first.
// CHECK-LABEL: define {{.*}} @"$sSo11SharedOwnerV21PimplForeignReferenceE06deinitC0yyF"(
// CHECK-NOT:     SharedOwner
// CHECK:         @"$sSo11SharedOwnerV21PimplForeignReferenceE07destroyC0yySvSgFZ"
// CHECK-NOT:     SharedOwner
// CHECK:       {{^}}}

// CHECK-LABEL: define {{.*}} @"$s21PimplForeignReference12bindOptionalyySo11SharedOwnerVF"(
// CHECK-NOT:     {{retain|release}}
// CHECK:         @{{_ZNK4Item4pokeEv|"\?poke@Item@@QEBAXXZ"}}
// CHECK-NOT:     {{retain|release}}
// CHECK:       {{^}}}
@inline(never) public func bindOptional(_ owner: SharedOwner) {
  if let item = owner.item { item.poke() }
}

// CHECK-LABEL: define {{.*}} @"$s21PimplForeignReference10callMethodyySo11SharedOwnerVF"(
// CHECK-NOT:     {{retain|release}}
// CHECK:         @{{_ZNK4Item4pokeEv|"\?poke@Item@@QEBAXXZ"}}
// CHECK-NOT:     {{retain|release}}
// CHECK:       {{^}}}
@inline(never) public func callMethod(_ owner: SharedOwner) {
  owner.requiredItem.poke()
}

// CHECK-LABEL: define {{.*}} @"$s21PimplForeignReference9passFieldyySo11SharedOwnerVF"(
// CHECK-NOT:     {{retain|release}}
// CHECK:         @{{_Z8takeItemP4Item|"\?takeItem@@YAXPEAUItem@@@Z"}}
// CHECK-NOT:     {{retain|release}}
// CHECK:       {{^}}}
@inline(never) public func passField(_ owner: SharedOwner) {
  takeItem(owner.requiredItem)
}

// CHECK-LABEL: define {{.*}} @"$s21PimplForeignReference9readValueys5Int32VSo11SharedOwnerVF"(
// CHECK-NOT:     {{retain|release}}
// CHECK:         load i32
// CHECK-NOT:     {{retain|release}}
// CHECK:       {{^}}}
@inline(never) public func readValue(_ owner: SharedOwner) -> Int32 {
  owner.requiredItem.value
}

// CHECK-LABEL: define {{.*}} @"$s21PimplForeignReference15passSwiftObjectyySo11SharedOwnerVF"(
// CHECK-NOT:     {{retain|release}}
// CHECK:         @"$s21PimplForeignReference10takeObjectyyAA05SwiftE0CF"
// CHECK-NOT:     {{retain|release}}
// CHECK:       {{^}}}
@inline(never) public func passSwiftObject(_ owner: SharedOwner) {
  if let object = owner.object { takeObject(object) }
}

// CHECK-LABEL: define {{.*}} @"$s21PimplForeignReference8teardownyySo11SharedOwnerVF"(
// CHECK-NOT:     SharedOwner
// CHECK:         @"$sSo11SharedOwnerV21PimplForeignReferenceE06deinitC0yyF"
// CHECK-NOT:     SharedOwner
// CHECK:       {{^}}}
@inline(never) public func teardown(_ owner: SharedOwner) {
  owner.deinitPimpl()
}
