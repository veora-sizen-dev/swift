// Changing the underlying concrete type returned by a top-level `some P`
// function or a struct `some P` computed property must recompile intra-module
// forwarding callers. Today both bodies are skipped (rdar://193673603).
// XFAIL: *

// RUN: %empty-directory(%t)
// RUN: split-file %s %t

// RUN: %compile-deps -module-name A -primary-file %t/Defs-before.swift \
// RUN:   %t/Proto.swift %t/CallerTop.swift %t/CallerStruct.swift \
// RUN:   -emit-reference-dependencies-path %t/Defs-before.swiftdeps
// RUN: %compile-deps -module-name A -primary-file %t/Defs-after.swift \
// RUN:   %t/Proto.swift %t/CallerTop.swift %t/CallerStruct.swift \
// RUN:   -emit-reference-dependencies-path %t/Defs-after.swiftdeps
// RUN: %compile-deps -module-name A -primary-file %t/CallerTop.swift \
// RUN:   %t/Proto.swift %t/Defs-before.swift %t/CallerStruct.swift \
// RUN:   -emit-reference-dependencies-path %t/CallerTop.swiftdeps
// RUN: %compile-deps -module-name A -primary-file %t/CallerStruct.swift \
// RUN:   %t/Proto.swift %t/Defs-before.swift %t/CallerTop.swift \
// RUN:   -emit-reference-dependencies-path %t/CallerStruct.swiftdeps
// RUN: %invalidated-files \
// RUN:   --edit %t/Defs-before.swiftdeps %t/Defs-after.swiftdeps \
// RUN:   --users %t/CallerTop.swiftdeps %t/CallerStruct.swiftdeps \
// RUN:   | %FileCheck --check-prefix=INTRA %s

// Ensure top-level `some P` underlying-type change recompiles `CallerTop`.
// INTRA: {{^}}CallerTop: recompile
// Ensure struct `some P` underlying-type change recompiles `CallerStruct`.
// INTRA: {{^}}CallerStruct: recompile

//--- Proto.swift
public protocol P {}
public struct I1: P { public var a = 1 }
public struct I2: P { public var a = 1; public var b = 2 }
//--- Defs-before.swift
public func make() -> some P { I1() }
public struct Host { public var body: some P { I1() } }
//--- Defs-after.swift
public func make() -> some P { I2() }
public struct Host { public var body: some P { I2() } }
//--- CallerTop.swift
public func fwdTop() -> some P { make() }
//--- CallerStruct.swift
public func fwdStruct() -> some P { Host().body }
