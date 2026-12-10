// RUN: %empty-directory(%t)

// The overlaps a stored property allows run, at -Onone and -Osize.
// RUN: %target-swift-frontend -enable-experimental-feature Embedded -enable-experimental-feature EmbeddedDynamicExclusivity -enforce-exclusivity=checked -parse-as-library -module-name main -plugin-path %swift-plugin-dir -Onone %s -c -o %t/allowed-Onone.o
// RUN: %target-embedded-link %t/allowed-Onone.o -o %t/allowed-Onone.out -dead_strip
// RUN: %target-run %t/allowed-Onone.out | %FileCheck %s
// RUN: %target-swift-frontend -enable-experimental-feature Embedded -enable-experimental-feature EmbeddedDynamicExclusivity -enforce-exclusivity=checked -parse-as-library -module-name main -plugin-path %swift-plugin-dir -Osize %s -c -o %t/allowed-Osize.o
// RUN: %target-embedded-link %t/allowed-Osize.o -o %t/allowed-Osize.out -dead_strip
// RUN: %target-run %t/allowed-Osize.out | %FileCheck %s

// The ones it doesn't allow trap, one binary each (Embedded prints no message).
// RUN: %target-swift-frontend -enable-experimental-feature Embedded -enable-experimental-feature EmbeddedDynamicExclusivity -enforce-exclusivity=checked -parse-as-library -module-name main -plugin-path %swift-plugin-dir -Osize -D T1 %s -c -o %t/t1.o
// RUN: %target-embedded-link %t/t1.o -o %t/t1.out -dead_strip
// RUN: %target-run not --crash %t/t1.out
// RUN: %target-swift-frontend -enable-experimental-feature Embedded -enable-experimental-feature EmbeddedDynamicExclusivity -enforce-exclusivity=checked -parse-as-library -module-name main -plugin-path %swift-plugin-dir -Osize -D T2 %s -c -o %t/t2.o
// RUN: %target-embedded-link %t/t2.o -o %t/t2.out -dead_strip
// RUN: %target-run not --crash %t/t2.out
// RUN: %target-swift-frontend -enable-experimental-feature Embedded -enable-experimental-feature EmbeddedDynamicExclusivity -enforce-exclusivity=checked -parse-as-library -module-name main -plugin-path %swift-plugin-dir -Osize -D T3 %s -c -o %t/t3.o
// RUN: %target-embedded-link %t/t3.o -o %t/t3.out -dead_strip
// RUN: %target-run not --crash %t/t3.out
// RUN: %target-swift-frontend -enable-experimental-feature Embedded -enable-experimental-feature EmbeddedDynamicExclusivity -enforce-exclusivity=checked -parse-as-library -module-name main -plugin-path %swift-plugin-dir -Osize -D D1 %s -c -o %t/d1.o
// RUN: %target-embedded-link %t/d1.o -o %t/d1.out -dead_strip
// RUN: %target-run not --crash %t/d1.out
// RUN: %target-swift-frontend -enable-experimental-feature Embedded -enable-experimental-feature EmbeddedDynamicExclusivity -enforce-exclusivity=checked -parse-as-library -module-name main -plugin-path %swift-plugin-dir -Osize -D D5 %s -c -o %t/d5.o
// RUN: %target-embedded-link %t/d5.o -o %t/d5.out -dead_strip
// RUN: %target-run not --crash %t/d5.out
// RUN: %target-swift-frontend -enable-experimental-feature Embedded -enable-experimental-feature EmbeddedDynamicExclusivity -enforce-exclusivity=checked -parse-as-library -module-name main -plugin-path %swift-plugin-dir -Osize -D T7 %s -c -o %t/t7.o
// RUN: %target-embedded-link %t/t7.o -o %t/t7.out -dead_strip
// RUN: %target-run not --crash %t/t7.out

// REQUIRES: executable_test
// REQUIRES: swift_swift_parser
// REQUIRES: swift_feature_Embedded
// REQUIRES: swift_feature_EmbeddedDynamicExclusivity
// REQUIRES: embedded_stdlib_default_codegen

// UNSUPPORTED: OS=wasip1
// UNSUPPORTED: OS=emscripten

// With run-time exclusivity checks in Embedded Swift, accesses to `@Pimpl`
// properties are checked as a class's stored properties are, and freeing the
// storage during an access traps.
//
//   T1  two modifications of a field at once
//   T2  a read of a field during its modification
//   T3  replacing an array field while `sort` modifies it in place
//   T7  assigning a noncopyable field during a borrow of it
//   D1  deinitPimpl() while `sort` modifies a field
//   D5  deinitPimpl() during a borrow of a noncopyable field

struct Box: ~Copyable {
  var values: [Int] = [1, 2, 3]

  borrowing func visit(_ body: () -> Void) -> Int {
    body()
    var sum = 0
    for value in values { sum += value }
    return sum
  }
}

final class Owner {
  var pImpl: UnsafeMutableRawPointer?
  init() { initPimpl() }
  deinit { deinitPimpl() }
}

@Pimpl
extension Owner {
  var count: Int = 0
  var other: Int = 0
  var values: [Int] = [5, 4, 3, 2, 1, 0]
  var box: Box = Box()
}

@inline(never) func both(_ a: inout Int, _ b: inout Int) {
  a += 1
  b += 10
}

@inline(never) func modify(_ x: inout Int, while body: () -> Int) -> Int {
  x += 1
  return body()
}

@main
struct Main {
  static func main() {
    let owner = Owner()
#if T1
    both(&owner.count, &owner.count)
#elseif T2
    _ = modify(&owner.count) { owner.count }
#elseif T3
    var compared = 0
    owner.values.sort { a, b in
      compared += 1
      if compared == 3 { owner.values.removeAll() }
      return a < b
    }
#elseif D1
    var compared = 0
    owner.values.sort { a, b in
      compared += 1
      if compared == 3 { owner.deinitPimpl() }
      return a < b
    }
#elseif D5
    _ = owner.box.visit { owner.deinitPimpl() }
#elseif T7
    _ = owner.box.visit { owner.box = Box() }
#else
    // Two different fields.
    both(&owner.count, &owner.other)
    print("different fields: \(owner.count) \(owner.other)")
    // CHECK: different fields: 1 10

    // A modification while a read of a copy runs.
    var iterations = 0
    owner.values.forEach { _ in
      if iterations == 0 { owner.values.append(9) }
      iterations += 1
    }
    print("modified during forEach: \(iterations) \(owner.values.count)")
    // CHECK-NEXT: modified during forEach: 6 7

    // Nested borrows of a noncopyable field, and nested reads of a copyable one.
    var inner = 0
    let outer = owner.box.visit { inner = owner.box.visit {} }
    var total = 0
    owner.values.forEach { _ in total += owner.values.count }
    print("nested: \(outer) \(inner) \(total)")
    // CHECK-NEXT: nested: 6 6 49

    // deinitPimpl() during a read of a copyable field.
    var sum = 0
    owner.values.forEach { value in
      if sum == 0 { owner.deinitPimpl() }
      sum += value
    }
    print("deinitPimpl during forEach: \(sum) \(owner.pImpl == nil)")
    // CHECK-NEXT: deinitPimpl during forEach: 24 true
#endif
  }
}
