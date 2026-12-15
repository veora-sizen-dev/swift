// Editing the body of an `@inlinable` initializer, subscript, or `get`/`set`
// accessor must recompile cross-module callers that may inline it. Today
// `parseAbstractFunctionBody` skips all of them (rdar://195094736).
// XFAIL: *

// RUN: %empty-directory(%t)
// RUN: split-file %s %t

// RUN: %emit-module-deps -module-name A -o %t/before-module/A.swiftmodule \
// RUN:   %t/S-before.swift
// RUN: %emit-module-deps -module-name A -o %t/after-module/A.swiftmodule \
// RUN:   %t/S-after.swift
// RUN: %compile-deps -module-name B -I %t/before-module \
// RUN:   -primary-file %t/client-Use.swift \
// RUN:   -emit-reference-dependencies-path %t/client-Use.swiftdeps
// RUN: %invalidated-files \
// RUN:   --edit %t/before-module/A.swiftmodule %t/after-module/A.swiftmodule \
// RUN:   --users %t/client-Use.swiftdeps \
// RUN:   | %FileCheck --check-prefix=CROSS %s

// Ensure editing `@inlinable` init/subscript/accessors recompiles clients.
// CROSS: {{^}}client-Use: recompile

//--- S-before.swift
public struct S {
  public var raw: Int
  @inlinable public init() { self.raw = 1 }
  public var prop: Int {
    @inlinable get { raw + 1 }
    @inlinable set { raw = newValue + 1 }
  }
  @inlinable public subscript(_ i: Int) -> Int { i + 1 }
}
//--- S-after.swift
public struct S {
  public var raw: Int
  @inlinable public init() { self.raw = 2 }
  public var prop: Int {
    @inlinable get { raw + 2 }
    @inlinable set { raw = newValue + 2 }
  }
  @inlinable public subscript(_ i: Int) -> Int { i + 2 }
}
//--- client-Use.swift
import A
public func use() -> Int { var s = S(); s.prop = 5; return s.prop + s[0] }
