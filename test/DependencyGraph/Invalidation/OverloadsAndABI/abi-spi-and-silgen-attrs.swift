// Renaming `@_silgen_name`, adding `@_spi(Secret)`, removing
// `@discardableResult` on a method, and changing `open class` to `final class`
// must recompile clients. The first two rely on `Node 0` today; guards removing
// `Node 0` arcs to top-level functions and type headers.

// RUN: %empty-directory(%t)
// RUN: split-file %s %t

// RUN: %emit-module-deps -module-name A -o %t/before-module/A.swiftmodule \
// RUN:   %t/Defs-before.swift
// RUN: %emit-module-deps -module-name A -o %t/after-module/A.swiftmodule \
// RUN:   %t/Defs-after.swift
// RUN: %compile-deps -module-name B -I %t/before-module \
// RUN:   -primary-file %t/client-Silgen.swift \
// RUN:   -emit-reference-dependencies-path %t/client-Silgen.swiftdeps
// RUN: %compile-deps -module-name B -I %t/before-module \
// RUN:   -primary-file %t/client-Spi.swift \
// RUN:   -emit-reference-dependencies-path %t/client-Spi.swiftdeps
// RUN: %compile-deps -module-name B -I %t/before-module \
// RUN:   -primary-file %t/client-Discard.swift \
// RUN:   -emit-reference-dependencies-path %t/client-Discard.swiftdeps
// RUN: %compile-deps -module-name B -I %t/before-module \
// RUN:   -primary-file %t/client-Final.swift \
// RUN:   -emit-reference-dependencies-path %t/client-Final.swiftdeps
// RUN: %invalidated-files \
// RUN:   --edit %t/before-module/A.swiftmodule %t/after-module/A.swiftmodule \
// RUN:   --users %t/client-Silgen.swiftdeps %t/client-Spi.swiftdeps \
// RUN:     %t/client-Discard.swiftdeps %t/client-Final.swiftdeps \
// RUN:   | %FileCheck --check-prefix=CROSS %s

// Ensure renaming `@_silgen_name` recompiles `client-Silgen`.
// CROSS: {{^}}client-Silgen: recompile
// Ensure adding `@_spi(Secret)` to `secret()` recompiles `client-Spi`.
// CROSS: {{^}}client-Spi: recompile
// Ensure removing `@discardableResult` on `S.f()` recompiles `client-Discard`.
// CROSS: {{^}}client-Discard: recompile
// Ensure changing `open class Base` to `final` recompiles `client-Final`.
// CROSS: {{^}}client-Final: recompile

//--- Defs-before.swift
@_silgen_name("sym_v1") public func extFn() -> Int
public func secret() -> Int { 1 }
public struct S { @discardableResult public func f() -> Int { 1 } }
open class Base { public init() {}; open func m() -> Int { 1 } }
//--- Defs-after.swift
@_silgen_name("sym_v2") public func extFn() -> Int
@_spi(Secret) public func secret() -> Int { 1 }
public struct S { public func f() -> Int { 1 } }
public final class Base { public init() {}; public func m() -> Int { 1 } }
//--- client-Silgen.swift
import A
public func use() -> Int { extFn() }
//--- client-Spi.swift
import A
public func use() -> Int { secret() }
//--- client-Discard.swift
import A
public func use(_ s: S) { s.f() }
//--- client-Final.swift
import A
public class Sub: Base { public override func m() -> Int { 2 } }
