// Changing a protocol-extension `makeAsyncIterator()` witness to `consuming`
// changes the SIL calling convention (`@in_guaranteed` to `@in`) of cross-
// module `for await` callers under the same symbol, so `client-Use` must
// recompile. Today `client-Use` skips (rdar://190894514).
// REQUIRES: concurrency
// XFAIL: *

// RUN: %empty-directory(%t)
// RUN: split-file %s %t

// RUN: %emit-module-deps -module-name A -o %t/before-module/A.swiftmodule \
// RUN:   %t/Seq.swift %t/Ext-before.swift
// RUN: %emit-module-deps -module-name A -o %t/after-module/A.swiftmodule \
// RUN:   %t/Seq.swift %t/Ext-after.swift
// RUN: %compile-deps -module-name B -I %t/before-module \
// RUN:   -primary-file %t/client-Use.swift \
// RUN:   -emit-reference-dependencies-path %t/client-Use.swiftdeps
// RUN: %invalidated-files \
// RUN:   --edit %t/before-module/A.swiftmodule %t/after-module/A.swiftmodule \
// RUN:   --users %t/client-Use.swiftdeps \
// RUN:   | %FileCheck --check-prefix=CROSS %s

// Ensure `consuming` `makeAsyncIterator` recompiles cross-module `for await`.
// CROSS: {{^}}client-Use: recompile

//--- Seq.swift
public struct MyIter: AsyncIteratorProtocol {
  public mutating func next() async -> Int? { nil }
}
public protocol MyAsyncSeq: AsyncSequence where AsyncIterator == MyIter {}
public final class BoxSeq: MyAsyncSeq { public init() {} }
//--- Ext-before.swift
extension MyAsyncSeq {
  public func makeAsyncIterator() -> MyIter { MyIter() }
}
//--- Ext-after.swift
extension MyAsyncSeq {
  public consuming func makeAsyncIterator() -> MyIter { MyIter() }
}
//--- client-Use.swift
import A
public func use() async { for await _ in BoxSeq() {} }
