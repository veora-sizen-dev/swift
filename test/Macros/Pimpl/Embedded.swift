// REQUIRES: swift_swift_parser
// REQUIRES: swift_feature_Embedded
// REQUIRES: OS=macosx
// REQUIRES: embedded_stdlib

// RUN: %empty-directory(%t)
// RUN: split-file %s %t

// RUN: %target-swift-frontend %t/test.swift -I %t -c -o %t/test-onone.o -enable-experimental-feature Embedded -target %target-cpu-apple-macos14 -cxx-interoperability-mode=default -wmo -plugin-path %swift-plugin-dir -strict-memory-safety -verify
// RUN: %target-swift-frontend %t/test.swift -I %t -c -o %t/test-osize.o -enable-experimental-feature Embedded -target %target-cpu-apple-macos14 -cxx-interoperability-mode=default -wmo -plugin-path %swift-plugin-dir -strict-memory-safety -verify -Osize
// RUN: %target-swift-frontend %t/test.swift -I %t -emit-ir -enable-experimental-feature Embedded -target %target-cpu-apple-macos14 -cxx-interoperability-mode=default -wmo -plugin-path %swift-plugin-dir -Osize | %FileCheck %s

// The expansion compiles in Embedded Swift for a Swift class, a Swift value
// type and a C++ foreign reference type. The traps are inline rather than
// calls, so the functions that use the properties need no frame for them.

// CHECK-LABEL: define {{.*}} @"$eSo10ControllerV4testE9initPimpl8inFlight9transfers8callback3refyAC4FlagVn_SinyycnAC3RefCSgntF"(
// CHECK-NOT:     _pimpl
// CHECK:         call void @llvm.trap()
// CHECK-NOT:     _pimpl
// CHECK:       }

// CHECK-LABEL: define {{.*}} @"$e4test9transfers2ofSiSo10ControllerV_tF"(
// CHECK-NOT:     call
// CHECK:         call void @llvm.trap()
// CHECK-NOT:     call
// CHECK:       }

// `initPimpl(copying:)`, inlined, with its double-init trap.
// CHECK-LABEL: define {{.*}} @"$e4test4copyyyAA5ValueVz_ADtF"(
// CHECK-NOT:     _pimpl
// CHECK:         call void @llvm.trap()
// CHECK-NOT:     {{_pimpl|llvm.trap}}
// CHECK:       {{^}}}
// CHECK-LABEL: define {{.*}} @"$e4test3runSiyF"(

//--- module.modulemap
module Owners {
  header "Owners.h"
  requires cplusplus
}

//--- Owners.h
#pragma once

struct __attribute__((swift_attr("import_reference")))
    __attribute__((swift_attr("retain:immortal")))
    __attribute__((swift_attr("release:immortal")))
    __attribute__((swift_attr("safe"))) Controller {
  void *swiftState = nullptr;
};

Controller *makeController();

//--- test.swift
import Owners

struct Flag: ~Copyable {
  var value = false
}

final class Ref {}

@safe final class SwiftOwner {
  var pImpl: UnsafeMutableRawPointer?
}

@Pimpl(copyable: true)
extension SwiftOwner {
  var count: Int = 0
  var name: StaticString = ""
  weak var delegate: Ref?
}

@safe public struct Value {
  var storage: UnsafeMutableRawPointer?
}

@Pimpl("storage", valueType: true, copyable: true)
extension Value {
  var count: Int = 0
}

@Pimpl("swiftState")
extension Controller {
  var inFlight: Flag = Flag()
  var transfers: Int = 0
  var callback: () -> Void = {}
  var ref: Ref?
}

public func transfers(of controller: Controller) -> Int {
  controller.transfers
}

public func copy(_ value: inout Value, _ other: Value) {
  value.initPimpl(copying: other)
}

public func run() -> Int {
  let owner = SwiftOwner()
  owner.initPimpl(name: "owner")
  owner.count += 1
  let copy = SwiftOwner()
  copy.initPimpl(copying: owner)
  copy.deinitPimpl()
  owner.deinitPimpl()

  var value = Value()
  value.initPimpl(count: 2)
  var otherValue = Value()
  otherValue.initPimpl(copying: value)
  otherValue.deinitPimpl()
  value.deinitPimpl()

  let controller = makeController()!
  controller.initPimpl()
  controller.inFlight.value = true
  controller.transfers += 1
  controller.callback()
  controller.ref = Ref()
  let result = controller.transfers
  controller.deinitPimpl()
  return result
}
