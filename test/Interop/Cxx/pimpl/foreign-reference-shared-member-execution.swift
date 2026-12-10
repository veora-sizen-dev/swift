// RUN: %empty-directory(%t)
// RUN: split-file %s %t
// RUN: %target-interop-build-clangxx -c %S/Inputs/pimpl-shared-member.cpp -I %S/Inputs -o %t/pimpl-shared-member.o
// RUN: %target-interop-build-swift -target %target-swift-5.8-abi-triple \
// RUN:   -enable-experimental-feature CxxImplementation \
// RUN:   -plugin-path %swift-plugin-dir -module-name PimplNode -I %S/Inputs \
// RUN:   %t/node.swift %t/main.swift -Xlinker %t/pimpl-shared-member.o -o %t/a.out
// RUN: %target-codesign %t/a.out
// RUN: %target-run %t/a.out | %FileCheck %s
// RUN: %target-interop-build-swift -target %target-swift-5.8-abi-triple -O \
// RUN:   -enable-experimental-feature CxxImplementation \
// RUN:   -plugin-path %swift-plugin-dir -module-name PimplNode -I %S/Inputs \
// RUN:   %t/node.swift %t/main.swift -Xlinker %t/pimpl-shared-member.o -o %t/a-opt.out
// RUN: %target-codesign %t/a-opt.out
// RUN: %target-run %t/a-opt.out | %FileCheck %s

// REQUIRES: executable_test
// REQUIRES: stdlib_5_8_runtime
// REQUIRES: swift_swift_parser
// REQUIRES: swift_feature_CxxImplementation

// A shared reference whose destructor calls `deinitPimpl()` through an
// `@cxx @implementation` member. The member retains and releases `self` at
// refcount zero, which deletes the object again, recursively. It also calls
// an opaque C++ function, so that -O keeps the pair. Not specific to `@Pimpl`
// (rdar://191238075).
// XFAIL: *

//--- node.swift
import PimplSharedMember

@Pimpl("swiftStorage")
extension Node {
  var id: Int32 = 0
  var children: [Int] = []
}

extension Node {
  @cxx @implementation
  public func initStorage(_ id: CInt) { initPimpl(id: id) }

  @cxx @implementation
  public func destroyStorage() {
    noteDestroyed()
    deinitPimpl()
  }
}

//--- main.swift
import PimplSharedMember

do {
  let node = Node.create(1)
  node.children.append(5)
  let alias = node
  alias.id += 1
  shareInCxx(node, 3)
  print("id \(node.id), children \(node.children), storage \(node.hasStorage())")
  // CHECK: id 2, children [5], storage true
}
print("released")
// CHECK: released
