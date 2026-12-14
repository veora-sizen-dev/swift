// Swapping `@_exported import L1` to `@_exported import L2` changes the type
// of `1.swapTag` from `Int` to `String`, so both cross-module and intra-module
// callers must recompile. Today both skip (rdar://116185811).
// XFAIL: *

// RUN: %empty-directory(%t)
// RUN: split-file %s %t

// RUN: %emit-module-deps -module-name L1 -o %t/libs/L1.swiftmodule %t/L1.swift
// RUN: %emit-module-deps -module-name L2 -o %t/libs/L2.swiftmodule %t/L2.swift

// RUN: %emit-module-deps -module-name A -I %t/libs \
// RUN:   -o %t/before-module/A.swiftmodule %t/Reexp-before.swift
// RUN: %emit-module-deps -module-name A -I %t/libs \
// RUN:   -o %t/after-module/A.swiftmodule %t/Reexp-after.swift
// RUN: %compile-deps -module-name B -I %t/libs -I %t/before-module \
// RUN:   -primary-file %t/client-Use.swift \
// RUN:   -emit-reference-dependencies-path %t/client-Use.swiftdeps
// RUN: %invalidated-files \
// RUN:   --edit %t/before-module/A.swiftmodule %t/after-module/A.swiftmodule \
// RUN:   --users %t/client-Use.swiftdeps \
// RUN:   | %FileCheck --check-prefix=CROSS %s

// RUN: %compile-deps -module-name A -I %t/libs \
// RUN:   -primary-file %t/Reexp-before.swift %t/Caller.swift \
// RUN:   -emit-reference-dependencies-path %t/Reexp-before.swiftdeps
// RUN: %compile-deps -module-name A -I %t/libs \
// RUN:   -primary-file %t/Reexp-after.swift \
// RUN:   -emit-reference-dependencies-path %t/Reexp-after.swiftdeps
// RUN: %compile-deps -module-name A -I %t/libs \
// RUN:   -primary-file %t/Caller.swift %t/Reexp-before.swift \
// RUN:   -emit-reference-dependencies-path %t/Caller.swiftdeps
// RUN: %invalidated-files \
// RUN:   --edit %t/Reexp-before.swiftdeps %t/Reexp-after.swiftdeps \
// RUN:   --users %t/Caller.swiftdeps | %FileCheck --check-prefix=INTRA %s

// Ensure swapping `@_exported import` recompiles cross-module callers.
// CROSS: {{^}}client-Use: recompile
// Ensure swapping `@_exported import` recompiles intra-module callers.
// INTRA: {{^}}Caller: recompile

//--- L1.swift
extension Int { public var swapTag: Int { 1 } }
//--- L2.swift
extension Int { public var swapTag: String { "two" } }
//--- Reexp-before.swift
@_exported import L1
//--- Reexp-after.swift
@_exported import L2
//--- Caller.swift
public func call() -> Int { 1.swapTag }
//--- client-Use.swift
import A
public func use() -> Int { 1.swapTag }
