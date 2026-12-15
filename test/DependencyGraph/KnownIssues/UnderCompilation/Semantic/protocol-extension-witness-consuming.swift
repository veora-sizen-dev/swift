// Making a protocol-extension `makeIterator()` `consuming` changes its ABI
// from `@in_guaranteed` to `@in` without changing its symbol name. Downstream
// `for-in` callers on conforming `BoxSeq` must recompile, or they crash at run
// time. Today `client-Use` records no dependency on `MySeq` and skips.
// Contrast with
// Invalidation/Conformances/protocol-extension-witness-consuming-intra.swift.
// rdar://190894514.
// XFAIL: *

// RUN: %empty-directory(%t)
// RUN: split-file %s %t

// RUN: %emit-module-deps -module-name A -o %t/before/A.swiftmodule \
// RUN:   %t/Types.swift %t/before/Ext.swift
// RUN: %emit-module-deps -module-name A -o %t/after/A.swiftmodule \
// RUN:   %t/Types.swift %t/after/Ext.swift
// RUN: %compile-deps -module-name B -I %t/before \
// RUN:   -primary-file %t/client/Use.swift \
// RUN:   -emit-reference-dependencies-path %t/client-Use.swiftdeps
// RUN: %invalidated-files \
// RUN:   --edit %t/before/A.swiftmodule %t/after/A.swiftmodule \
// RUN:   --users %t/client-Use.swiftdeps | %FileCheck --check-prefix=CROSS %s

// Ensure making `MySeq.makeIterator()` `consuming` recompiles client `for-in`.
// CROSS: {{^}}client-Use: recompile

//--- Types.swift
public protocol MySeq: Sequence where Element == Int {}
public final class BoxSeq: MySeq {}
//--- before/Ext.swift
extension MySeq {
  public func makeIterator() -> IndexingIterator<[Int]> { [1].makeIterator() }
}
//--- after/Ext.swift
extension MySeq {
  public consuming func makeIterator() -> IndexingIterator<[Int]> {
    [1].makeIterator()
  }
}
//--- client/Use.swift
import A
func run(_ s: BoxSeq) -> Int {
  var total = 0
  for x in s { total += x }
  return total
}
